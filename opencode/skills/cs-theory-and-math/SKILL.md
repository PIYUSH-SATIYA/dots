---
name: cs-theory-and-math
description: Explain or prove mathematics and computer science theory, including discrete math, algorithms, cryptography, operating systems concepts, and exam problems.
---

# CS theory and mathematical reasoning

## Start from the statement
- Restate precisely what is being claimed and define each symbol. Separate existence, uniqueness, distinctness, and multiplicity; these are different claims.
- List assumptions before using a theorem. If the claim is false as written, say so and provide a counterexample or corrected version.
- Prefer a proof from definitions or a named theorem whose conditions are checked explicitly.

## Proof workflow
1. Identify the quantifiers: for all, there exists, unique, or exactly k.
2. Decide which proof technique fits: direct, contrapositive, contradiction, induction, construction, or counterexample.
3. Show each logical implication; do not skip the crucial step with phrases like “obviously” or “it is clear.”
4. Check boundary and degenerate cases.
5. Explain what the proof does *not* establish.

## Equations and geometry
- For polynomial equations, distinguish algebraic roots, real roots, repeated roots, and distinct real solutions. Do not infer “three distinct intersections” from “a cubic has three roots counting multiplicity.”
- For curve intersections, substitute the line into the curve, derive the resulting polynomial, then explain how roots map back to intersection points and what happens at tangency, vertical lines, points at infinity, or degenerate curves as relevant.
- Explain why an x-coordinate determines y only when the curve equation and chosen branch/constraints make that true; do not assume single-valuedness for arbitrary curves.
- Use a numerical example after the symbolic argument, never instead of the proof.

## Algorithms and systems theory
- State the invariant and prove initialization, maintenance, and termination.
- In complexity analysis, name the input-size variable and distinguish worst-case, average-case, and amortized claims.
- For probability or statistics, name the assumptions and sample space. Don't treat a simulation as a proof.
- For cryptography, explain the mathematical operation and separately flag practical security requirements. Toy RSA code is educational, not secure cryptography.

## Exam-ready answers
When the user is preparing coursework, give a derivation they can reproduce under exam conditions, with notation consistent throughout and a clearly marked final result. Avoid both unsupported shortcuts and unnecessary research-level digressions.
