import { test } from "node:test";
import assert from "node:assert/strict";
import { handle, renderSelection } from "../src/index.mjs";

const allowed = { limit: async () => ({ success: true }) };
const env = { ALLOWED_ORIGINS: "http://localhost:8766", ASSISTANT_LIMIT: allowed, ASSISTANT_BUDGET: allowed };
const input = { question: "Explain the crypto app", history: [] };

function request(data, options = {}) {
  return new Request("https://example.test/assistant", {
    method: "POST",
    body: JSON.stringify(data),
    headers: { "content-type": "application/json", origin: "http://localhost:8766" },
    ...options,
  });
}

test("streams only server-owned text with a completion marker", async () => {
  const response = await handle(request(input), env, async () => ({
    status: "answered",
    picks: [{ id: "crypto-research-app", index: 0, text: "Invented achievement" }],
  }));
  const body = await response.text();
  assert.equal(response.status, 200);
  assert.match(response.headers.get("content-type"), /^text\/event-stream/);
  assert.match(body, /crypto-research-app/);
  assert.doesNotMatch(body, /Invented achievement/);
  assert.match(body, /data: \[DONE\]/);
});

test("malformed or unsupported selections cannot add facts", () => {
  assert.throws(() => renderSelection({ status: "answered", picks: [{ id: "missing", index: 0 }] }));
  assert.throws(() => renderSelection({ status: "answered", picks: [{ id: "bloc", index: -1 }] }));
  assert.throws(() => renderSelection({ status: "greeting", picks: [{ id: "bloc", index: 0 }] }));
  const part = renderSelection({ status: "undocumented", picks: [] });
  assert.equal(part[0].sourceId, null);
  assert.match(part[0].text, /not documented/i);
});

test("validates and passes recent source references into selection", async () => {
  const question = "Why did he use that?";
  const history = [{ question: "Tell me about the crypto app", sourceIds: ["crypto-research-app"] }];
  const response = await handle(request({ question, history }), env, async (input) => {
    assert.equal(input.question, question);
    assert.deepEqual(input.history, history);
    return { status: "partial", picks: [{ id: "crypto-research-app", index: 0 }] };
  });
  assert.equal(response.status, 200);
  assert.match(await response.text(), /The rest of that information/);
  const invalid = [{ ...history[0], sourceIds: ["unknown"] }];
  assert.equal((await handle(request({ question, history: invalid }), env)).status, 400);
});

test("classifications use fixed server replies rather than provider prose", async () => {
  const response = await handle(request({ ...input, question: "Tell me a joke" }), env, async () => ({
    status: "unrelated",
    picks: [],
    text: "Provider supplied prose",
  }));
  const answer = await response.text();
  assert.match(answer, /explore Saran/);
  assert.doesNotMatch(answer, /Provider supplied prose/);
});

test("a stalled request body gets a bounded safe response", async () => {
  const body = new ReadableStream();
  const response = await handle(request(input, { body, duplex: "half" }), env);
  assert.equal(response.status, 408);
  assert.deepEqual(await response.json(), { error: "Invalid request body" });
});

test("invalid selector output gets a safe non-streaming error", async () => {
  const response = await handle(request(input), env, async () => ({
    status: "answered", picks: [{ id: "unrecognized", index: 0 }],
  }));
  assert.equal(response.status, 503);
  assert.doesNotMatch(await response.text(), /unrecognized/);
});

test("blocks unapproved origins, invalid history, and oversized streamed bodies", async () => {
  assert.equal((await handle(request(input, {
    headers: { "content-type": "application/json", origin: "https://other.test" },
  }), env)).status, 403);
  assert.equal((await handle(request({ ...input, history: [123] }), env)).status, 400);
  const body = new ReadableStream({
    start(controller) {
      controller.enqueue(new Uint8Array(17 * 1024));
      controller.close();
    },
  });
  assert.equal((await handle(request(input, { body, duplex: "half" }), env)).status, 413);
});

test("fails closed when rate limits are missing or exhausted", async () => {
  assert.equal((await handle(request(input), { ...env, ASSISTANT_LIMIT: undefined })).status, 503);
  assert.equal((await handle(request(input), {
    ...env, ASSISTANT_BUDGET: { limit: async () => ({ success: false }) },
  })).status, 429);
});

test("provider failure returns a non-streaming 503 without error details", async () => {
  const response = await handle(request(input), env, async () => { throw new Error("private upstream error"); });
  assert.equal(response.status, 503);
  assert.doesNotMatch(await response.text(), /private/);
});

test("Gemini adapter keeps the request bounded and rejects oversized or invalid output", async (t) => {
  const configured = { ...env, GEMINI_API_KEY: "test-only", GEMINI_MODEL: "gemini-test" };
  const behavior = [
    new Response(" ".repeat(65 * 1024)),
    Response.json({ candidates: [{ finishReason: "STOP", content: { parts: [{ text: "not JSON" }] } }] }),
    Response.json({ candidates: [{ finishReason: "STOP", content: { parts: [{
      text: JSON.stringify({ status: "answered", picks: [{ id: "bloc", index: 0 }] }),
    }] } }] }),
  ];
  const fetch = t.mock.method(globalThis, "fetch", async (_, options) => {
    assert.equal(options.redirect, "error");
    assert.equal(options.headers["x-goog-api-key"], "test-only");
    assert.ok(options.signal instanceof AbortSignal);
    assert.equal(JSON.parse(options.body).generationConfig.maxOutputTokens, 1024);
    return behavior.shift();
  });
  for (const status of [503, 503, 200]) {
    const response = await handle(request(input), configured);
    assert.equal(response.status, status);
    assert.doesNotMatch(await response.text(), /test-only|not JSON/);
  }
  assert.equal(fetch.mock.callCount(), 3);
});
