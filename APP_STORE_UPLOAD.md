# BallChart Pro: App Store upload

| | |
|---|---|
| Bundle ID (iOS and Android) | `com.devsynx.ballchartpro` |
| Xcode team in the project | `T42TML879N` |
| Version | `version:` in `pubspec.yaml` |

Older notes named `com.devsynx.ballchart` and `com.devsynx.courtiq`. The project no longer uses them.

## You need

- A Mac with Xcode 26 or newer. Apple only accepts builds made with the iOS 26 SDK or newer.
- An Apple Developer account in the team above and an app entry in App Store Connect with this bundle ID.

## Before the build

1. The server version this app needs is live.
2. `pubspec.yaml`: the version before `+` is higher than the last version in the store. The build number after `+` is higher than every build uploaded so far, TestFlight included.
3. The privacy policy, the terms and a support page open in a browser. The app links to `https://ballchart.com/privacy-policy`, `https://ballchart.com/terms-of-service` and `https://ballchart.com`.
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

- **Screenshots:** iPhone 6.9 inch, and iPad 13 inch while iPad is supported.
- **App Privacy:** contact info (name, email), user ID, photos, audio, messages, other user content, health and fitness (height, weight, training). All linked to the user, used for app functionality, none for tracking.
- **Age rating:** the app has chat between users. Answer the questions about user content that way.
- **Description:** only features the app has.
- **Review notes:** sign-ins for an academy admin, a coach and a player, made with `create_review_users.js`. Put the passwords only into App Store Connect, never into this repository. Mention where to find reporting (hold a message), blocking (menu in a chat), the admin's list (Messages, menu, Reported messages) and account deletion (Profile, Delete account).

Then add the build to the version and submit it for review.
