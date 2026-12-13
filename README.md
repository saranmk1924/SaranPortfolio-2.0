# SaranPortfolio-2.0

Flutter portfolio for Saran M K. The Glacier Snow portfolio includes responsive sections and shareable project case studies. The portfolio assistant has a local curated mode and an optional Gemini-backed mode. Contact delivery now uses the domain-free Formspree route through the Worker. The owner has confirmed real Formspree inbox delivery. Public deployment, public abuse-control checks and Reply-To verification remain pending.

## Run the portfolio

Use Flutter 3.50.1 stable with Dart 3.14.0.

```sh
flutter pub get
flutter run -d chrome
flutter analyze
flutter test
flutter build web --release
```

Serve the release output from the site's root. Configure an SPA fallback to `index.html` for app URLs, while serving existing static files and excluding API paths from the rewrite. Native runners are scaffolded; their build toolchains have not been verified.

The post-Phase 5 UI refinement uses the original profile photo, a larger responsive role label, and a Home icon in the header. The remaining roadmap is unchanged.

## Approved implementation plan

1. **Phases 1–2 — Analysis and architecture complete.** Live Lobby informs purposeful interaction; Divyansh Shukla’s portfolio informs case studies and cited chat. Glacier Snow is the original visual identity.
2. **Phase 3 — Foundation.** Theme and adaptive layout tokens live in [core](./lib/core/); GetIt registers the router and BLoC factories centrally. The [typed content catalog](./lib/shared/content/portfolio_content.dart) contains identity, professional and personal projects, and skills. A single theme BLoC is sufficient for this phase.
3. **Phase 4 — Portfolio UI complete.** Navigation, the hero, about, professional work, personal case studies, skills, and the contact preview were implemented and reviewed.
4. **Phase 5 — Motion complete.** The portfolio uses one-shot viewport reveals, a capped project-card stagger, and short case-study transitions. Reduced motion removes the reveals and routes transition instantly. Later visual refinements added a repeating assistant orbit, an animated portrait border, mouse-driven snow, hover lifts, and a circular theme reveal starting from the toggle. The snow ticker stops when its particles expire.
5. **Phase 6 — Assistant implemented; live configuration pending.** The optional Gemini-backed assistant uses bounded conversation history to select and order verified facts. The Worker validates every selection, streams only approved text with source IDs, and declines undocumented questions. The default offline mode is labeled and uses curated answers.
6. **Phase 7 — Free Formspree integration implemented; real inbox receipt confirmed.** Server validation and limits remain in the Worker. Failed drafts are preserved; Formspree does not provide a documented idempotent retry guarantee. The form stays disabled without a Worker endpoint.
7. **Phase 8 — Current release audit recorded; cold-load and public staging gates remain open.** Run analyzer, automated tests and a release build. Run the browser checks below against the release artifact, not debug. Record the browser, device, viewport, refresh rate, and all throttling settings.
8. **Phase 9 — Setup and deployment documentation added.** Finalize setup, environment variables, service configuration, hosting, build verification and deployment instructions.

### Phase 6 assistant setup

Saro accepts typed questions and suggested prompts in both modes. Without an endpoint, it matches questions against saved portfolio answers and labels the chat offline. The offline matcher tolerates a single typo in a recognizable personal project name and asks for clarification when multiple projects match. When the Worker is unavailable, visitors can retry or request a labeled offline answer. Flutter does not call Gemini directly. The complete transcript stays in memory until reset or reload. In AI mode, completed questions and their verified source IDs fit within an 8 KiB JSON history budget. When that budget fills, Flutter prioritizes the latest two completed turns and older turns citing projects named in the new question, then sends the selected turns in conversation order. The Worker independently checks the history size and source IDs.

