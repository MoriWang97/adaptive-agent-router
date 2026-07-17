---
name: adaptive-development-router
description: Use when development could trigger multiple process skills or a broad workflow mismatches the task scope.
---

# Adaptive Development Router

Use the minimum process justified by risk. This selects process skills.

## Routes

Explicit user choice: named workflows run directly, "directly
edit" uses none, and `/grill-me` invokes only `grill-me`. Repository rules,
safety, and domain skills are next. Otherwise:

| Condition | Route |
| --- | --- |
| Explanation or research | No process skill |
| Clear, reversible change | Work directly; verify |
| Unknown or intermittent bug | `systematic-debugging`; TDD only for regression protection |
| Approved plan | Skip brainstorming; use `executing-plans` when useful |
| One blocking decision | Ask only that decision |
| Architecture, security, production, migration, public API, or irreversible work | `brainstorming` |

Assess ambiguity, scope, reversibility, impact, exposure, and verification
cost.

## Guardrails

- Unselected process skills are inactive for this task.
- A direct route stops skill selection and begins the work.
- Explain only heavy workflows or decisions.
- Never invoke `grill-me` automatically. Escalate when risk increases.
- Preserve destructive-action confirmation, secret handling, repository rules,
  and fresh verification evidence.
