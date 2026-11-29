# Plan

One file per phase, stories inside. Only the current phase is detailed; later phases are outlines and get refined when we reach them.

| Phase | File | Detail |
|---|---|---|
| 1 Cashflow & budgeting | [phase-1.md](phase-1.md) | Detailed, ready to build |
| 2 Investments & net worth | [phase-2.md](phase-2.md) | Outline |
| 3 Ingestion & auto-categorisation | [phase-3.md](phase-3.md) | Outline |
| 4 AI assistant | [phase-4.md](phase-4.md) | Outline |

## Story format
`ID` · title · **Goal** · **Acceptance** (checklist) · **Depends on** · **Status** (`todo` / `doing` / `done`).

## Rules
- Build stories in order unless "Depends on" allows otherwise.
- A story is done only when its acceptance items all hold and the change is deployed through the pipeline.
- Scope changes: log in [../DECISIONS.md](../DECISIONS.md), then edit the story. Don't silently rewrite a story.
- Don't build ahead of the current phase (hooks only).
- The plan is living. Stories and tasks can be added, split, reordered or dropped at any time. Add new ones at the right place with the next free number (never renumber done tasks), and log a DECISIONS.md entry if the change alters scope or an earlier decision.
