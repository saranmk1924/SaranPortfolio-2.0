import catalog from "./catalog.json" with { type: "json" };
import { GeminiRateLimit, selectWithGemini } from "./gemini.mjs";
import { ContactProviderFailure, sendContact, validateContact } from "./contact.mjs";

const byId = new Map(catalog.evidence.map(record => [record.id, record]));


function asJson(status, body, headers) {
  return Response.json(body, { status, headers });
}

async function readBody(request, limit) {
  const length = request.headers.get("content-length");
  if (length !== null && (!/^\d+$/.test(length) || Number(length) > limit)) {
    throw new RangeError("Request is too large");
  }
  if (!request.body) throw new SyntaxError("Missing request body");
  const reader = request.body.getReader();
  const decoder = new TextDecoder("utf-8", { fatal: true });
  let text = "";
  let size = 0;
  let timeout;
  try {
    const deadline = new Promise((_, reject) => {
      timeout = setTimeout(() => reject(new DOMException("Request timed out", "TimeoutError")), 2000);
    });
    while (true) {
      const { done, value } = await Promise.race([reader.read(), deadline]);
      if (done) break;
      size += value.byteLength;
      if (size > limit) throw new RangeError("Request is too large");
      text += decoder.decode(value, { stream: true });
    }
    return JSON.parse(text + decoder.decode());
  } finally {
    clearTimeout(timeout);
    void reader.cancel().catch(() => {});
  }
}

function validQuestion(value) {
  return typeof value === "string" && value.trim().length > 0 && value.length <= 500;
}

function validContext(turn) {
  if (validQuestion(turn)) return true; // Older portfolio builds send questions only.
  return validQuestion(turn?.question) &&
    Array.isArray(turn.sourceIds) && turn.sourceIds.length <= 5 &&
    turn.sourceIds.every(id => byId.has(id));
}

const shortReplies = {
  greeting: "Hi, I’m Saro. Ask me about Saran’s projects, skills, or contact options.",
  thanks: "You’re welcome. What else would you like to explore?",
  unrelated: "I’m here to help you explore Saran’s portfolio. Try asking about a project or skill.",
  clarify: "Which project or portfolio topic do you mean?",
  undocumented: catalog.undocumented,
};

export function renderSelection(selection) {
  const status = selection?.status;
  const picks = selection?.picks;
  if (typeof status !== "string" || !Array.isArray(picks) || picks.length > 5) {
    throw new TypeError("Invalid selection");
  }
  if (Object.hasOwn(shortReplies, status) && picks.length === 0) {
    return [{ text: shortReplies[status], sourceId: null }];
  }
  if (!["answered", "partial"].includes(status) || picks.length === 0) {
    throw new TypeError("Invalid selection");
  }

  const seen = new Set();
  const parts = [];
  for (const pick of picks) {
    const id = pick?.id;
    const index = pick?.index;
    const fact = Number.isInteger(index) ? byId.get(id)?.facts[index] : undefined;
    if (!fact) throw new TypeError("Invalid evidence reference");
    const key = `${id}:${index}`;
    if (seen.has(key)) continue;
    seen.add(key);
    parts.push({ text: fact, sourceId: id });
  }
  if (status === "partial") {
    parts.push({ text: "The rest of that information is not documented in this portfolio.", sourceId: null });
  }
  return parts;
}

function answerStream(parts, headers) {
  const encoder = new TextEncoder();
  let index = 0;
  const stream = new ReadableStream({
    pull(controller) {
      if (index < parts.length) {
        controller.enqueue(encoder.encode(`data: ${JSON.stringify(parts[index++])}\n\n`));
      } else {
        controller.enqueue(encoder.encode("data: [DONE]\n\n"));
        controller.close();
      }
    },
  });
  return new Response(stream, {
    headers: { ...headers, "content-type": "text/event-stream; charset=utf-8", "x-content-type-options": "nosniff" },
  });
}

