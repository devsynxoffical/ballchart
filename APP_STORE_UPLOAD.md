# FiveCourt: App Store upload

| | |
|---|---|
| Bundle ID (iOS and Android) | `com.devsynx.ballchartpro` |
| Xcode team in the project | `T42TML879N` |
| Version | `version:` in `pubspec.yaml` |

The bundle ID keeps the earlier product name. Users never see it.

**Same store entry or a new one:** if the app already has an entry in App Store Connect, update that entry: a new version can change the name, icon and screenshots. Apple does not accept the same app under several bundle IDs (guideline 4.3). For a new entry, remove the old app from sale first, then change the ID in `ios/Runner.xcodeproj` and `android/app/build.gradle.kts`. An ID cannot change after the first upload.

## You need

- A Mac with Xcode 26 or newer. Apple only accepts builds made with the iOS 26 SDK or newer.
- An Apple Developer account in the team above and an app entry in App Store Connect with this bundle ID.

## Before the build

1. The server version this app needs is live.
2. `pubspec.yaml`: the version before `+` is higher than the last version in the store. The build number after `+` is higher than every build uploaded so far, TestFlight included.
3. `fivecourt.com` belongs to you and shows the pages from `website/`: `/privacy-policy`, `/terms-of-service` and `/support`. Buy the domain before the app is released, because the app links to it. `npm run build` in `website/` stops until the open fields in `website/src/content` are filled in. If you use another domain, change it in `lib/core/constants/brand.dart`.
4. The app was tried on an iPhone and an iPad. The project supports both. To ship for iPhone only, set `TARGETED_DEVICE_FAMILY` to `1` in Xcode.

## Build and upload

```bash
flutter clean && flutter pub get
```

```bash
cd ios && pod install && cd ..
```

```bash
flutter build ipa --release
```

Upload `build/ios/ipa/*.ipa` with Transporter. If signing fails, open `ios/Runner.xcworkspace`, choose the team under Signing & Capabilities, then Product, Archive, Distribute App.

`Info.plist` already answers the encryption question: the app only uses standard HTTPS. `ios/Runner/PrivacyInfo.xcprivacy` holds the privacy manifest.

## App Store Connect

- **Name, texts, screenshots and review notes:** `STORE_LISTING.md`.
- **App Privacy:** contact info (name, email), user ID, photos, audio, messages, other user content, health and fitness (height, weight, training). All linked to the user, used for app functionality, none for tracking.
- **Age rating:** the app has chat between users. Answer the questions about user content that way.
- **Description:** only features the app has.
- **Review notes:** sign-ins for an academy admin, a coach and a player, made with `create_review_users.js`. Put the passwords only into App Store Connect, never into this repository. Mention where to find reporting (hold a message), blocking (menu in a chat), the admin's list (Messages, menu, Reported messages) and account deletion (Profile, Delete account).

Then add the build to the version and submit it for review.