1. From the repository root, run `dart run tool/export_assistant_catalog.dart` whenever portfolio evidence changes. Check synchronization with `dart run tool/export_assistant_catalog.dart --check`.
2. In [worker/wrangler.toml](./worker/wrangler.toml), set `GEMINI_MODEL` to a supported Gemini model that accepts structured output and set `ALLOWED_ORIGINS` to the exact frontend origin(s). The entries included by default are only for local development.
3. In the worker directory, use `npx wrangler secret put GEMINI_API_KEY` and `npx wrangler deploy` when ready. For local `npx wrangler dev`, set the key in an ignored `worker/.dev.vars` file, not in Dart defines. Never commit that file.
4. Build or run Flutter with `--dart-define=ASSISTANT_ENDPOINT=https://YOUR-WORKER/assistant`. For local development, loopback HTTP is also supported (for example, `http://127.0.0.1:8787/assistant`). Only this public URL goes into the client.
5. Run the backend tests with `node --test worker/test/*.test.mjs` (Node.js 22+) and the client tests with `flutter test`.

The Worker caps request bodies and body-read duration, validates the payload, and applies both per-IP and shared provider rate limits before contacting Gemini. Cloudflare rate-limit counters are per location, not a global spend cap; configure the provider quota independently. Turnstile is not wired into this release. The provider selects fact references rather than sending its raw output to visitors. The Worker assembles verified answer segments after Gemini responds, then sends them as SSE; this is not token-by-token model streaming.

The deployed AI configuration uses pinned free-tier-eligible text models: `gemini-3.1-flash-lite`, then `gemini-3.5-flash-lite` on model unavailability, 429, or a connection failure. There are at most two attempts within one 18-second deadline, and each attempt consumes the shared provider budget. Invalid output and authentication failures do not trigger switching. `GEMINI_FREE_TIER_ONLY=true` restricts model IDs to this reviewed list; it does not control Google project billing. Keep the Google project on its Free tier to prevent billable usage. Shared quotas or a Google-wide outage can affect both models; the UI still offers saved offline answers.
Email inbox receipt was confirmed by the owner after the local Worker redirect-mode fix. Email setup has resumed with Formspree because the owner requires a free solution without a purchased domain.

### Phase 7 contact setup — free, no domain purchase

The selected provider is Formspree. Its current Free plan allows 50 submissions/month. No custom sender domain, Resend key, paid email inbox or new Flutter dependency is needed. The form's recipient is configured and verified in the owner's Formspree dashboard, not taken from visitor input. Do not enable a paid plan or automatic billing.

#### Local setup

1. The server variables in [worker/wrangler.toml](./worker/wrangler.toml) are configured:
   ```toml
   CONTACT_PROVIDER = "formspree"
   FORMSPREE_ENDPOINT = "https://formspree.io/f/mljnjdqj"
   ```
   Existing ignored Resend credentials are preserved but unused with this provider. Do not set a conflicting provider value in local `.dev.vars`.
2. Start the Worker from the repository root:
   ```powershell
   Set-Location worker
   npx wrangler dev --port 8787
   ```
3. In another terminal at the repository root:
   ```powershell
   flutter run -d chrome --web-port 8767 --dart-define=CONTACT_ENDPOINT=http://127.0.0.1:8787/contact
   ```
   `CONTACT_ENDPOINT` must point to the Worker, **not directly to Formspree**: Flutter expects the Worker's validated payload and HTTP 202 acceptance response. Use a free port if 8767 is occupied and include that exact origin in `ALLOWED_ORIGINS`. The 8772 local release preview origin is included too.
4. Verify the recipient email/form is active in Formspree. A live test sends a real message and consumes the monthly allowance; no automatic live submission is made by the test suite. Submit one owner-approved message, check Formspree Submissions and Gmail/Spam, and verify Reply-To reaches the visitor's supplied email.

#### Free deployment path

