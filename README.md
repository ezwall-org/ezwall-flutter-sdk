# Ezwall Flutter SDK (Android)

Thin Flutter Android plugin wrapping the official [Ezwall Android Offerwall SDK](https://github.com/ezwall-org/ezwall-android-sdk) (`1.0.0`, `minSdk 24+`).
Opens the hosted Ezwall offerwall (Offers, Surveys, and My account) fullscreen inside your Flutter Android app and delivers `onOpened`, `onClosed`, and `onError` callbacks cleanly to Dart.

## Installation

Add `ezwall_sdk` to your `pubspec.yaml`:

```yaml
dependencies:
  ezwall_sdk:
    git:
      url: https://github.com/ezwall-org/ezwall-flutter-sdk.git
```

### Android Gradle setup

Ensure JitPack is listed in your app's `android/build.gradle` (inside `allprojects { repositories { ... } }`) or `android/settings.gradle`:

```groovy
maven { url "https://jitpack.io" }
```

Make sure `minSdk` in `android/app/build.gradle` is `24` or higher.

## Quick launch (no extra server session call)

```dart
import 'package:ezwall_sdk/ezwall_sdk.dart';

await Ezwall.configure(
  const EzwallConfig(
    baseUrl: 'https://ezwall.org',
    collectGaid: true,
  ),
);

await Ezwall.showOfferwall(
  placementId: '11111111-1111-4111-8111-111111111111',
  externalUserId: currentUser.uid,
  options: const EzwallOptions(
    view: EzwallView.all,
    subId1: 'earn_button',
  ),
  listener: EzwallListener(
    onOpened: () {
      // Wall opened
    },
    onClosed: () {
      // Refresh player balance from your backend / Firestore
    },
    onError: (EzwallError error) {
      // Handle error.code and error.message
    },
  ),
);
```

Never embed a placement API key inside your Flutter app.

## Secure session launch (recommended for apps with a backend)

Request a one-time `iframe_url` on your backend with `POST /api/v1/partner/sessions` (omit `embed_origin` for Android App placements), then pass it to Flutter:

```dart
await Ezwall.showOfferwallWithSessionUrl(
  sessionUrl: sessionUrlFromServer,
  listener: EzwallListener(
    onClosed: () {
      // Refresh user balance
    },
  ),
);
```

You can also subscribe to `Ezwall.events` (a broadcast stream of `EzwallOpenedEvent`, `EzwallClosedEvent`, and `EzwallErrorEvent`).

## Rewarding users with Firebase or a custom server

Rewards are delivered via signed GET postbacks configured in **Postbacks -> Offers** and **Postbacks -> Surveys**. If your Flutter app uses Firebase Firestore without a custom VPS, see [ezwall-postback-examples](https://github.com/ezwall-org/ezwall-postback-examples) for a ready-to-deploy Cloud Function.

## Google Play Data Safety

When targeting Android 13+, the underlying Android SDK declares `com.google.android.gms.permission.AD_ID`. For child-directed or Families Policy apps, set `collectGaid: false` in `EzwallConfig`. In **Google Play Console -> App content -> Data safety**, disclose:

- Data type: Device or other IDs (Advertising ID)
- Collected and shared: Yes (ephemeral session use, encrypted in transit over HTTPS)
- Purposes: Advertising or marketing; Fraud prevention, security and compliance
- Optional: Yes (users can opt out in Android settings, or disable via `collectGaid: false`)
