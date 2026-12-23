# العمرابي، بوابة أولياء الأمور

## Build 18 | Private Android review

Version `1.4.0+18` (Android version code `2018`), package `sd.alumrabi.parent.flutterpreview`. This project uses fictional bundled records. It does not connect to the school, change a school password, send a report or device notification, or change the website. Contact buttons require real contact details from the school. The report form previews an unsent draft and does not save it when closed.

More now includes Settings and My Account, school contact help, and a report draft. The app saves the theme on this device, and saves the unread indicator preference and read status per fictional account. A guardian can set a four-digit local app PIN, separate from their school password. Android 11 or newer with a supported enrolled strong biometric can also enable the OS biometric prompt, with the app PIN as a fallback. The PIN is requested on sign-in and when returning after the app was hidden. There is no remote PIN reset in this private build.

Selected portraits are resized, stripped of metadata and encrypted with an Android Keystore-backed key in private app storage. They stay on the device and remain available after an app restart for the same account and student. Remove a portrait from More > Child photos. Android backup is disabled. Build 17 did not persist its session-only photo; choose it again in Build 18. Uninstalling or clearing app data removes the local state. This software needs Android 8.0 (API 26) or newer. It is separate from the production app, `sd.alumrabi.parent`.

The delivered private Build 18 uses a new signing certificate. If the private Build 17 is already installed, uninstall only that private app once before installing the delivered APK. Android clears its local data when you uninstall it. Do not uninstall the separate production app. A locally generated unsigned APK is for build verification only and is not installable.

The primary entry shows four children. Account selectors ending `411` through `419` cover, in order: one child, no linked child, suspended guardian, graduate, transferred child, data not yet published, restricted fees and notices, offline inbox, and device notification permission off. They share the same non-secret input as the main entry. Incorrect inputs and the suspended account never open the portal.

## Build and test

Tested with Flutter 3.29.3, JDK 17, Gradle 8.7, Android Gradle Plugin 8.5.2, Android SDK and build-tools 34, NDK 26.1.10909125, and CMake 3.22.1. Install the Android SDK components and run `flutter pub get`, `flutter analyze`, and `flutter test`. Set `ALUMRABI_SCREENSHOTS` to an existing writable directory for widget renders. The photo, lock and biometric widget tests mock Android responses. They verify the app's flow and data scoping; they do not substitute for a physical device test of encrypted storage, the file picker, or the system biometric prompt. The private release APK does not request Internet, notification, camera, or broad photo-storage permissions.

```sh
flutter build apk --release --split-per-abi --target-platform android-arm64
```

For a signed APK set both `ALUMRABI_PREVIEW_KEYSTORE` (PKCS12, alias `alumrabi-preview`) and `ALUMRABI_PREVIEW_STOREPASS_FILE` (path to a separately protected password file). With neither, the release is unsigned. Do not add signing files, machine-local SDK paths, guardian information, or real credentials to this project or to Git. Verify the version, application ID, signing certificate, permission list and ABI after packaging.

## Later website integration

- `SchoolGateway` keeps authentication, records, notice reads and public contact settings separate from the screens. `main.dart` currently instantiates `PrivateSchool`; its records are bundled only for this private build. Remove that provider and `assets/records.json` from a production target. The `ConnectedSchool` reference is disabled by default and was not tested against live guardian accounts in this build.
- Before enabling the live adapter, verify the deployed server version and scope of guardian authorization and session revocation. Use an authorized dedicated school test account. Check server-side access for empty, revoked and suspended accounts, siblings, historical records, restricted fees and targeted notices, including direct requests; client filtering is not an authorization boundary. Add Internet permission only to the production target after this check. Verify the existing production package and signer before any update.
- Configure the public WhatsApp and Facebook values in a school-managed endpoint with consent to publish; return only public contact fields, never student or guardian data. If a field is unset or invalid, the app should explain that the channel is unavailable, not open a fallback link.
- Keep posted notices in a scoped inbox, independent of push. For later Android push, ask for permission in context and handle denied permissions, disabled channels, rotation and logout. Keep lock-screen notification text generic. Use server-authorized targeting and an idempotent summary event; refresh the inbox on open or reconnect. Do not promise instant delivery. For time-critical messages agree on a separate fallback with the school.

Reference: [Firebase Android message priority](https://firebase.google.com/docs/cloud-messaging/android-message-priority), [delivery data](https://firebase.google.com/docs/cloud-messaging/understand-delivery), [token maintenance](https://firebase.google.com/docs/cloud-messaging/manage-tokens), [Android notification permission](https://developer.android.com/develop/ui/views/notifications/notification-permission), and [Supabase row-level security](https://supabase.com/docs/guides/database/postgres/row-level-security).
