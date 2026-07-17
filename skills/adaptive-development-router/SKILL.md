---
name: adaptive-development-router
description: Use when development could trigger multiple process skills or a broad workflow mismatches the task scope.
---

# Adaptive Development Router

Use the minimum process justified by risk.

## Routes

Explicit user choice: workflows run directly, "directly edit" uses none, and
`/grill-me` starts Grill Me. Repository rules, safety, and domain
skills follow. Otherwise:

| Condition | Route |
| --- | --- |
| Explanation or research | No process skill |
| Clear, reversible change | Work directly; verify |
| Destructive request | Confirm scope and impact before any skill or action |
| Unknown or intermittent bug | `systematic-debugging`; TDD only for regression protection |
| Small approved plan | Work directly |
| Large approved plan with independent tasks | `executing-plans` |
| One blocking decision | Ask only that decision |
| Architecture, security, production, migration, public API, or irreversible work | `brainstorming` |

Assess ambiguity, scope, reversibility, impact, exposure, and verification.

## Guardrails

- Unselected process skills are inactive for this task.
- A direct route stops skill selection; begin work.
- Never auto-invoke `grill-me`. Escalate rising risk.
- Preserve secret handling, repository rules, and fresh verification evidence.
