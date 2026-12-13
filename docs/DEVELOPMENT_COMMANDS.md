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
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

Create a Windows release build:

```powershell
flutter build windows --release `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

The executable is produced under `build/windows/x64/runner/Release/`.

## 7. Android debug and release builds

List connected Android devices:

```powershell
flutter devices
```

Run on a connected Android device:

```powershell
flutter run -d <ANDROID_DEVICE_ID> `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

Build a release APK:

```powershell
flutter build apk --release `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

Build split APKs for smaller downloads:

```powershell
flutter build apk --release --split-per-abi `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

Build an Android App Bundle for Google Play:

```powershell
flutter build appbundle --release `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

APK output is under `build/app/outputs/flutter-apk/`; the app bundle is under `build/app/outputs/bundle/release/`.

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

Run from the repository root after a successful production build in `build/web`:

```powershell
firebase.cmd deploy --only hosting --project saranportfolio1924
```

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
git push origin main
```

Review `git diff --cached` for secrets before committing. Do not commit `.env` files, API keys, Turnstile Secret Keys, or Cloudflare credentials.

## Why the Worker was added

An early direct Flutter-to-Formspree design exposed the provider endpoint publicly, had no server-side rate limit, and could not safely hold provider secrets. A browser-only integration also made request-size limits, timeouts, origin checks, and abuse controls weaker. The Worker now validates and rate-limits requests, forwards only approved fields to Formspree, and keeps all private credentials server-side.

