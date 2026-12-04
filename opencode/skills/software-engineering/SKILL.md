---
name: software-engineering
description: Implement, refactor, review, or design software in an existing repository with emphasis on correctness, simplicity, tests, and maintainability.
---

# Software engineering workflow

## Before editing
- Inspect the repository: relevant files, package/build configuration, tests, existing patterns, git status, and recent context where useful. Treat the codebase—not a generic ideal architecture—as the source of truth.
- Restate the observed problem and success condition briefly. If the request is underspecified but a sensible reversible path exists, make a bounded assumption and proceed rather than interrogating the user.
- Avoid rewriting unrelated code, broad formatting churn, dependency changes without need, or introducing abstractions for hypothetical futures.
- The user tends to prefer backend/system work and has expressed dislike for UI-heavy work and Next.js; use that as a preference when choosing among equally valid paths, not as a reason to violate a project's requirements.

## Implementation principles
- Make the smallest coherent change that solves the actual problem.
- Prefer explicit data flow, clear names, simple interfaces, and observable behavior over cleverness.
- Consider error paths, input validation, resource cleanup, concurrency, security boundaries, and operational behavior where applicable.
- Preserve compatibility unless breaking changes are requested. Explain trade-offs when choosing between the quick patch and a structural fix.
- Do not add a library when a small standard-library solution is adequate. Do not hand-roll security-critical primitives.

## Validation
- Run the most relevant targeted tests first, then broader tests/build/lint if practical.
- If commands fail due to environment or missing dependencies, report that precisely; do not imply the change is verified.
- For bugs, test the prior failure case and at least one neighboring edge case.
- For performance claims, measure before and after with the same workload and note noise, warm-up, and machine/environment factors.
- Report: changed behavior, key files, checks run, and remaining risks. Keep the report honest and compact.

## Code review mode
- Prioritize defects by impact: correctness/security/data loss first, then performance, reliability, maintainability, style.
- Give file/line references when available and explain the concrete failure scenario. Avoid vague feedback such as “this could be cleaner.”
- Don't invent a bug to fill a review. Say when a concern is speculative or depends on unstated requirements.
