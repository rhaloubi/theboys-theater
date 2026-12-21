# TBT Theater — mobile app (Android + iOS)

Flutter client for The Boys Theater. It talks to the Next.js backend in the
parent folder through `/api/v1/mobile/*`.

## How access works

1. Someone opens the app → **Request access** (name, email, password, optional note).
2. The account is created as `pending`. Signing in shows "waiting for approval".
3. An admin approves it on the website at **`/admin`** (Control Room).
4. The person can sign in. Optional 4-digit PIN in **Me → Set up a PIN**.

Privacy: history, searches and My List live in separate `account_*` collections,
and every query is scoped to the signed-in account. Mobile accounts never appear
in the website's profile picker or community feed. Admins manage access only;
the admin API doesn't return anyone's history.

## Backend setup (once)

In `theboys-theater/.env.local` you need `MONGODB_URI`, `TMDB_API_KEY`, `SESSION_SECRET`.
Create the first admin:

```bash
ADMIN_EMAIL=you@example.com ADMIN_PASSWORD='long-password' ADMIN_NAME=You npm run create-admin
```

## Web admin dashboard (`/admin`)

Opening `https://<your-site>/admin` redirects to `/admin/login`. The username comes from
`ADMIN_USERNAME` (default `theboys`); the password is checked against `ADMIN_PASSWORD_HASH`.
The plaintext password is never stored in the repo. To set or change it:

```bash
npm run hash-admin-password -- "new-password"
# copy the printed ADMIN_PASSWORD_HASH=... line into .env.local and into Vercel env vars
```

Dashboard sessions last 12 hours (httpOnly, SameSite=Strict cookie). 5 wrong attempts from one IP
lock the login for 15 minutes. From the dashboard you can approve / decline requests, suspend /
reactivate, reset a PIN, sign someone out of every device, make admins, and delete accounts.
It never shows anyone’s watch history or searches.

## Run the app

```bash
cd mobile
flutter pub get
# against production (default: https://theboys-theater.vercel.app)
flutter run
# against local `npm run dev` from an Android emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

Release builds: `flutter build apk --release --dart-define=API_BASE_URL=https://your-domain`
(iOS: `flutter build ipa`, needs a Mac with Xcode).

## Security details

- Session token stored in Android Keystore / iOS Keychain (this device only).
- Passwords and PINs hashed with scrypt on the server; PINs also peppered with `SESSION_SECRET`.
- 8 wrong passwords → account locked 15 min. 5 wrong PINs → that session is destroyed.
- PIN is enforced by the server: a locked session gets `423 PIN_REQUIRED` on every data call.
  It is asked on every cold start, on every new device, and after 30 s in the background.
- Suspending or rejecting an account signs it out on all devices immediately.
- The player blocks main-frame redirects to other sites (ad hijacks).
