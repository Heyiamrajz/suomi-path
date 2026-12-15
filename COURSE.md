# Structured Finnish course (A0–B2)

The existing lessons, tools, authentication gate and Supabase progress table remain in use. The course adds 25 original chapters (five per level), 100 key phrases, 25 four-line dialogues, 200 scored questions, optional listening/dictation, 25 open-response tasks and five mixed reviews. These are supplementary learning materials, not a complete accredited CEFR syllabus or official YKI test.

## Data and progress
- course-content.js contains original lesson content and contextual reading questions.
- course.js adds the Course screen after the authenticated engine and existing upgrade script load.
- Permanent chapter IDs start with course-. Do not rename them or change question IDs after release.
- The eight scored questions use the existing personal-best XP rule (10 XP per correct answer; only improvement earns XP). Passing requires at least six correct. Optional listening and mixed reviews do not award XP.
- Writing responses use the existing per-user notes field; progress uses the existing local save / Supabase sync pipeline. No database migration or paid service is needed.
- Device Finnish speech synthesis is optional; writing/speaking tasks are self-checked, not graded by AI.
- New content is static, publicly fetchable website assets containing no user data. The learning UI still requires sign-in.

## Tests
Run `node --test tests/course.test.cjs` for the actual engine and course code in a minimal DOM. It tests content shape, unique IDs, legacy progress retention, chapter pass, lower/equal/better retry XP and local persistence.
Run `python tests/course_browser.py` with Python Playwright and Chromium for the local browser regression using mocked Supabase. It does not test the real Supabase project. In the development environment the Chromium executable was missing, so this browser suite could not be executed. Real account, cross-device sync and deployment require manual verification.
