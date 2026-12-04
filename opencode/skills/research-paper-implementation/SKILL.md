---
name: research-paper-implementation
description: Read, evaluate, reproduce, or implement a research paper with emphasis on method fidelity, reproducibility, baselines, and engineering value.
---

# Paper to implementation

## Read in layers
1. Extract the problem, the claimed gap, and the paper's exact contribution.
2. Read the method and notation carefully; define unfamiliar terms and map equations to code behavior.
3. Record assumptions, datasets, splits, baselines, metrics, hyperparameters, compute, and evaluation protocol.
4. Inspect the official repository and issue history if available; identify what is actually implemented versus described in the paper.
5. Build a dependency and data-flow map before coding.

## Fidelity labels
- **Faithful reproduction:** follows the reported method and protocol closely, with deviations listed.
- **Minimal reimplementation:** implements the core method but simplifies or omits some elements.
- **Inspired prototype:** tests one idea, not the complete paper.
Do not market the latter two as a reproduction.

## Implementation sequence
- Make the smallest end-to-end baseline run first.
- Validate input/output shapes and invariants on a tiny synthetic case before spending compute.
- Add one component at a time and compare each stage against expected behavior.
- Keep configs, seeds, dataset versions/splits, dependency versions, run commands, and metrics recorded.
- Use a baseline and ablation where feasible. Investigate negative results rather than quietly changing the setup.
- Respect dataset, code, model, and paper licenses. Never assume open access means unrestricted use.

## Critical reading
- Check whether the claimed improvement follows from the experiment, whether baselines were competitive, whether the evaluation matches the use case, and whether variance/significance is handled adequately.
- Separate the author's claims from your interpretation and from independently verified evidence.
- Prefer primary sources and official artifacts for details. Cite paper sections, equations, tables, and repository files when available.
- If full reproduction is impractical, recommend a bounded experiment that tests the paper's central mechanism and clearly label its scope.

## Engineering value
The goal is not merely to run code. Make clear what the user learned, what failed, which claim is supported by evidence, and how the implementation could be evaluated or extended.
