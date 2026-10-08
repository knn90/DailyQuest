# Domain Docs

How the engineering skills consume this repo's domain documentation.

## Contexts

`GLOSSARY-MAP.md` lists two contexts. Pick one by the files you're working in:

- **DailyQuest** (the product, everything outside `.sandcastle/`): `GLOSSARY.md` + `docs/adr/`.
- **AFK Loop** (Sandcastle tooling, `.sandcastle/`): `.sandcastle/afk-loop/GLOSSARY.md` + `.sandcastle/afk-loop/docs/adr/`.

Before exploring, read the context's glossary and the ADRs touching your area. Read whichever exist; `/domain-modeling` creates missing ones lazily as terms and decisions get resolved.

## Precedence

`GLOSSARY.md` wins for domain vocabulary, `DESIGN.md` for anything visual, over `PRODUCT.md` and every other doc.

## Use the glossary's vocabulary

When your output names a domain concept (issue title, refactor proposal, hypothesis, type or test name), use the glossary term, including where it lists synonyms to avoid.

A concept missing from the glossary is a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`).

## Flag ADR conflicts

If your output contradicts an existing ADR, say so explicitly: name the ADR and why it's worth reopening.
