# event-hub — Architecture

> Full design and rationale lives on the wiki: https://wiki.k8s.inxaos.com/plans/event-hub
>
> This doc is a local summary. When in conflict, the wiki is authoritative.

---

## What it does

event-hub ingests personal-event signals from multiple channels, extracts appointment data, presents a Telegram inline-button approval gate, and writes confirmed events to Ionos calendar via EWS.

## Layering

| Service | Role | Direction | Input | Output |
|---|---|---|---|---|
| **mail-hub** | Channel adapter — IMAP-attached iCal handoff | inbound only | IMAP INBOX | EWS calendar (direct, Phase A) + event-hub forward (Phase B, future) |
| **event-hub** (this) | Ingest brain — extract, confirm, write | inbound only | webhook from many sources | EWS calendar |
| **calendar-hub** | Serve layer — read & distribute | outbound only | EWS calendar (pull) | iCal feeds for kiosks |

event-hub and calendar-hub never talk to each other. They both talk to Ionos calendar (the canonical store).

## Project structure

```
src/
  EventHub.Core/         ← domain models (AppointmentProposal, InboundEnvelope, AuditRecord),
                           interfaces (IExtractor, IApprovalGate, ICalendarWriter)
  EventHub.Extractors/   ← extractor registry + BookerSmsExtractor + future Tier 1 extractors
                           see docs/extractors.md for how to add one
  EventHub.Calendar/     ← EWS writer; re-uses NtlmEwsCredentialHelper from mail-hub
                           ⚠️  MUST set UseManagedNtlm switch before any HttpClient — see mail-hub#23
  EventHub.Telegram/     ← Telegram Bot approval gate (inline buttons: Confirm / Cancel)
  EventHub.App/          ← ASP.NET 9 minimal API host
                           endpoints: /v1/inbound/sms, /v1/inbound/email, /v1/inbound/manual,
                                      /healthz, /v1/audit
tests/
  EventHub.Tests/        ← unit + integration tests; BookerSmsExtractor fixture included
```

## Inbound endpoints

See `docs/webhook-spec.md` for the full API contract.

| Endpoint | Source | Phase |
|---|---|---|
| `POST /v1/inbound/sms` | Tasker on Pixel 8 | Phase 1 |
| `POST /v1/inbound/email` | mail-hub forward (Phase B) | Phase 2 |
| `POST /v1/inbound/manual` | Bob/Telegram, any channel | Phase 1 |
| `GET /healthz` | k8s liveness/readiness | Phase 1 |
| `GET /v1/audit` | Bob audit queries | Phase 1 |

## Key design decisions

See wiki for full rationale. Short version:

- Service name is **event-hub** (not sms-hub) — generalized to multi-source
- **mail-hub stays narrowly focused** on iCal handoff; non-iCal → event-hub forward is Phase 2
- **calendar-hub stays as-is** — reads Ionos, serves kiosks. Separate service, separate concern.
- **Human gate is Phase 1** — not deferred. `POST /v1/inbound/manual` needs it from day one.
- **EWS auth:** managed NTLM via `AppContext.SetSwitch("System.Net.Security.UseManagedNtlm", true)`. See mail-hub#23.
- **Storage:** SQLite. Idempotency UID: `{source}-{sha256(from + received_ts + body[:100])[:16]}`
- **No outbound SMS, no Twilio.** Inbound only. Deferred indefinitely.

## Cross-links

- [Wiki plan page](https://wiki.k8s.inxaos.com/plans/event-hub)
- [mail-hub repo](https://github.com/inxaos-repo/mail-hub)
- [mail-hub#23 — EWS NTLM RCA](https://github.com/inxaos-repo/mail-hub/issues/23)
- [calendar-hub wiki #246](https://wiki.k8s.inxaos.com/plans/calendar-hub-design-2026-04-29)
- [Calendar & Mail Stack Index wiki #314](https://wiki.k8s.inxaos.com/reference/calendar-mail-stack-index)
