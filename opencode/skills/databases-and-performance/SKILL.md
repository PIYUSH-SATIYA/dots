---
name: databases-and-performance
description: Explain or improve SQL, schema design, query plans, indexes, transactions, locking, storage engines, database internals, and benchmark results.
---

# Databases and performance

## Correctness before tuning
- Inspect schema, data types, keys, constraints, cardinality, workload, and exact query before recommending an index or rewrite.
- State the expected result semantics first. A faster query that changes results is not an optimization.
- Distinguish SQL-standard behavior from engine-specific behavior. The user's course projects have used MySQL/MariaDB, while PostgreSQL internals are also an interest; do not silently mix syntax or assumptions.

## Explain the mechanism
- For a query, reason about access paths, selectivity, join order, row estimates, sorting, temporary tables, and index coverage as relevant.
- Use `EXPLAIN` and, where safe/available, actual execution plans. Interpret estimates versus observed rows and costs; don't treat optimizer cost as milliseconds.
- For indexes, explain read/write trade-offs, storage cost, leftmost-prefix behavior where applicable, covering, and why an index might not be selected.
- For transactions, distinguish isolation level, locks, MVCC/undo/redo/WAL concepts, and the observed anomaly or wait. Don't say “the database locks the table” unless that is what actually happened.
- For internals, walk the operation through parsing/planning, buffer/cache, storage, logging, concurrency, and durability only as applicable to the engine.

## Benchmark method
1. Record engine/version, schema, row count/distribution, indexes, config, and hardware constraints.
2. Use the same data and workload before/after.
3. Separate cold-cache and warm-cache tests when relevant; do not accidentally compare unlike runs.
4. Run enough repetitions and report a range/median, not false precision.
5. Check correctness and concurrency side effects.

## Teaching
Use a tiny table or trace when it clarifies a join, index traversal, transaction schedule, or buffer behavior. Then translate the same idea to the real workload. Prefer exact explanations and runnable SQL over abstract database buzzwords.
