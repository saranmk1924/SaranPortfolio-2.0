# Saran Portfolio: Development and Deployment Commands

Run commands from the repository root unless a different directory is shown.

## 1. Install and inspect

```powershell
flutter pub get
flutter doctor
git status
```

## 2. Local Flutter debug build

Use an unused port. If `8767` is occupied, choose another port and add that exact origin to the Worker allowlist before testing contact delivery.

```powershell
flutter run -d chrome --web-port 8767 `
  --dart-define=CONTACT_ENDPOINT=http://127.0.0.1:8787/contact
```

## 3. Local Worker development

```powershell
cd worker
npx.cmd wrangler dev --local --port 8787
```

The local Flutter build should use:

```text
http://127.0.0.1:8787/contact
```

Do not put Formspree secrets, Turnstile Secret Keys, or Gemini API keys in Flutter or `web/` files.

## 4. Run checks

```powershell
flutter analyze
flutter test
node --test worker/test/assistant.test.mjs worker/test/contact.test.mjs
git diff --check
```

## 5. Release web build

Use this Wasm release command for routine builds and previews so the email form stays enabled for regression testing:

```powershell
flutter build web --wasm --release `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

Only omit `CONTACT_ENDPOINT` when intentionally building a static preview with the email form disabled:

```powershell
flutter build web --wasm --release
```

Wasm builds include a JavaScript fallback. Keep the existing Firebase headers for the approved single-threaded Wasm setup. Never use a localhost endpoint in a Firebase release build.

### Preview the release locally

From the repository or feature worktree root, run:

```powershell
npx serve -s build/web -l 8772
```

Open [http://127.0.0.1:8772](http://127.0.0.1:8772). The `-s` flag supports direct links to portfolio pages, and the email form Worker allows this local origin. If port 8772 is already in use, stop the old preview server first.

## 6. Windows desktop build and run

Use the deployed Worker endpoint for a desktop build:

```powershell
flutter run -d windows `
  --dart-define=ASSISTANT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/assistant `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

Create a Windows release build:

```powershell
flutter build windows --release `
  --dart-define=ASSISTANT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/assistant `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

The executable is produced under `build/windows/x64/runner/Release/`. Distribute the entire Release folder, not just the `.exe`. These commands enable live Saro and configure the contact endpoint; see the native contact-form limitation below.

## 7. Android debug and release builds

List connected Android devices:

```powershell
flutter devices
```

Run on a connected Android device:

```powershell
flutter run -d <ANDROID_DEVICE_ID> `
  --dart-define=ASSISTANT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/assistant `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

### Workaround for a locked Gradle cache on Windows

If an Android build fails because an editor Java/Gradle helper has locked a JAR in the default Gradle cache, use the separate cache prepared during the successful APK build. Run this before the Android build command in the same PowerShell terminal:

```powershell
$env:GRADLE_USER_HOME = 'C:\Users\mksar\AppData\Local\Temp\vscode-agent-codex-sandbox-G2d8So\saro-apk-gradle'
```

This changes the Gradle cache location for this terminal and its child processes only; it does not change the project or the system-wide default. This is a machine-specific temporary folder, not a portable repository path. If temporary files are cleaned up, Gradle may need to download its distribution and dependencies again. No cache files or credentials should be committed.

### Release APK

Build a release APK:

```powershell
flutter build apk --release `
  --dart-define=ASSISTANT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/assistant `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

Build split APKs for smaller downloads:

```powershell
flutter build apk --release --split-per-abi `
  --dart-define=ASSISTANT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/assistant `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

Build an Android App Bundle for Google Play:

```powershell
flutter build appbundle --release `
  --dart-define=ASSISTANT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/assistant `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

APK output is under `build/app/outputs/flutter-apk/`; the app bundle is under `build/app/outputs/bundle/release/`.

The single release APK is `build/app/outputs/flutter-apk/app-release.apk`. These commands enable live Saro and configure the contact endpoint. `--wasm` is only for web builds, not Windows or Android.

### Mobile/desktop contact-form limitation

The current Turnstile widget is implemented in `web/index.html`, so it runs only in Flutter Web. Windows and Android builds still send contact requests to the Worker, but they do not generate a browser Turnstile token. If Formspree requires Turnstile for the form, those builds may be rejected until a native Turnstile integration or a separate protected mobile/desktop route is added. Test a real submission on each target before distributing the build.

## 8. Preview the release bundle locally

```powershell
npx.cmd serve build/web -l 5000
```

Check the homepage, all project routes, browser Back, theme switching, contact fallback, favicon, and the four target widths: 390, 768, 1440, and 1920 px.

## 9. Deploy the Worker

```powershell
cd worker
npx.cmd wrangler login
npx.cmd wrangler whoami
npx.cmd wrangler deploy
```

The Worker URL is currently:

```text
https://saran-portfolio-assistant.saranmk8.workers.dev
```

Keep provider secrets in Cloudflare/Formspree secret settings. Never commit them.

## 10. Firebase Hosting preview channel

From the repository root after building `build/web`:

```powershell
firebase.cmd hosting:channel:deploy portfolio-preview --project saranportfolio1924
```

Preview channels have a different origin. Add that exact origin to the Worker `ALLOWED_ORIGINS` before testing contact delivery there.

## 11. Firebase production deployment

Run these commands from the repository root to build the AI-enabled Wasm release with the contact form enabled, then deploy `build/web` to production Hosting:

```powershell
flutter build web --wasm --release `
  --dart-define=ASSISTANT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/assistant `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact

