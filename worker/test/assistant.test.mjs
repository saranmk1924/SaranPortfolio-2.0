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
  const part = renderSelection({ status: "answered", picks: [{ id: "missing", index: 0 }] }, "Unknown title");
  assert.equal(part[0].sourceId, null);
  assert.match(part[0].text, /not documented/i);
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
