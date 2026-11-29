---
name: specs
kind: specs
owner: architects
summary: OpenSpec store (briefs, PRDs, changes, specs) and factory governance (catalog, guardrails, card workflows)
docs: [AGENTS.md, GUARDRAILS.md, repos.yaml]
---
The `ai-os` OpenSpec store. `repos.yaml` is the repo catalog in merge order. Cards are created here by the factory App
when spec PRs merge; `verified-on-main` on a card means the change works on `main`.
