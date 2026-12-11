export class ContactProviderFailure extends Error {
  constructor(code, providerStatus = null) { super(code); this.code = code; this.providerStatus = providerStatus; }
}

const emailPattern = /^[^\s@,;<>]+@[^\s@,;<>]+\.[^\s@,;<>]+$/;
const keyPattern = /^[a-f0-9]{32}$/;

export function validateContact(input) {
  if (!input || typeof input !== "object" || Array.isArray(input)) return null;
  const fields = [
    ["name", 100],
    ["email", 254],
    ["subject", 120],
    ["message", 1500],
  ];
  const result = {};
  for (const [name, max] of fields) {
    const value = input[name];
    if (typeof value !== "string" || !value.trim() || value.length > max) return null;
    if (name !== "message" && /[\x00-\x1f\x7f]/.test(value)) return null;
    if (/\x00/.test(value)) return null;
    result[name] = value.trim();
  }
  if (!emailPattern.test(result.email) ||
      typeof input.key !== "string" || !keyPattern.test(input.key)) return null;
  const turnstileToken = input["cf-turnstile-response"];
  if (turnstileToken !== undefined &&
      (typeof turnstileToken !== "string" || turnstileToken.length > 2048)) return null;
  return { ...result, key: input.key, turnstileToken: turnstileToken ?? null };
}

export async function sendWithResend({ env, contact }) {
  if (!env.RESEND_API_KEY || !env.CONTACT_FROM || !env.CONTACT_TO) {
    throw new ContactProviderFailure("email_not_configured");
  }

  let response;
  try {
    response = await fetch("https://api.resend.com/emails", {
    method: "POST",
    // Manual mode is supported by the pinned Workers runtime and never forwards the key to a redirect target.
    redirect: "manual",
    signal: AbortSignal.timeout(9500),
    headers: {
      authorization: `Bearer ${env.RESEND_API_KEY}`,
      "content-type": "application/json",
      "idempotency-key": `portfolio-contact/${contact.key}`,
    },
    body: JSON.stringify({
      from: env.CONTACT_FROM,
      to: [env.CONTACT_TO],
      reply_to: contact.email,
      subject: `Portfolio: ${contact.subject}`,
      text: `Name: ${contact.name}\nEmail: ${contact.email}\n\n${contact.message}`,
    }),
  });
  } catch (error) {
    const code = error?.name === "TimeoutError" || error?.name === "AbortError"
      ? "email_provider_timeout" : "email_provider_connection";
    throw new ContactProviderFailure(code);
  }
  if (response.status === 409 || response.status === 429) {
    await response.body?.cancel();
    return "retry";
  }
  if (!response.ok) {
    let provider = {};
    try { provider = await response.json(); } catch {}
    const detail = String(provider.message ?? "").toLowerCase();
    let code = "email_provider_rejected";
    if (detail.includes("only send testing emails")) code = "email_test_recipient";
    else if (detail.includes("domain") && detail.includes("verif")) code = "email_sender_unverified";
    else if (response.status === 401 || detail.includes("api key")) code = "email_credentials";
    throw new ContactProviderFailure(code, response.status);
  }
  const data = await response.json();
  if (typeof data.id !== "string" || !data.id) throw new Error("Missing acceptance ID");
  return "accepted";
}

// Explicit provider choice prevents an accidental fallback to stored Resend credentials.
export async function sendContact(args) {
  const provider = args.env.CONTACT_PROVIDER ?? "resend";
  if (provider === "formspree") return sendWithFormspree(args);
  if (provider === "resend") return sendWithResend(args);
  throw new ContactProviderFailure("email_not_configured");
}

export async function sendWithFormspree({ env, contact }) {
  const endpoint = env.FORMSPREE_ENDPOINT;
  // Only a server-configured Formspree form URL is allowed: no redirects or arbitrary fetch targets.
  if (typeof endpoint !== "string" || !/^https:\/\/formspree\.io\/f\/[a-zA-Z0-9]+$/.test(endpoint)) {
    throw new ContactProviderFailure("email_not_configured");
  }
  let response;
  try {
    response = await fetch(endpoint, {
      method: "POST",
      redirect: "manual",
      signal: AbortSignal.timeout(9500),
      headers: { "content-type": "application/json", accept: "application/json" },
      body: JSON.stringify({
        name: contact.name,
        email: contact.email,
        subject: `Portfolio: ${contact.subject}`,
        message: contact.message,
        submission_id: contact.key,
        ...(contact.turnstileToken
          ? { "cf-turnstile-response": contact.turnstileToken }
          : {}),
      }),
    });
  } catch {
    // An upstream timeout/disconnect can happen after acceptance. Do not auto-retry.
    throw new ContactProviderFailure("email_delivery_unknown");
  }
  let data;
  try { data = await response.json(); } catch {}
  if (response.status === 429) throw new ContactProviderFailure("email_capacity", 429);
  if (response.status === 401 || response.status === 403 || response.status === 404) {
    throw new ContactProviderFailure("email_form_setup", response.status);
  }
  if (!response.ok) throw new ContactProviderFailure("email_provider_rejected", response.status);
  if (data?.ok !== true) throw new ContactProviderFailure("email_delivery_unknown", response.status);
  return "accepted";
}
