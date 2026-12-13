const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');

test('prewarms verification without an automatic failure retry loop', () => {
  const html = fs.readFileSync(path.join(__dirname, '../web/index.html'), 'utf8');
  const script = html.match(/<script>\s*(window.portfolioTurnstileToken[\s\S]*?)<\/script>/)[1];
  let options;
  let resets = 0;
  const window = { turnstile: {
    render: (_, config) => { options = config; return 1; },
    reset: () => { resets++; },
  } };
  vm.runInNewContext(script, { window });
  window.onPortfolioTurnstileLoad();
  assert.equal(options.execution, 'render');
  assert.equal(options.retry, 'never');
  window.preparePortfolioTurnstile();
  assert.equal(resets, 0, 'submission reuses the initial check');
  options.callback('verified');
  assert.equal(window.getPortfolioTurnstileToken(), 'verified');
  window.preparePortfolioTurnstile();
  assert.equal(resets, 0, 'reuse valid token');
  options['expired-callback']();
  window.preparePortfolioTurnstile();
  assert.equal(resets, 1, 'expired check restarts on submission');
  options['error-callback']('110200');
  for (let i = 0; i < 120; i++) window.getPortfolioTurnstileToken();
  assert.equal(resets, 1, 'polling never retries a failed challenge');
  assert.equal(window.portfolioTurnstileError, '110200');
  window.preparePortfolioTurnstile();
  assert.equal(resets, 2, 'next explicit submission may retry once');
  options.callback('next-token');
  window.refreshPortfolioTurnstile();
  assert.equal(window.getPortfolioTurnstileToken(), null);
  assert.equal(resets, 3, 'consumed token replaced after submission');
});
