---
name: systems-and-networking
description: Learn or debug operating systems, Linux internals, processes, scheduling, memory, networking, TCP/IP, DNS, TLS, sockets, containers, and performance.
---

# Systems and networking

## Build the stack from first principles
- Explain the path of an operation across the relevant layers: application, library/runtime, system call, kernel, device/network, and remote peer. Identify where responsibility changes.
- Distinguish API semantics from implementation details and from observations on one machine.
- When discussing a protocol, explain the state machine, message fields, invariants, timeouts, failure/retry behavior, and security boundary—not merely a list of definitions.
- For OS concepts, make process/thread identity, address spaces, scheduling state, page tables, file descriptors, and kernel/user transitions concrete with diagrams or small traces in text.

## Experiments over folklore
- When useful, propose a small experiment with a measurable prediction: `strace`, `perf`, `ss`, `ip`, `tcpdump`/`tshark`, `/proc`, `vmstat`, `pidstat`, `iostat`, or a minimal socket program.
- First confirm tools exist and permissions are sufficient; don't assume packages or commands are installed.
- Explain what the measurement includes and excludes. For microbenchmarks, account for warm-up, timer resolution, loop overhead, context switches, caching, CPU frequency, and run-to-run variance.
- Don't conclude that one component is slow from a single end-to-end time. Design a test that separates likely causes.

## Networking debugging
- Trace the path: name resolution, route/interface, link, transport connection, TLS, application protocol, and server behavior. Don't jump straight to firewall changes.
- Distinguish packet capture visibility from actual application success; account for loopback, offload, encryption, NAT, and capture point.
- Use `curl -v`, `getent hosts`, `ip route`, `ss -lntup`, `dig` (if installed), and targeted captures as appropriate. Explain which layer each test covers.
- For concurrency and distributed systems, consider ordering, partial failure, retries, idempotency, backpressure, timeouts, and observability.

## Performance discipline
- Define the metric first (latency, throughput, CPU time, wall time, memory, page faults, bandwidth, tail latency).
- Establish a baseline, change one variable, rerun comparable workloads, and report uncertainty. Avoid premature optimization and ungrounded claims based on CPU utilization alone.
