# VirungaPay Mobile

Flutter tourist wallet for VirungaPay. Mirrors the PWA tourist flows: email OTP login, wallets, pay (tips / card top-up / mobile money / QR), activity, and profile.

Operator, guide, and driver roles are not supported in this build yet — those users see a short message and can log out.

## Setup

```bash
cp .env.example .env
# set API_URL to your backend, e.g. http://localhost:8080
flutter pub get
```

### iOS Simulator / Android emulator notes

- iOS Simulator can reach `http://localhost:8080` on the host.
- Android emulator should use `http://10.0.2.2:8080` instead of `localhost`.
- Physical devices need your machine’s LAN IP (and cleartext/HTTP allowed in debug).

## Run

```bash
flutter run
```

## Structure

```
lib/
  core/          theme, router, env
  data/          API client, session, models
  features/      auth, shell, wallets, pay, activity, profile
  widgets/       shared UI pieces
```

## Backend

Calls `{API_URL}/v1/...` with `Authorization: Bearer <token>`. Same contract as the PWA (`virungapay-pwa-app`).

## KYC (Sumsub)

Profile → **Verify identity** launches the Sumsub MobileSDK. Wallets and Pay stay locked until `kyc_status` is `verified`.

Backend env (sandbox or production credentials from the Sumsub dashboard):

```bash
SUMSUB_APP_TOKEN=...
SUMSUB_SECRET_KEY=...
SUMSUB_LEVEL_NAME=basic-kyc-level   # must match your dashboard level exactly
SUMSUB_WEBHOOK_SECRET=...           # optional; for POST /v1/webhooks/sumsub
```

Mobile endpoints used:

- `POST /v1/kyc/access-token`
- `POST /v1/kyc/sync`
