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

For the live contact form, use the deployed Worker endpoint:

```powershell
flutter build web --release --no-wasm-dry-run `
  --dart-define=CONTACT_ENDPOINT=https://saran-portfolio-assistant.saranmk8.workers.dev/contact
```

For a static preview with the contact form disabled, omit `CONTACT_ENDPOINT`:

```powershell
flutter build web --release --no-wasm-dry-run
```

Never use a localhost endpoint in a Firebase release build.

## 6. Preview the release bundle locally

```powershell
npx.cmd serve build/web -l 5000
```

Check the homepage, all project routes, browser Back, theme switching, contact fallback, favicon, and the four target widths: 390, 768, 1440, and 1920 px.

## 7. Deploy the Worker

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

## 8. Firebase Hosting preview channel

From the repository root after building `build/web`:

```powershell
firebase.cmd hosting:channel:deploy portfolio-preview --project saranportfolio1924
```

Preview channels have a different origin. Add that exact origin to the Worker `ALLOWED_ORIGINS` before testing contact delivery there.

## 9. Firebase production deployment

```powershell
firebase.cmd deploy --only hosting --project saranportfolio1924
```

Production URL:

```text
https://saranportfolio1924.web.app
```

## 10. Safe post-deployment smoke checks

```powershell
Invoke-WebRequest https://saranportfolio1924.web.app/
Invoke-WebRequest https://saranportfolio1924.web.app/projects/crypto-research-app
```

In browser DevTools, confirm the contact preflight returns `204` and the contact POST returns `202`. A `202` means the Worker/Formspree accepted the submission; Formspree may still classify it as Inbox, Spam, or Over Limit.

## 11. Git workflow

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

