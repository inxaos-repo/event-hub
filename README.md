# event-hub

Personal-event ingestion service. Watches multiple channels (SMS via Tasker, email forwarded by mail-hub, manual via Telegram), extracts appointment data, confirms with the user, writes to Ionos calendar via EWS.

**Status:** Phase 1 — design complete, implementation pending.
📖 [Full design & phasing on the wiki](https://wiki.k8s.inxaos.com/plans/event-hub)

---

## Architecture

```
Source channels                    event-hub                Ionos
─────────────────                  ─────────                ─────
SMS via Tasker      ─POST /v1/inbound/sms─────┐
mail-hub forward    ─POST /v1/inbound/email───┼─▶ extract ─▶ Telegram ─▶ EWS write ─▶ 📅
Telegram → Bob      ─POST /v1/inbound/manual──┤             approval
reMarkable / voice  ─POST /v1/inbound/manual──┘             gate
                                                                      │
                                                                      ▼
                                                            calendar-hub (wiki #246)
                                                            reads Ionos, serves kiosks
```

**Layering:**

| Service | Role | Direction |
|---|---|---|
| **mail-hub** | Channel adapter — IMAP-attached iCal handoff | inbound only |
| **event-hub** (this repo) | Ingest brain — extract, confirm, write | inbound only |
| **calendar-hub** ([wiki #246](https://wiki.k8s.inxaos.com/plans/calendar-hub-design-2026-04-29)) | Serve layer — read & distribute | outbound only |

---

## Related

- 📖 [Wiki plan page](https://wiki.k8s.inxaos.com/plans/event-hub)
- 🔗 [mail-hub repo](https://github.com/inxaos-repo/mail-hub)
- 🔗 [mail-hub#23](https://github.com/inxaos-repo/mail-hub/issues/23) — critical EWS NTLM lesson (read before implementing Calendar/)
- 📖 [calendar-hub design wiki #246](https://wiki.k8s.inxaos.com/plans/calendar-hub-design-2026-04-29)
- 📖 [Calendar & Mail Stack Index wiki #314](https://wiki.k8s.inxaos.com/reference/calendar-mail-stack-index)

---

## Quick Start

See [`docs/architecture.md`](docs/architecture.md) for the design. Phase 1 implementation lands in PR #1.

### Development Setup

> Phase 1 implementation pending. See [wiki plan](https://wiki.k8s.inxaos.com/plans/event-hub) for development setup notes once Phase 1 PR is filed.

---

## Repository Layout

```
event-hub/
├── docs/
│   ├── architecture.md        ← layering, design decisions, phasing
│   ├── tasker-setup.md        ← Pixel 8 + Tasker HTTP POST profile config
│   ├── webhook-spec.md        ← /v1/inbound/* API contract
│   └── extractors.md          ← how to add a new extractor
├── src/
│   ├── EventHub.Core/         ← domain models, interfaces (Phase 1 PR)
│   ├── EventHub.Extractors/   ← extractor registry + BookerSmsExtractor (Phase 1 PR)
│   ├── EventHub.Calendar/     ← EWS writer, re-uses NtlmEwsCredentialHelper (Phase 1 PR)
│   ├── EventHub.Telegram/     ← approval gate with inline buttons (Phase 1 PR)
│   └── EventHub.App/          ← ASP.NET 9 host, endpoint wiring (Phase 1 PR)
└── tests/
    └── EventHub.Tests/        ← unit + integration tests (Phase 1 PR)
```

---

*Maintained by Bob the Skull. Design origin: 2026-05-08 main session.*
