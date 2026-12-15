# Suomi Opettaja Android

Native Java Android app (Android 8 or later). No login, external libraries, advertising, tracking, internet permission or paid API. Uses the same original 25 A0–B2 chapters, 200 scored questions, 100 optional listening prompts and app logo as the iPhone app.

Features: native offline Finnish TTS voice selection and speed (when installed by the device TTS engine), grammar and answer feedback in Nepali, word-order tiles, text answers, dialogue playback, writing drafts, searchable saved phrases, smart review, progress, and XP only for improvements over personal best. Progress is local; no website sync.

## Build
Install JDK 17, Android SDK 35 / build-tools 35.0.0, Gradle 8.10.2 and Node. From repository root:
```sh
node android/prepare-assets.cjs
gradle -p android :app:assembleDebug
```
The Actions workflow also builds and verifies the debug-signed APK and uploads it. Share the extracted APK, not the artifact ZIP. Install using the Android package installer; allow installs from that particular source only if you trust it. Testing APK signing is not a permanent distribution key: future builds signed with different keys may require uninstalling the previous app, which can remove local progress. This is not a Google Play release.

## Local checks and CI
`node --test ios/Tests/curriculum.test.cjs` validates shared data. CI runs pure Java tests for scoring, Finnish accent sensitivity and spaced review, compiles the APK, verifies its signature and confirms it does not request internet permission. Device audio and UI require physical testing.