export async function handle(request, env, select = selectWithGemini, send = sendContact) {
  const origin = request.headers.get("origin");
  const allowed = (env.ALLOWED_ORIGINS ?? "").split(",").map(item => item.trim());
  const headers = { "cache-control": "no-store", vary: "Origin" };
  if (origin) {
    if (!allowed.includes(origin)) return asJson(403, { error: "Origin not allowed" }, headers);
    headers["access-control-allow-origin"] = origin;
    headers["access-control-allow-methods"] = "POST, OPTIONS";
    headers["access-control-allow-headers"] = "content-type";
  }
  const path = new URL(request.url).pathname;
  const isContact = path === "/contact";
  if (path !== "/assistant" && !isContact) {
    return asJson(404, { error: "Not found" }, headers);
  }
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers });
  if (request.method !== "POST") return asJson(405, { error: "Method not allowed" }, headers);
  if (!/^application\/json(?:\s*;|$)/i.test(request.headers.get("content-type") ?? "")) {
    return asJson(415, { error: "Expected JSON" }, headers);
  }

  try {
    const key = request.headers.get("cf-connecting-ip") ?? "unidentified";
    const limiter = isContact ? env.CONTACT_LIMIT : env.ASSISTANT_LIMIT;
    const { success } = await limiter.limit({ key });
    if (!success) return asJson(429, { error: "Try again shortly" }, headers);
  } catch {
    return asJson(503, { error: "Assistant is temporarily unavailable" }, headers);
  }

  let input;
  try {
    input = await readBody(request, (isContact ? 8 : 16) * 1024);
  } catch (error) {
    const status = error instanceof RangeError ? 413 : error.name === "TimeoutError" ? 408 : 400;
    return asJson(status, { error: "Invalid request body" }, headers);
  }
  if (isContact) {
    const contact = validateContact(input);
    if (!contact) return asJson(400, { error: "Invalid contact fields" }, headers);
    try {
      const budget = await env.CONTACT_BUDGET.limit({ key: "contact-delivery" });
      if (!budget.success) return asJson(429, { error: "Try again shortly" }, headers);
      const result = await send({ env, contact });
      if (result === "retry") return asJson(409, { error: "Retry the same message shortly" }, headers);
      if (result !== "accepted") throw new Error("Delivery not accepted");
      return asJson(202, { accepted: true }, headers);
    } catch (error) {
      const code = error instanceof ContactProviderFailure ? error.code : "email_unavailable";
      console.warn(JSON.stringify({
        event: "contact_delivery_failed",
        code,
        providerStatus: error instanceof ContactProviderFailure ? error.providerStatus : null,
      }));
      return asJson(503, { error: "Email acceptance could not be confirmed", code }, headers);
    }
  }
  if (!validQuestion(input?.question) ||
      !Array.isArray(input.history) ||
      !input.history.every(validContext)) {
    return asJson(400, { error: "Invalid question or conversation history" }, headers);
  }
  // Match Flutter's history budget independently of the overall body cap.
  if (new TextEncoder().encode(JSON.stringify(input.history)).byteLength > 8 * 1024) {
    return asJson(413, { error: "Conversation history is too large" }, headers);
  }

  const question = input.question.trim();
  try {
    const budget = await env.ASSISTANT_BUDGET.limit({ key: "provider" });
    if (!budget.success) return asJson(429, { error: "Try again shortly" }, headers);
  } catch {
    return asJson(503, { error: "Assistant is temporarily unavailable" }, headers);
  }
  try {
    const selection = await select({
      env,
      question,
      history: input.history.map(turn => typeof turn === "string"
        ? { question: turn.trim(), sourceIds: [] }
        : { question: turn.question.trim(), sourceIds: [...new Set(turn.sourceIds)] }),
      evidence: catalog.evidence,
    });
    return answerStream(renderSelection(selection), headers);
  } catch (error) {
    if (error instanceof GeminiRateLimit) {
      return asJson(429, {
        code: "assistant_provider_rate_limit",
        error: "Live answers are temporarily rate-limited",
      }, headers);
    }
    return asJson(503, { error: "Assistant is temporarily unavailable" }, headers);
  }
}

export default { fetch: (request, env) => handle(request, env) };
