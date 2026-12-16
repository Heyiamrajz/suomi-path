# Contributing to Suomi Opettaja

Thank you for helping improve Finnish learning for everyone.

## Choose a contribution

- **Curriculum:** check Finnish spelling, grammar, idiomatic usage, Nepali explanations and plausible CEFR progression.
- **Mobile:** report or fix device-specific speech playback, navigation and progress problems.
- **Web:** report or fix reproducible problems with authentication, session persistence, scoring and progress synchronization.
- **Accessibility and documentation:** improve keyboard access, screen-reader support, clarity and setup instructions.

For substantial work, open an issue first so the proposed approach can be discussed.

## Submit changes

1. Fork the repository and create a descriptive branch.
2. Keep the change focused; do not overwrite existing lesson IDs or learner progress unnecessarily.
3. Follow the platform's README for setup. Run relevant existing tests and add regression coverage when practical.
4. Open a pull request describing the problem, your changes, actual test results and any limitations. For UI changes, screenshots are helpful.
5. Respond respectfully to review feedback.

For language corrections, explain the grammar or translation issue, provide the intended meaning and use original examples or material you have permission to contribute. Do not copy textbook exercises, proprietary artwork, or restricted content.

Only submit code and materials you have rights to contribute; original code contributions are intended to use the project's MIT license. Identify any third-party licenses or permissions needed for non-code contributions.

## Testing expectations

For curriculum changes, run the relevant Node.js curriculum tests. For mobile changes, identify device/OS and verify affected behavior where possible. Clearly distinguish automated build results from actual physical-device testing. For web changes that affect authentication or progress, check refresh, navigation, sign-in/sign-out, completion persistence, and improvement-only retry XP against a test account.

Never include credentials, service-role keys, user records or personal data in issues, pull requests, logs or screenshots.

## Community

Be respectful, constructive and inclusive. Learners at all levels are welcome; feedback should focus on the work, not the person.
