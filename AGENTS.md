# Plotly repository instructions

## Start of a session

1. Read these repository instructions and the relevant project documentation. Start with `docs/PROJECT_CONTEXT.md` and `docs/NEXT_SESSION.md`; read `docs/DECISIONS.md`, `docs/PROGRESS.md`, and `docs/TECHNICAL_NOTES.md` as relevant.
2. Inspect the source code involved before proposing or making changes. Documentation describes known state; source code remains the authority for current implementation.
3. Summarize the current project state and identify the previous stopping point before substantial work.

## During work

- Keep confirmed requirements, implemented behavior, verified behavior, planned work, ideas, assumptions, and open questions clearly distinct.
- Do not silently change product requirements or make significant product decisions. Ask the user when a decision materially changes scope or behavior.
- Explain important technical and architectural choices in plain language, including relevant trade-offs, so the user can understand the reasoning as well as the implementation.
- Preserve existing user changes. Do not edit application source as part of a documentation-only task.
- Update the relevant documentation when important discoveries or decisions occur; do not wait until the end of a session. Prefer updating existing sections over duplicating information.
- Check existing documentation before repeating an investigation; add new findings where they belong instead of restating established material.
- Update `docs/DECISIONS.md` for material product or technical decisions. Add new entries chronologically; preserve prior entries and mark superseded decisions instead of deleting them.
- Record architecture changes and durable technical discoveries, behavior, constraints, or debugging findings in `docs/TECHNICAL_NOTES.md`. For material architecture or product decisions, record alternatives, rationale, and consequences in `docs/DECISIONS.md`.
- Update `docs/PROGRESS.md` after significant work. Link to `docs/MVP_ISSUES.md` and `IOS_ARCHITECTURE_REVIEW.md` rather than copying their contents.
- The saved senior iOS review is `IOS_ARCHITECTURE_REVIEW.md`; when the user asks for that saved review, provide its contents and identify it as a static review with its recorded date and verification limits.
- Keep `docs/NEXT_SESSION.md` actionable and current when a task is wrapped up or work stops.
- Address import is deferred during preliminary testing; keep its UI entry hidden unless the user changes that decision.

## Verification and handover

- Never mark functionality complete based only on UI presence or source implementation. Record what was actually verified, how it was verified, and what remains unverified.
- Do not claim tests, builds, device checks, or external configuration were verified unless they were performed in the current task or their dated evidence is documented.
- When the user asks to wrap up a session, update all relevant documentation, verify it against the current source, update `docs/NEXT_SESSION.md`, record outstanding work, and report which files changed.
- Keep documentation concise, structured, and nonduplicative. Preserve historical decisions rather than erasing them.

## Documentation setup verification

- When establishing or consolidating the project documentation system, verify the resulting files and folder structure, summarize each canonical document, explain how repository instructions are picked up in future Codex sessions, identify important missing information, and confirm which files were saved.
- Keep documentation-only work out of application source files. Report any pre-existing source changes accurately and preserve them.