Keep the Worker and static host on their free plans using their hosted subdomains. Configure `ALLOWED_ORIGINS` to the exact final HTTPS portfolio origin. After the owner configures Cloudflare access, deploy the Worker and build Flutter with `--dart-define=CONTACT_ENDPOINT=https://YOUR-WORKER.workers.dev/contact`. A purchased domain is not required for this Formspree route. Live hosting, rate-limit availability on the selected Cloudflare plan, and provider spam/challenge behavior still need verification before public launch. Do not disable a Formspree CAPTCHA/challenge to hide an integration failure; implement a supported challenge flow if the form settings require one.

#### Acceptance and retries

The Worker enforces field lengths, an 8 KiB body cap/read timeout, per-IP and shared rate limits, a bounded upstream call, an allowlisted Formspree hostname, and no redirects. Only a successful HTTP response with JSON `ok: true` is acknowledged to Flutter as accepted. Formspree acceptance is **not** confirmed inbox arrival. Setup failures and rate/quota errors have safe categories; provider messages and visitor contents are not returned in diagnostics or application logs.

There is no automatic upstream retry. The stable submission identifier is included as a trace field, **not a provider deduplication guarantee**. A timeout/disconnect can occur after delivery; check before manually retrying because a duplicate is possible. The existing Resend adapter remains available for explicit `CONTACT_PROVIDER = "resend"` configurations and retains its own idempotency behavior, but it is not the current free setup.

