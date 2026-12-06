# Project Development Rules

## General
- Understand the existing code before modifying it.
- Follow the approved PRD and architecture.
- Avoid unnecessary dependencies and complexity.
- Prefer maintainable, modular implementations.

## Planning
- Plan multi-file changes before implementation.
- Break work into independently verifiable milestones.
- Do not silently change approved requirements.

## Development
- Implement one milestone at a time.
- Never overwrite existing work without inspecting it.
- Keep secrets in environment variables.
- Follow established project conventions.

## Testing
- Test every meaningful change.
- Add regression tests for bug fixes.
- Never claim tests passed without executing them.
- Report failures honestly.

## Review
- Summarise changed files and decisions.
- Highlight assumptions and known limitations.
- Wait for approval at major project gates.

## Git & Commits
- Use short, SemVer-aligned Conventional Commit messages (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`) without referencing milestone numbers.
- Commit frequently in small logical batches (at least 7–8 atomic commits per milestone).
- Give every user-requested improvement or tweak its own dedicated commit.
- Never run `git push`; only commit locally so the user can push after full milestone validation.
