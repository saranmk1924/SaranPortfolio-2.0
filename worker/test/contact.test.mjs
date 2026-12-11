import { test } from "node:test";
import assert from "node:assert/strict";
import { handle } from "../src/index.mjs";
import { sendWithResend } from "../src/contact.mjs";

const allowed = { limit: async () => ({ success: true }) };
const env = { CONTACT_LIMIT: allowed, CONTACT_BUDGET: allowed };
const input = {
  name: "Test Visitor",
  email: "visitor@example.test",
  subject: "Portfolio inquiry",
  message: "This is a mock delivery test.",
  key: "125a6bc32c6641ef81c20772e5b675c7",
};

function request(payload = input, headers = {}) {
  return new Request("https://worker.example.test/contact", {
    method: "POST",
    headers: { "content-type": "application/json", ...headers },
    body: JSON.stringify(payload),
  });
}

test("validates a contact submission and only acknowledges provider acceptance", async () => {
  const response = await handle(request(), env, undefined, async ({contact}) => {
    assert.deepEqual(contact, { ...input, turnstileToken: null });
    return "accepted";
  });
  assert.equal(response.status, 202);
  assert.deepEqual(await response.json(), { accepted: true });
  assert.equal((await handle(request(), env, undefined, async () => "retry")).status, 409);
  assert.equal((await handle(request(), env, undefined, async () => undefined)).status, 503);
});

test("rejects invalid headers, oversized payloads, and exhausted budgets before sending", async () => {
  const noSend = () => assert.fail("Cannot reach provider");
  const badHeader = { ...input, subject: "Hello\r\nBcc: bad@example.test" };
  assert.equal((await handle(request(badHeader), env, undefined, noSend)).status, 400);
  assert.equal((await handle(request({ ...input, message: "x".repeat(8193) }), env, undefined, noSend)).status, 413);
  assert.equal((await handle(request(), {
    ...env, CONTACT_BUDGET: { limit: async () => ({ success: false }) },
  }, undefined, noSend)).status, 429);
});

test("uses fixed addresses, visitor Reply-To, and the same provider key on retry", async t => {
  const calls = [];
  t.mock.method(globalThis, "fetch", async (url, options) => {
    calls.push(options);
    assert.equal(options.redirect, "manual");
    assert.equal(url, "https://api.resend.com/emails");
    return Response.json({ id: "mock-acceptance" });
  });
  const configured = { CONTACT_FROM: "forms@example.test", CONTACT_TO: "owner@example.test", RESEND_API_KEY: "mock-secret" };
  await sendWithResend({env: configured, contact: input});
  await sendWithResend({env: configured, contact: input});
  assert.equal(calls[0].headers["idempotency-key"], calls[1].headers["idempotency-key"]);
  const email = JSON.parse(calls[0].body);
  assert.equal(email.from, configured.CONTACT_FROM);
  assert.deepEqual(email.to, [configured.CONTACT_TO]);
  assert.equal(email.reply_to, input.email);
  assert.equal(email.html, undefined);
});

test("returns a safe diagnostic code without exposing provider details", async t => {
  t.mock.method(globalThis, "fetch", async () => Response.json({
    message: "You can only send testing emails to your own email address (private@example.test).",
  }, { status: 403 }));
  const response = await handle(request(), env, undefined, args =>
    sendWithResend({ ...args, env: {
      CONTACT_FROM: "onboarding@resend.dev",
      CONTACT_TO: "owner@example.test",
      RESEND_API_KEY: "mock-secret",
    }}),
  );
  assert.equal(response.status, 503);
  const data = await response.json();
  assert.equal(data.code, "email_test_recipient");
  assert.doesNotMatch(JSON.stringify(data), /private@example|mock-secret/);
});

test("rejects redirects instead of forwarding provider credentials", async t => {
  t.mock.method(globalThis, "fetch", async (_, options) => {
    assert.equal(options.redirect, "manual");
    return new Response(null, { status: 302, headers: { location: "https://other.test/" } });
  });
  await assert.rejects(
    sendWithResend({
      env: { CONTACT_FROM: "onboarding@resend.dev", CONTACT_TO: "owner@example.test", RESEND_API_KEY: "mock-secret" },
      contact: input,
    }),
    error => error.code === "email_provider_rejected",
  );
});
test("Formspree selection preserves validated fields without forwarding Resend credentials", async t => {
  let calls = 0;
  t.mock.method(globalThis, "fetch", async (url, options) => {
    calls++;
    assert.equal(url, "https://formspree.io/f/mljnjdqj");
    assert.equal(options.redirect, "manual");
    assert.equal(options.headers.accept, "application/json");
    assert.equal(options.headers.authorization, undefined);
    const body = JSON.parse(options.body);
    assert.equal(body.email, input.email);
    assert.equal(body.subject, `Portfolio: ${input.subject}`);
    assert.equal(body.submission_id, input.key);
    assert.equal(body.to, undefined);
    assert.doesNotMatch(options.body, /unused-secret/);
    return Response.json({ ok: true });
  });
  const response = await handle(request({ ...input, to: "attacker@example.test" }), {
    ...env, CONTACT_PROVIDER: "formspree", FORMSPREE_ENDPOINT: "https://formspree.io/f/mljnjdqj",
    RESEND_API_KEY: "unused-secret",
  });
  assert.equal(response.status, 202);
  assert.equal(calls, 1);
});

test("Formspree rejects unsafe configuration and unknown providers before fetch", async t => {
  const { sendContact } = await import("../src/contact.mjs");
  t.mock.method(globalThis, "fetch", () => assert.fail("Must not fetch"));
  for (const endpoint of ["https://evil.test/f/abc", "https://formspree.io.evil.test/f/abc", "https://formspree.io/f/abc?next=bad", "http://formspree.io/f/abc"]) {
    await assert.rejects(sendContact({env: {CONTACT_PROVIDER: "formspree", FORMSPREE_ENDPOINT: endpoint}, contact: input}), e => e.code === "email_not_configured");
  }
  await assert.rejects(sendContact({env: {CONTACT_PROVIDER: "unknown"}, contact: input}), e => e.code === "email_not_configured");
});

test("Formspree distinguishes setup, limits, redirects and unconfirmed acceptance", async t => {
  const { sendWithFormspree } = await import("../src/contact.mjs");
  let response;
  t.mock.method(globalThis, "fetch", async () => response);
  const args = {env: { FORMSPREE_ENDPOINT: "https://formspree.io/f/mljnjdqj" }, contact: input};
  for (const [status, code] of [[403, "email_form_setup"], [404, "email_form_setup"], [429, "email_capacity"], [302, "email_provider_rejected"], [500, "email_provider_rejected"]]) {
    response = new Response(null, {status});
    await assert.rejects(sendWithFormspree(args), e => e.code === code);
  }
  response = Response.json({ ok: false });
  await assert.rejects(sendWithFormspree(args), e => e.code === "email_delivery_unknown");
  response = new Response("not JSON");
  await assert.rejects(sendWithFormspree(args), e => e.code === "email_delivery_unknown");
});

test("Formspree does not automatically retry ambiguous network failure", async t => {
  const { sendWithFormspree } = await import("../src/contact.mjs");
  let calls = 0;
  t.mock.method(globalThis, "fetch", async () => {calls++; throw new DOMException("Timed out", "TimeoutError");});
  await assert.rejects(sendWithFormspree({env: {FORMSPREE_ENDPOINT: "https://formspree.io/f/mljnjdqj"}, contact: input}), e => e.code === "email_delivery_unknown");
  assert.equal(calls, 1);
});
