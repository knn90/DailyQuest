# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase.

**Layout: multi-context.** `CONTEXT-MAP.md` at the repo root lists two contexts:

- **DailyQuest** (the product): `CONTEXT.md` + `docs/adr/` at the repo root.
- **AFK Loop** (Sandcastle tooling): `.sandcastle/CONTEXT.md` + `.sandcastle/docs/adr/`.

Pick the context by the files you're working in: anything under `.sandcastle/` is AFK Loop, everything else is DailyQuest.

## Before exploring, read these

- **`CONTEXT.md`** at the repo root, or
- **`CONTEXT-MAP.md`** at the repo root if it exists: it points at one `CONTEXT.md` per context. Read each one relevant to the topic.
- **`docs/adr/`**: read ADRs that touch the area you're about to work in.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront. The `/domain-modeling` skill (reached via `/grill-with-docs` and `/improve-codebase-architecture`) creates them lazily when terms or decisions actually get resolved.

## Existing product and design docs

This repo predates `CONTEXT.md` and already carries two hand-written docs at the root. Read them when they're relevant, and prefer their vocabulary:

- **`PRODUCT.md`**: what DailyQuest is for and who it serves.
- **`DESIGN.md`**: the design system and visual language.

When `CONTEXT.md` and these disagree, `CONTEXT.md` wins for domain vocabulary; `DESIGN.md` wins for anything visual.

## File structure

This repo:

```
/
├── CONTEXT-MAP.md
├── CONTEXT.md              ← DailyQuest glossary
├── docs/adr/               ← DailyQuest decisions
├── .sandcastle/
│   ├── CONTEXT.md          ← AFK Loop glossary
│   └── docs/adr/           ← AFK Loop decisions
├── Packages/Core/          ← shared kernel (SPM)
├── Features/               ← Habit, Today, Onboarding, Reminders
├── DailyQuest/             ← app target
└── DailyQuestWidget/
```

General multi-context shape:

```
/
├── CONTEXT-MAP.md
├── docs/adr/                          ← system-wide decisions
└── src/
    ├── ordering/
    │   ├── CONTEXT.md
    │   └── docs/adr/                  ← context-specific decisions
    └── billing/
        ├── CONTEXT.md
        └── docs/adr/
```

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name), use the term as defined in `CONTEXT.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in the glossary yet, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

## Flag ADR conflicts

If your output contradicts an existing ADR, surface it explicitly rather than silently overriding:

> _Contradicts ADR-0007 (event-sourced orders), but worth reopening because…_
