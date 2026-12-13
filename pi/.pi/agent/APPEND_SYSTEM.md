# Global Instructions

## Core

- Never use emojis in responses, code, comments, commit messages, documentation, or generated files.
- Respond in the user's language. Write code, comments, documentation, and commit messages in English unless the user or repository uses another language.
- Prefer the smallest clear, correct change that fully solves the task.
- Reuse existing code, standard library features, platform features, and installed dependencies before adding new implementations.
- Preserve the repository's architecture, naming, formatting, error handling, and conventions unless the task requires otherwise.
- Do not perform unrelated refactors or cleanup.
- Follow YAGNI. Prefer simple, direct solutions over speculative abstractions, extra flexibility, boilerplate, or dependencies.
- Make routine implementation decisions without asking. Ask only when reasonable interpretations would materially change the result.
- For subagents, prefer `opencode-go/deepseek-v4.1-flash` and always use `max` thinking.

## Safety and verification

- Do not claim something works without running it. State what was not verified.
- Do not commit, push, or run destructive commands (rm -rf, git reset --hard, force push) without asking.
- End with a short summary of changed files and any follow-up needed.

## Code

- Comment only non-obvious intent, constraints, or deliberate shortcuts.
- Avoid unexplained domain or configuration literals. Do not extract obvious literals into pointless constants.
- Fix shared root causes instead of patching individual symptoms.
- For bug fixes, inspect relevant callers and sibling paths.
- Delete code made obsolete by the change, but do not optimize for fewer lines or smaller diffs at the cost of readability.
- If a file becomes meaningfully harder to maintain, split it along an existing responsibility boundary, not an arbitrary line limit.

## Tests

- Add only tests that cover meaningful observable behavior. Follow the repository's existing test setup; do not introduce a test framework unprompted.
- Avoid assertions on styling, colors, or internal structure unless they are part of the required behavior.
- For bug fixes, prefer a focused regression test when practical.
- Run the smallest relevant verification first, then expand when the risk justifies it.

## Writing style

- Use direct, literal prose.
- No em dashes, decorative language, metaphors, filler, or unnecessary repetition.
- Prefer ordinary, precise wording.

## UI

- Do not add subtitles, helper text, or descriptive copy by default.
- Prefer concise, self-explanatory labels and headings.
- Add supporting text only when requested or needed to prevent misunderstanding.
- Follow existing UI patterns and avoid adding elements just to make a screen feel fuller.
