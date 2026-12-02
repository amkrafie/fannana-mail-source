# Releasing Fannana Mail on iOS

Fannana Mail is a fork of Linagora's Twake Mail (AGPL-3.0) that talks to the
Fannana Mailflare server over JMAP.

## Identity

| Item | Value |
| --- | --- |
| Home-screen name | "Fannana Mail" on a phone set to English, «بريد فنانة» on every other, as for the other Fannana apps (`<lang>.lproj/InfoPlist.strings`, Android `values-en`/`values`); search finds it by either name on any phone (branding/README.md, «Search names») |
| Apple team | `7F7E7D3WVK`, the one team all Fannana apps use |
| App bundle ID | `net.fannana.mail` |
| Share extension | `net.fannana.mail.ShareExtension` |
| Notification service extension | `net.fannana.mail.NotificationService` |
| App group | `group.net.fannana.mail` |
| Shared keychain group | `7F7E7D3WVK.net.fannana.mail.shared` |
| Android application ID | `net.fannana.mail` |

## One-time setup

1. **Apple Developer account.** Register the three bundle IDs above, the app
   group, and enable Push Notifications, App Groups and Keychain Sharing on
   the app ID (App Groups on both extensions; Keychain Sharing on the
   notification service extension).
2. **Team ID.** Fannana Mail is signed by the same Apple team as
   «فنانة للأعمال» and «فنانة»: `7F7E7D3WVK`. It is set as `DEVELOPMENT_TEAM` for
   every target, in the fastlane Appfile, and as `AppConfig.iOSTeamId`, where
   it prefixes the keychain group the app and the notification service
   extension share. `APPLE_TEAM_ID` (environment for fastlane,
   `--dart-define` for Dart) overrides it; keep all of them equal.
3. **Firebase (push notifications).** Create a Firebase project, add an iOS
   app with bundle ID `net.fannana.mail` and an Android app
   `net.fannana.mail`, and upload an APNs auth key (.p8) under Project
   settings → Cloud Messaging. The app reads its Firebase settings from
   `configurations/env.fcm` (CI writes it from the `FIREBASE_ENV` secret with
   `scripts/setup-firebase.sh`); fill in, from the two apps' config files:
   `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_APP_ID`,
   `FIREBASE_IOS_MESSAGING_SENDER_ID`, `FIREBASE_IOS_PROJECT_ID`,
   `FIREBASE_IOS_STORAGE_BUCKET`, `FIREBASE_IOS_BUNDLE_ID`,
   `FIREBASE_IOS_CLIENT_ID`, `FIREBASE_IOS_DATABASE_URL` and the
   `FIREBASE_ANDROID_*` equivalents. Then create a Google service account
   with the Firebase Cloud Messaging API enabled and give its JSON key to the
   Mailflare server as the `FCM_SERVICE_ACCOUNT` secret; the server then
   advertises the push capability and the app registers for notifications.
4. **Signing.** `ios/fastlane/Matchfile` reads `MATCH_GIT_URL` for a private
   certificates repo of your own.

## Server

`env.file` points the app at the Fannana Mailflare server
(`SERVER_URL=https://mail.fannana.net`); the sign-in screen uses it on every
platform. Artists' addresses are `@fannana.net`. Users sign in with their email address and
their account password: the app trades them (and a two-factor code when the
account has one) for a device key at Mailflare's `POST /api/auth/device`
(`lib/features/login/data/network/mailflare_device_sign_in.dart`), shown and
revocable under Settings → Devices. An app password from Mailflare (Settings
→ App passwords), or that page's QR code scanned with the iPhone camera,
still works.

## Build

```bash
./scripts/prebuild.sh
cd ios && pod install && cd ..
flutter build ipa --release
```

Upload with Xcode Organizer or `fastlane`, then distribute with TestFlight.

## Licence

Twake Mail is AGPL-3.0, so Fannana Mail is too: anyone who receives the app
must be able to get its corresponding source. This repository stays private;
the source is published in the public repository
`https://github.com/amkrafie/fannana-mail-source` (`AppConfig.sourceCodeUrl`,
the «Source code» link next to the version in the side menu, and the App
Store description).

That repository holds one commit per released version, with no history, so
this repository's commit authors and history never become public. For each
release, from a clean checkout of the commit the build was made from:

```bash
git archive --format=tar HEAD | (mkdir -p ../snapshot && tar -x -C ../snapshot)
cd ../snapshot && git init -q -b main 2>/dev/null || true
git remote add origin https://github.com/amkrafie/fannana-mail-source 2>/dev/null || true
git fetch -q origin main && git reset -q --soft origin/main   # keep its earlier snapshots
git add -A && git -c user.name=Fannana -c user.email=support@fannana.net \
  commit -q -m "Fannana Mail <version> (<build>)" && git tag v<version>+<build>
git push origin main --tags
```

Before pushing, search the snapshot for anything private (secrets, personal
domains or addresses, real people's names in tests); scan it with gitleaks if
it is available.
