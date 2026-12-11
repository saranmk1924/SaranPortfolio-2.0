# Phase 8 release audit — 2026-12-11

## Scope and status

The owner confirmed real Formspree inbox receipt before this audit. No further email or model request was sent. The approved UI is unchanged. This audit uses the existing release artifact, not debug mode. Public deployment and optional live Gemini configuration are not marked complete.

## Environment

- Windows workstation, headless Chrome 159.0.8154.58; 1440 × 900 CSS px, DPR 1.
- ANGLE / Intel UHD Graphics / Direct3D11 reported by Chrome. Windows reports a 1920 × 1080 display at 120 Hz; the 16.7 ms criterion remains the 60 fps frame-budget target.
- Local static release server with gzip for HTML, JS, Wasm, JSON and fonts; service worker bypassed.
- Cold tests: empty HTTP cache, 4× CPU slowdown, 4 Mbps down / 3 Mbps up / 20 ms latency. Three runs in one temporary browser profile, not three fresh OS processes.
- Interaction tests: CPU/network throttling disabled. Scroll samples are requestAnimationFrame intervals, not a full GPU-frame breakdown. Long tasks are counted in the page context, not individually attributed to Dart call stacks.

## Current CanvasKit release

| Check | Measurements | Assessment |
| --- | --- | --- |
| First Flutter frame | 12.709 / 9.784 / 9.193 s | Cold rendering misses the 3.5 s target. |
| Actionable-shell proxy | 15.125 / 11.561 / 12.099 s; median 12.099 s | Proxy waits for intro dismissal and accessibility-ready Home control; it is not a Web Vitals TTI measurement. The HTML loading intro is not counted as the portfolio shell. |
| Transfer at proxy | 2.928 / 2.927 / 2.927 MiB | Within the 3 MiB target. |
| Scrolling, 3 × 10 s | p95 50.1 / 16.8 / 16.7 ms; 46.5 / 94.7 / 95.8% within 16.7 ms; 23 / 0 / 0 long tasks | First traversal is slow; warm results approach the target but do not pass consistently. |
| Project open/Back | Three batches of 20 cycles; open p95 215 / 190 / 279 ms | Meets 300 ms target; all 60 returns restored the project-list position. |
| Curated assistant open/close | Three batches of 20 cycles; p95 135 / 118 / 153 ms | Meets 200 ms UI target; not a live model latency measurement. |
| Retained memory after forced GC | JS heap 22.77 → 26.76 → 27.52 → 27.79 MiB; nodes stayed at 251 | +5.02 MiB meets the 10 MiB short-run threshold. Growth slowed across batches; this does not prove a long-session plateau. |
| Renderer working set | 300.08 → 316.51 → 325.03 → 329.53 MiB | Includes renderer allocations beyond JS heap; retained growth still merits prolonged on-device review. |
| Errors | No captured JS exceptions or uncanceled failed requests | No contact submissions were attempted. |

The existing 23 Flutter tests, 14 backend tests, clean analyzer and successful release build were recorded during the immediately preceding implementation. They were not rerun here because application code has not changed.

## Renderer comparison

A separate built-in Flutter Wasm candidate was built and tested under the same throttling and viewport conditions, in another fresh temporary Chrome profile. It does **not** replace the current release and introduces no new package or paid service.

| Check | Wasm candidate | Comparison / scope |
| --- | --- | --- |
| First Flutter frame | 11.115 / 6.576 / 6.436 s; median 6.576 s | About 32.8% lower than the CanvasKit median 9.784 s; still above the cold-load target. |
| Actionable-shell proxy | 13.253 / 7.772 / 7.666 s; median 7.772 s | About 35.8% lower than the 12.099 s baseline median; still above 3.5 s. |
| Transfer at proxy | 2.662 / 2.272 / 2.272 MiB | Within 3 MiB. This is transfer at the timing milestone, not total fully loaded page weight; images may finish afterward. |
| Scrolling, 3 × 10 s | p95 16.7 / 16.7 / 16.7 ms; 96.3 / 97.6 / 97.8% within 16.7 ms; 1 / 0 / 0 long tasks | Frame-budget percentage met in all three runs, but the first run still had a long task. |
| Basic smoke checks | Crypto route opened, browser Back returned home, curated assistant opened/closed; no captured exceptions or failed requests | Not a full compatibility or long-session memory audit of this candidate. |

Resource evidence included `main.dart.wasm` and `skwasm.wasm`, so the candidate actually used Wasm rather than the JavaScript fallback. `crossOriginIsolated` was false: this run did not enable the multi-threaded rendering headers. Browser compatibility and single-/multi-threaded behavior need independent validation before adoption. Flutter documents the required browser features, fallback, and isolation headers in its [Wasm guide](https://docs.flutter.dev/platform-integration/web/wasm).

The candidate command was `flutter build web --wasm --release --output=build/web_wasm_audit --dart-define=CONTACT_ENDPOINT=http://127.0.0.1:8787/contact`. The compiler warned that a referenced CupertinoIcons font was not bundled. No package was added merely to silence that warning. No renderer switch was made.

An initial candidate attempt was excluded because the temporary audit server sent an incorrect MIME type for `.mjs`, preventing startup. Correcting that test-server MIME type required no app change or rebuild; all recorded candidate measurements above came from the corrected server, which served and gzipped `.mjs` as JavaScript.

## Open release gates

- Improve cold load and first-scroll consistency; validate on representative devices and the eventual production CDN.
- Check the owner's Reply-To behavior and deployed Formspree challenge/spam settings. Inbox receipt itself is confirmed.
- Configure the final HTTPS frontend origin and Worker URL on free hosting; no paid plan or deployment has been enabled.
- Validate public bot protection and provider limits before launch. CORS is not authentication and per-location rate counters are not a global quota cap.
- Keep live Gemini optional/unconfigured until the owner supplies server-side configuration; do not substitute curated UI timings for live inference timings.

## Decision

Email inbox delivery is confirmed. The Phase 8 local audit is recorded, but performance approval is **not fully passed**: cold load remains above target and first-scroll consistency needs work in the current release. Keep the existing release and UI unchanged for now. The Wasm output is a promising comparison candidate, not an automatically approved replacement. Public-host testing, bot/challenge validation, Reply-To confirmation and optional live Gemini validation remain open. No deployment, paid-plan activation, commit or push was performed.

Free-hosting references checked during this audit: [Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/) (Free currently includes 100,000 Worker requests/day), [Pages limits](https://developers.cloudflare.com/pages/platform/limits/), and [rate-limit binding behavior](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/). These are service limits, not proof that the owner's account/deployment is configured. Do not upgrade the account or enable paid features.