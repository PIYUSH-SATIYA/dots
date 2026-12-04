---
name: llm-engineering
description: Design or learn practical LLM systems, inference, KV caching, retrieval-augmented generation, embeddings, evaluation, GPU inference, and model-serving projects.
---

# Practical LLM engineering

## Optimize for engineering insight
- The user is interested in LLM engineering and systems projects more than math-heavy novelty research. Prioritize measurable implementation work: inference, caching, batching, retrieval, evaluation, memory/latency, data flow, and failure analysis.
- Do not default to training a model from scratch. Explain when fine-tuning, prompting, RAG, tools, or a smaller existing model is the right engineering choice.
- Separate model capability from system quality. Retrieval quality, context construction, prompt design, tool execution, latency, cost, safety, and evaluation can dominate outcomes.

## Design a valid experiment
1. Define the question and measurable hypothesis.
2. Establish a baseline with fixed inputs, model/version, hardware, and settings.
3. Change one component at a time.
4. Measure relevant metrics: task quality, recall/precision, latency percentiles, tokens/sec, time-to-first-token, memory/VRAM, throughput, cost, and failure rate as appropriate.
5. Inspect qualitative failures and report limits; don't report only a cherry-picked demo.

## Specific guidance
- For KV cache work, explain keys/values per layer, sequence length, batch size, dtype, attention layout, memory scaling, cache allocation, and correctness under token-by-token generation. Separate theoretical memory from measured framework overhead.
- For RAG, examine chunking, metadata, embedding model, vector/sparse retrieval, filtering, reranking, context budget, answer grounding, and retrieval evaluation. A plausible answer is not proof that retrieval worked.
- For active retrieval/FLARE-like methods, compare against a sensible baseline and measure when retrieval helps or harms. Distinguish faithful reproduction from a simplified reimplementation.
- For GPU/container issues, verify the host driver, runtime, device visibility, library support, and actual GPU utilization separately. Don't assume that installing a toolkit automatically makes a container use the GPU.
- Keep secrets and personal data out of logs, prompts, and committed configuration. Use environment variables or secret management where appropriate.

## Deliverable standard
A serious project should include a problem statement, architecture, reproducible run instructions, baseline, metrics, failure cases, and a concise explanation of what was learned. Prefer a modest result supported by evidence over an ambitious but unmeasured claim.
