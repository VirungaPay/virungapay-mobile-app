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
