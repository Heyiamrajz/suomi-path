# Suomi Opettaja

A Finnish learning platform for learners progressing from beginner (A0) to intermediate (B2), with Finnish grammar, practical dialogues and exercises. Nepali-language explanations help learners connect Finnish grammar to familiar concepts.

## What is in this repository?

- Structured A0–B2 curriculum with 25 chapters, 200 scored questions and 100 dictation prompts.
- Finnish practice exercises, grammar explanations and practical everyday language.
- Web application with Supabase authentication and progress synchronization.
- Native Android and iOS learning applications with local progress and no required login.

The project is under active development. Mobile build automation exists; real-device testing, native Finnish audio quality and curriculum review remain important areas for validation. Build success is not a claim of full application testing or independently certified CEFR coverage.

## Start here

| Area | Documentation |
| --- | --- |
| Curriculum | [COURSE.md](COURSE.md) |
| Android app | [android/README.md](android/README.md) |
| iOS app | [ios/README.md](ios/README.md) |
| Android builds | [GitHub Actions](../../actions/workflows/android-build.yml) |
| iOS builds | [GitHub Actions](../../actions/workflows/ios-build.yml) |

Follow the platform-specific instructions for building and testing. For the web app, use your own Supabase project and configuration when developing against the authentication backend; never commit service-role keys, passwords or learner data. Keep existing session and progress behavior intact when changing the web app.

## Curriculum checks

From the repository root, with Node.js available:

```sh
node --test tests/course.test.cjs
node --test ios/Tests/curriculum.test.cjs
```

These checks do not replace browser, device, accessibility or language-quality testing.

## Contribute

Feedback is welcome from Finnish speakers, Nepali-speaking learners, educators and developers. Helpful contributions include:

- Correcting Finnish examples, translations and grammar explanations.
- Testing speech playback and accessibility on physical devices.
- Improving automated tests, installation instructions and documentation.
- Reporting reproducible issues with authentication or progress persistence, without sharing personal data.

Read [CONTRIBUTING.md](CONTRIBUTING.md) before submitting changes. Use [GitHub Issues](../../issues) for ordinary bug reports and suggestions, and follow [SECURITY.md](SECURITY.md) for sensitive reports.

## License

Original project software code is licensed under the [MIT License](LICENSE). Third-party dependencies and non-code materials, including educational content and assets, are not automatically covered by that grant. Verify their individual rights and licenses before reuse or redistribution.

Maintained by [Rajesh Dhakal](https://github.com/Heyiamrajz).