firebase.cmd deploy --only hosting --project saranportfolio1924 --non-interactive
```

`--non-interactive` prevents Firebase CLI from waiting for interactive prompts. If input is required, the command errors instead of waiting. It does not automatically answer yes or bypass authentication/permissions; log in beforehand. Omit this flag when you want to answer prompts manually.

This deploys production Hosting only. It does not merge Git branches; continue working on `feature/saro-assistant` without merging into `main`.

Production URL:

```text
https://saranportfolio1924.web.app
```

## 12. Safe post-deployment smoke checks

```powershell
Invoke-WebRequest https://saranportfolio1924.web.app/
Invoke-WebRequest https://saranportfolio1924.web.app/projects/crypto-research-app
```

In browser DevTools, confirm the contact preflight returns `204` and the contact POST returns `202`. A `202` means the Worker/Formspree accepted the submission; Formspree may still classify it as Inbox, Spam, or Over Limit.

## 13. Git workflow

```powershell
git status
git add -A
git diff --cached --stat
git commit -m "type: describe the change"
git push origin feature/saro-assistant
```

Review `git diff --cached` for secrets before committing. Do not commit `.env` files, API keys, Turnstile Secret Keys, or Cloudflare credentials.

Stay on `feature/saro-assistant` throughout Saro development. Do not merge into `main` without explicit approval.

## 14. Live Gemini secret and AI-enabled Wasm preview

The Gemini key stays in the Worker, never in Flutter build defines or browser code. From `worker/`, these are the commands used to upload the existing ignored `.dev.vars` key without printing it, then deploy:

```powershell
node --env-file=.dev.vars -e "const key=process.env.GEMINI_API_KEY;if(!key)process.exit(1);process.stdout.write(key)" | npx.cmd --yes wrangler secret put GEMINI_API_KEY
npx.cmd --yes wrangler secret list --format json
npx.cmd --yes wrangler deploy
```

The secret-list command lists names, not secret values. Alternatively, `npx.cmd wrangler secret put GEMINI_API_KEY` accepts a key interactively. Never commit `.dev.vars`.

Model configuration lives in [wrangler.toml](../worker/wrangler.toml): primary `gemini-3.1-flash-lite`, fallback `gemini-3.5-flash-lite`. The allowlist restricts configured models; it does not disable billing in Google. Keep the Google project on the free tier.

From the repository root, build with BOTH live endpoints so AI and the email form are enabled:

```powershell
flutter build web --wasm --release --dart-define=ASSISTANT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/assistant --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
firebase.cmd hosting:channel:deploy saro-ai-review --expires 1d --project saranportfolio1924
```

This deploys only the review channel, not the main site. The initial review used the same build flags with a temporary output directory and `--config` pointing to a temporary Firebase config whose `hosting.public` pointed to that directory. The commands above use the normal `build/web` destination.

Add the exact preview origin to Worker `ALLOWED_ORIGINS`, then redeploy the Worker. Separately authorize the preview hostname in the Cloudflare Turnstile widget settings for contact-form verification; Worker CORS does not authorize Turnstile hostnames.

Turnstile starts once on page load so verification can finish before submission. A valid token is reused; expired or failed checks restart once on an explicit submission. After a submission the next token is prepared. Automatic failure retry remains disabled, preventing an endless background retry loop. Run `node --test test/turnstile_lifecycle_test.cjs` to check this lifecycle. The UI shows sending while pending, success and cleared fields after acceptance, and an error with the draft retained on failure. Monthly over-limit submissions accepted by Formspree use the same success path; a generic 429 is not proof of acceptance. Verify acceptance in Network and Formspree.

After approval of the review, rebuild using both endpoints above and use the production command in section 11. This does not require merging the feature branch into `main`.

## Why the Worker was added

An early direct Flutter-to-Formspree design exposed the provider endpoint publicly, had no server-side rate limit, and could not safely hold provider secrets. A browser-only integration also made request-size limits, timeouts, origin checks, and abuse controls weaker. The Worker now validates and rate-limits requests, forwards only approved fields to Formspree, and keeps all private credentials server-side.

