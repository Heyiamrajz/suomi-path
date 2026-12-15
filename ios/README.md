# Suomi Opettaja for iPhone
A distinct, native SwiftUI learning app for iOS 16+. No login, no paid API or network calls, no microphone permission. Native AVSpeechSynthesizer uses the best available installed Finnish system voice. The website continues independently and app progress is device-local.

## Run or install
On a Mac with Node.js and Xcode, from repo root:
```sh
node ios/generate-curriculum.cjs
node ios/generate-icon.cjs
open ios/SuomiOpettaja.xcodeproj
```
In Xcode select your personal signing team, choose your iPhone (enable Developer Mode if required) and Run. Free personal signing has limitations and may require periodic re-signing. Alternatively, GitHub Actions builds an **unsigned** IPA artifact; it must be signed with a suitable provisioning profile before installing on a normal iPhone. The artifact is not an App Store distribution build and cannot be installed unsigned.

## Features
25 A0–B2 chapters (original website curriculum), 200 scored questions, 100 optional dictation prompts, native Finnish audio, grammar guidance in Nepali on all question feedback, sentence word tiles, role-play dialogues, searchable/saved phrases, writing drafts, mixed and targeted practice, spaced review of wrong answers and personal-best XP. Open responses are self-assessed. No CEFR certification.

## Verification
`node --test ios/Tests/curriculum.test.cjs` validates the generated data. The macOS workflow compiles and runs the pure Swift logic checks before building the app. A successful build alone does not verify physical-device audio, installation or layout. Local progress will not sync to Supabase, and removing the app may remove progress.

Generated assets (`curriculum.json` and `AppIcon.png`) are created by scripts before building.