References: [Formspree Free plan](https://formspree.io/plans), [form setup](https://help.formspree.io/articles/building-your-form/building-an-html-form/), [JSON form submission](https://formspree.io/alternatives/formsubmit).
### Public API controls (Phases 6–7)

Use a Cloudflare Worker with server-side schemas and field limits, a byte cap enforced while reading (including requests without Content-Length), per-endpoint rate limits, bounded provider calls and safe error responses. Initial limits: 16 KiB and 20 seconds for assistant requests; 8 KiB and 10 seconds for contact. Use server-verified Turnstile or equivalent on contact and on anonymous chat when abuse controls require a challenge. Test oversized and malformed bodies, invalid bot tokens, rate-limited requests, and upstream timeouts. Provider credentials stay server-side.

### Release performance acceptance targets (Phase 8)

Use Chrome Performance and Memory on a representative laptop. Establish a cold-cache baseline with fixed 4× CPU slowdown and Fast 4G; use normal settings for interaction traces. Run each scenario three times and record measured values, not just pass/fail.

| Scenario | Initial target |
| --- | --- |
| Cold load | Portfolio shell visible and actionable by 3.5 s median; no more than 3 MiB compressed transferred before that milestone, including renderer and fonts. |
| Scroll | In a 10 s top-to-bottom trace at 60 Hz, at least 95% of scroll frames finish within 16.7 ms; no app-attributed main-thread tasks over 50 ms during the gesture. |
| Navigation | Over 20 warmed project open/back cycles, p95 input-to-destination-render at most 300 ms and work scroll position restored. |
| Chat | Over 20 warmed open/close cycles, p95 to usable composer at most 200 ms; pending feedback within 100 ms of send. Measure first validated response separately against a 5 s p95 target on configured staging. |
| Memory | After warm-up, force GC at the baseline and after 20 navigation/chat cycles. Retained JS heap growth must stay below 10 MiB; inspect process memory as well because renderer/Wasm allocations may not appear in the JS heap. Investigate any sustained upward trend across runs. |

### Local release validation record (before the Glacier motion refinements)

Windows workstation, headless Chrome 159, 1440 × 900 CSS px, DPR 1. The local static server compressed HTML, JavaScript and Wasm, and the runs bypassed the service worker. Cold runs used emptied cache, 4× CPU throttling, 4 Mbps down / 3 Mbps up / 20 ms latency. The cold milestone was the Flutter view and completed launcher artwork request; it is an early shell proxy, not a production time-to-interactive claim.

| Check | Result |
| --- | --- |
| Cold shell | 7.28 s, 8.43 s, 7.64 s (median 7.64 s). About 2.51 MiB transferred each run. Transfer met the 3 MiB target; the shell timing missed 3.5 s. |
| Desktop scrolling | Three 10-second unthrottled traces. 99.7%, 100%, and 99.9% of frame intervals were within 16.7 ms; p95 was 8.6 ms in each run, with no long tasks. The host refreshed at about 120 Hz, not a representative 60 Hz laptop. |
| Case-study navigation | 20 warmed open/Back cycles per run, three runs. Open p95: 91, 87 and 118 ms. All 60 returns restored the previous scroll position. |
| Chat composer | 20 warmed open/close cycles per run with a mock Worker, three runs. Composer p95: 159, 121 and 120 ms. These are UI timings, not live model timings. The final mock browser check received a sourced answer and clean end-of-stream (HTTP 200); the pending-feedback timing was not reliably captured. |
| Memory | In a separate 20 navigation + 20 chat cycle run with the mock Worker, post-GC JS heap was 53.58 → 60.91 MiB (+7.33 MiB); node count stayed at 494. Aggregate renderer working set rose 431.39 → 455.27 MiB. The short run does not establish a long-session plateau. |
| Automated checks | Analyzer clean, 18 Flutter tests passed, 8 Worker tests passed, catalog current, and the web release build succeeded. |

The compressed release still loads a Flutter renderer before first paint. Recheck cold load on the production host and a representative device; consider comparing the Wasm build before switching renderers. Real Gemini response times require configured staging services. Local Resend inbox delivery was subsequently confirmed by the owner; production sender-domain and deployment checks remain open.

### Deployment checklist (Phase 9)

- Deploy the Worker separately and set provider secrets on that deployment. Use exact production origin values in the Worker allowlist, including the scheme. Keep the contact recipient private unless you explicitly want to publish it as a mail link.
- Build Flutter Web with Wasm for Firebase Hosting, using only public endpoints: `flutter build web --wasm --release --dart-define=ASSISTANT_ENDPOINT=https://YOUR-WORKER/assistant --dart-define=CONTACT_ENDPOINT=https://YOUR-WORKER/contact`. Omit the assistant define for offline mode.
- Upload the contents of `build/web` to an HTTPS static host. Enable compression. Serve existing files directly and rewrite missing page routes to `index.html`; do not rewrite API requests. Keep the entry HTML and bootstrap short-lived or revalidated so updates are picked up.
- Check the production root and direct case-study URLs, theme switching, reduced motion, and browser Back. On staging, verify a grounded assistant answer and an undocumented question, then send one contact message to the configured test recipient and confirm arrival and Reply-To.
- Without a configured assistant endpoint, the UI offers curated answers. Without a configured contact endpoint, the form remains disabled. Do not mark live provider checks as passed on the basis of the local mock.

### Latest interaction refinements

The portrait now tilts up to 18 degrees on pointer hover without modifying the original photograph. Viewport entrances alternate left/right over 850 ms and finish once per widget; the hero text and portrait also enter this way. AppStudio's trailing spacing is reduced. Standalone decorative technology marks use one shared motion controller and bounded pointer avoidance. They occupy desktop gutters or existing trailing section whitespace on smaller screens, not a badge row or a list of skill claims. Reduced motion disables those effects. The HTML startup screen displays “Finding a developer…” while Flutter loads, then “Match found” on the first rendered frame, without adding packages.

Local contact delivery is confirmed by the owner's receipt of “Contact form delivery diagnostic”. No further diagnostic email is needed. Live Gemini configuration, verified production sender/domain, deployment and production performance checks remain separate unfinished items; this UI refinement does not silently complete them.
Latest refinement verification: analyzer clean; all 20 Flutter tests pass; release web build succeeds. Browser checks at 390, 768, 1440 and 1920 CSS px showed the full portrait and no document horizontal overflow. The startup sequence reached both status messages and was removed after startup; reduced-motion startup also completed. All three actual case-study routes resolved; a project open/browser-Back cycle restored the previous section position. Pointer avoidance moved the Flutter badge 10 px horizontally. No JavaScript exceptions or failed requests were captured in the responsive run.

Performance remains an open limitation, not a pass: two final 10-second headless desktop scroll traces measured p95 frame intervals of 33.4 ms on first traversal and 25.0 ms warmed; 77.6% and 84.2% were within 16.7 ms, with 13 and 0 long tasks respectively. These runs do not meet the earlier 95% target and are not directly comparable to the pre-refinement host run. Static reveal content and badge artwork are repaint-isolated, and badge motion pauses outside the viewport. A short pre-optimization post-GC heap sample rose from 20.79 to 21.68 MiB; it does not establish prolonged memory stability. Production/device profiling and the previous cold-load shortfall remain unfinished.
Latest correction: removed the startup name/portfolio line and circular spinner; the loading screen now uses a 240 × 6 px animated Glacier bar (static under reduced motion). Removed all technology badge labels and backgrounds. Four local 112 px Devicon PNGs (Flutter, Firebase, Cloudflare, Java; 17,200 bytes combined) and three built-in topic symbols appear as standalone, gently moving decorations in alternating corners. Desktop marks are 52 px; narrow-screen marks are 28 px in existing section whitespace, without adding vertical spacing. Artwork source/license details are in [assets/technology](./assets/technology/README.md).

Correction checks: analyzer clean; 20 Flutter tests passed; 5 contact-backend mock tests passed; release build succeeded. Browser review at 390/768/1440/1920 px found no document horizontal overflow, retained the full portrait, loaded all four logo assets locally, and captured no JavaScript exceptions or failed requests. The startup sequence and reduced-motion dismissal passed. The earlier scrolling performance limitation remains open; it was not reclassified as passed by these layout checks. Local diagnostic email delivery remains confirmed; no further email was sent. Public sender-domain and final-site-origin configuration await owner input.
Upper-area/skills correction: all floating technology decorations are now scoped to the hero and About Me block only. Professional work, personal projects, skills and contact have no floating topic decorations. Desktop displays all seven marks within upper gutters; smaller screens keep four marks in existing trailing whitespace to avoid crowding. The shared motion controller pauses when the upper block leaves the viewport. Skills cards reuse the existing glacier photograph, decoded through a shared 640 px image provider, with a static theme-aware surface overlay (80% dark / 86% light); no blur or new motion was introduced. Conservative body-text contrast bounds are 5.91:1 dark and 4.78:1 light.

Verification for this correction: analyzer clean, 20 Flutter tests passed, release web build succeeded. Release browser screenshots reviewed at 390/768/1440/1920 px in both themes; the glacier background loaded, text remained visible, no document horizontal overflow was found, and no JavaScript exceptions or failed requests were captured. Earlier performance limitations remain open; these focused layout checks do not claim a new performance pass. Local email receipt is already confirmed; the next public email step remains sender-domain verification and exact deployed-origin configuration.
Current UI correction (supersedes the earlier corner/photographic-card variants): all seven technology marks are attached only to the portrait perimeter at every breakpoint. About Me and all subsequent sections have no floating decorations. The ring shares one visibility-gated clock, preserves reduced motion and keeps the original portrait's natural aspect ratio. Technical skills use three coordinated ice-blue/slate/teal gradient variants with theme foreground colors; the glacier photograph has been removed from the bundle again, not deleted from the repository. The desktop cursor is a small code-native faceted triangular SVG with a standard-cursor fallback; link/text-field behavior and the existing snow trail remain intact.

Current correction verification: analyzer clean; all 20 Flutter tests passed; release web build succeeded. Browser screenshots reviewed at 390, 768, 1440 and 1920 px in both themes. No document overflow, captured JavaScript errors or failed requests; no glacier background image request occurred. The new SVG cursor asset returned successfully and its computed CSS URL was verified. Previous performance limitations remain open.

Email continuation: confirmed local inbox receipt is preserved. A read-only Resend domain-list request returned HTTP 401, so domain status could not be confirmed through the current local key; no key values were printed and no email was sent. Do not infer that the previously confirmed sending path failed. Check Resend's Domains dashboard to confirm a verified sender domain before production configuration. The exact final website origin is still needed for the deployed Worker allowlist.
Visibility/focus correction: the seven portrait-edge icons now have opaque Glacier surface tiles, a primary outline and a small static shadow, rather than faded artwork. The code-drawn faceted cursor is a 36 px local PNG with a high-priority host CSS rule that survives Flutter's inline pointer style; native text and disabled cursors are preserved. The snow trail emits two depth/size variants, including branched flakes, capped at 40 particles with a 720 ms lifetime; its ticker stops after the trail clears and reduced motion disables it. The assistant alone uses a modal BackdropFilter (5 px mobile / 7 px wider screens) with a darker barrier; the filter is removed on closing, not applied to the normal page.

Verification: analyzer clean, 22 Flutter tests passed (including new snow idle/reduced-motion checks and blur removal assertions), release build succeeded. Release browser review covered 390/768/1440/1920 px, visible icon tiles and modal close controls, with no document overflow, captured JavaScript exceptions or failed requests. Over a real hovered button the engine's inline cursor was pointer while the computed cursor remained glacier_pointer.png. A blank-region screenshot changed during the snow trail and returned exactly to its baseline after idle expiry. Modal background blur and crisp dialog text were visually reviewed on mobile and desktop. These focused checks do not resolve the earlier performance audit shortfall or establish prolonged memory stability.
Latest card/navigation correction: skills cards now use static vector ice facets on varied Glacier gradients, with full-strength theme foreground text; no background photograph or continuous card animation is used. The portrait has eight evenly distributed marks (two per edge), adding a Git branch symbol to the left of Cloudflare. Custom-cursor CSS now covers HTML/body and Flutter descendants so empty gaps and semantic overlays inherit the same pointer; editable text retains its I-beam.

Case studies now use the available desktop width for a fixed in-page navigation/related-project rail. Narrow layouts have compact section links and related-project links after the content. Section scrolling respects reduced motion and the explicit ScrollController is disposed. Verified portfolio content, route names and external repository links remain unchanged.

Checks: analyzer clean, all 22 Flutter tests passed; the four responsive UI tests additionally passed after adding section-jump assertions. Release build succeeded. Browser checks covered all three case studies at 390/768/1440/1920 px, successful Functionality jumps, related-project navigation and browser Back to the previous case study. Cursor samples in four gap/assistant positions at every width all resolved to the custom cursor. Facets were visually reviewed in dark and light themes. No horizontal overflow, captured JavaScript exceptions or failed requests were found. Existing performance audit limitations remain open. Email remains at confirmed local delivery, awaiting the owner-provided sender domain and exact production website origin.
Current sidebar/scrollbar correction: case-study side content is limited to “Explore other projects”; in-page navigation and Back to top have been removed at every width. The case-study SingleChildScrollView now wraps the centered content and related-project rail, placing its scrollbar at the viewport's right edge rather than beside the article. Global ScrollbarThemeData uses Glacier primary-color thumbs, including hover/drag states, and matching CSS covers any native HTML scrollbars.

The AI Assistant summary adds the two verified words “responses” and “saved”. Personal-project rows now share their natural maximum card height, with stack labels aligned at the bottom, rather than depending on exact text wrapping. The assistant/Worker catalog was regenerated and its synchronization check passes.

Verification: analyzer clean, 22 Flutter tests pass (including desktop equal-height assertions and removed-sidebar checks), release build succeeds. Browser checks at 390/768/1440/1920 px measured all three project cards at 225 px height; all three case studies retained other-project links and had none of the removed navigation content. Related navigation and browser Back worked, with no document horizontal overflow, captured JavaScript exceptions or failed requests. Screen-edge scrollbar placement and Glacier colors were visually reviewed in dark and light themes at 1440 × 600 px. Earlier performance and production-service limitations remain open; no email was sent or credentials changed.
Assistant-edge/skills grouping correction: the dialog's list viewport now spans its complete surface width, while horizontal padding stays inside both suggestion and transcript lists. Header/footer controls retain their previous content inset. This puts the Glacier scrollbar at the dialog's outer right edge. Dart moved from Cross-platform to Languages & web, before Java; the centralized assistant/Worker catalog was regenerated and its synchronization check passes.

Verification: analyzer clean; all 22 Flutter tests pass, including a new assertion that the assistant list viewport width equals its Material dialog surface width; release build succeeds. Release browser checks at 390/768/1440/1920 px verified dialog controls and no document overflow. Additional 440 px-height screenshots at 390 and 1440 px widths visibly confirmed the scrollbar against the dialog edge. Browser text confirmed Flutter alone in Cross-platform and “Dart · Java · HTML · CSS” in Languages & web. No captured JavaScript exceptions or failed requests. Email credentials remain unchanged and no email was sent; production sender/domain input is still outstanding.
## Current email integration status — Formspree

The owner supplied `https://formspree.io/f/mljnjdqj`; it is configured in the Worker with `CONTACT_PROVIDER = "formspree"`. The selected route needs no purchased domain or Resend sender credentials. Old Resend secrets remain ignored and unchanged. The local release preview was built with `CONTACT_ENDPOINT=http://127.0.0.1:8787/contact`, enabling its existing form; no other UI layout was changed.

Checks: 14 backend tests passed (including provider selection, strict endpoint validation, redirect refusal, safe diagnostics and no automatic retry); 23 Flutter tests passed; analyzer clean; release web build succeeded. Local Worker preflight returned 204 with the exact 8772 origin and an invalid contact payload returned 400 without sending. In the release browser, a fully intercepted mock submission showed acceptance and cleared all four fields; the interception was removed afterward. No live Formspree email was sent and its inbox delivery is not yet verified. The earlier Resend receipt does not prove Formspree delivery. Next: one owner-approved real submission, confirm Formspree acceptance and Gmail receipt/Reply-To, then configure free hosting/origins and verify public challenge behavior before launch. The previous performance-audit limitations remain open. No paid plan, deployment, Git commit or push was performed.
### Confirmed Formspree delivery and next phase

On 2026-12-11 the owner confirmed receiving the real Formspree contact message. This establishes inbox receipt for the current local Worker → Formspree path, not only mock/provider acceptance. No additional test email is needed. Reply-To, public-host CORS/challenge behavior, and deployment remain separate checks. Phase 8 resumes against the existing release artifact; the approved UI remains unchanged. Live Gemini is still optional/unconfigured and must not be silently marked verified.
### Current Phase 8 audit

See the [release audit](./docs/release_audit.md) for the 2026-12-11 current-build measurements and isolated Wasm comparison. Current release navigation/dialog timing and the short-run JS heap threshold passed; cold loading and first-scroll consistency did not fully pass. The Wasm candidate improved measurements but was not adopted, and its build font warning/cross-browser checks remain open. No approved UI or renderer default was changed, no additional email was sent, and nothing was deployed or pushed. Formspree inbox receipt is confirmed by the owner. Free hosting requires the owner's Cloudflare account and final public-origin setup; live Gemini remains optional/unconfigured.
### Firebase Hosting target and favicon

The owner selected existing Firebase project/site `saranportfolio1924` at `https://saranportfolio1924.web.app/`. [.firebaserc](./.firebaserc) and [firebase.json](./firebase.json) pin that target, publish only `build/web`, and rewrite missing routes to `index.html`. Entry routes/bootstrap code revalidate to avoid stale releases; static assets have a one-hour cache policy. Firebase local cache is ignored. The Worker origin allowlist includes both `https://saranportfolio1924.web.app` and `https://saranportfolio1924.firebaseapp.com`. No Firebase services or project data were deleted, changed remotely or deployed.

The browser-tab icon now uses a local 48 × 48 PNG generated from the original assistant logo, with a new filename to avoid an old cached Flutter favicon. The legacy favicon.png is replaced too. The original logo and profile photograph remain unchanged. The local release build succeeded; browser verification decoded the new icon at 48 × 48 with HTTP 200 (7,945 bytes). Both Firebase files parse as standard UTF-8 JSON; all 14 backend tests passed after the origin configuration update. No Dart application code changed, so the unchanged Flutter widget suite was not rerun.

The owner confirmed CAPTCHA is disabled in Formspree. Public anti-bot hardening is not complete: integrate a supported widget and forward its token for provider-side verification before enabling protection and publishing. Formspree currently documents 50 submissions/month on Free, shared across the account; over-limit submissions can be held without email notifications. Do not enable billing. A production build must use the deployed HTTPS Worker URL instead of the current loopback endpoint. Before replacing the live Firebase site, finish CAPTCHA/public backend configuration and review a preview deployment. Nothing has been committed, pushed or deployed by the agent.

### Direct-contact fallback and Firebase deploy checklist

The footer provides direct contact when Formspree's monthly allowance is exhausted. Its email and phone buttons copy the owner's current public details; GitHub and LinkedIn open externally. These values live in the typed [contact data](./lib/shared/content/portfolio_content.dart). The owner updated the public email and phone in that source. The LinkedIn URL is listed on Saran's public GitHub profile. The Formspree recipient is configured independently in its dashboard and may differ from the public footer address.

Firebase CLI 15.20.0 is installed locally. In PowerShell, use `firebase.cmd` because the shell's script execution policy blocks the `firebase.ps1` shim. [firebase.json](./firebase.json) and [.firebaserc](./.firebaserc) already target the existing `saranportfolio1924` Hosting site, so do **not** rerun `firebase init hosting` or select a different project. Deployment is not automatic.

1. For a static first launch while Formspree CAPTCHA is disabled, build from the repository root using `flutter build web --release --no-wasm-dry-run` **without** `CONTACT_ENDPOINT`. The contact form is then disabled, but the footer's direct contact buttons work. The `--no-wasm-dry-run` flag keeps the currently approved CanvasKit build. This is the safest deployment candidate until public anti-bot protection is complete.
2. When ready to activate the public form later, finish the Cloudflare Worker and Formspree anti-bot setup. `npx wrangler deploy` from `worker/` will provide a `https://...workers.dev` URL. Rebuild with `flutter build web --release --no-wasm-dry-run --dart-define=CONTACT_ENDPOINT=https://YOUR-WORKER.workers.dev/contact`. Never put a localhost endpoint in a Firebase build. Include an `ASSISTANT_ENDPOINT` define only when the public assistant endpoint is configured and verified.
3. Verify `build/web` locally and check the contact fallback, project detail routes, browser Back, and tab icon. Check the build for accidental loopback URLs before sharing it.
4. Log into Firebase with `firebase.cmd login`, then check `firebase.cmd projects:list`. To preview the build on a temporary Firebase URL, run `firebase.cmd hosting:channel:deploy portfolio-preview --project saranportfolio1924`. This does **not** replace the live site. Preview URLs have a different origin: the Worker currently allows the live Firebase domains only, so preview-channel form calls will be blocked unless that exact preview origin is temporarily added to `ALLOWED_ORIGINS` and the Worker is redeployed. The static UI, footer links and navigation can still be reviewed there without form submissions.
5. Once the preview is approved, run `firebase.cmd deploy --only hosting --project saranportfolio1924` from the repository root. This updates only Hosting on the existing site, `https://saranportfolio1924.web.app/`. Verify the live root and all three project routes, including a hard refresh and browser Back. Do not deploy Functions, databases, or rules.

Formspree's Free allowance is 50 processed submissions per month **for the account**. Over-limit submissions are held without Gmail notifications; they are not a dependable unlimited mail queue. Keep the direct email link visible and add provider-side CAPTCHA before publishing the form broadly.
