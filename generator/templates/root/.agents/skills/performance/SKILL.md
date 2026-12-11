---
name: performance
description: "Slowness, resource use or a stated performance requirement: queries, memory, rendering, load. Use when there is a measured problem or a numeric target, not to speculate."
---

# Performance

1. State the target and the workload. Without one, do not optimize.
2. Measure before changing: profiler, query plan (`EXPLAIN`), Flutter DevTools, `go test -bench`.
3. Change the largest cost first: an algorithm, a missing index or an N+1 before micro-tuning or a cache.
4. A cache needs an invalidation rule and must not cross users.
5. Measure again the same way and report both numbers, the data size and the machine.

Keep the simpler code when the gain is within noise.

For investigating a system resource bottleneck, [the USE method](https://www.brendangregg.com/usemethod.html) offers questions about utilization, saturation and errors; adapt them to the actual workload and environment.
