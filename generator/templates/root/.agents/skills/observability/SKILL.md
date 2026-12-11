---
name: observability
description: "Logging, metrics, tracing, audit trails and alerts. Use when behavior must be diagnosable in operation or an action must be accountable."
---

# Observability

- Start from the question someone will ask during a failure, and record what answers it.
- Use the framework's logger with structured fields and a request id.
- Never log passwords, tokens, keys, full payloads or more personal data than needed; filter parameters.
- An audit record (who did what, to which object, when) is not a debug log: append-only, access-controlled, with a retention period.
- Alert only on what a person must act on.
- Check that the log line or metric actually appears.

For selecting diagnostic signals, the [OpenTelemetry observability primer](https://opentelemetry.io/docs/concepts/observability-primer/) explains traces, metrics and logs. It is a conceptual reference; it does not require installing OpenTelemetry or sending data to an external service.
