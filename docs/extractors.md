# event-hub — Extractor Guide

Extractors are stateless classes that take an `InboundEnvelope` and return an `AppointmentProposal?`.

---

## How extractors work

Each extractor is registered in `EventHub.Extractors/ExtractorRegistry.cs`. When an inbound envelope arrives, the registry runs extractors in priority order. The first non-null result wins.

Tier hierarchy (Phase 3):
1. **Tier 1 (regex/deterministic):** fast, no LLM, no false positives. Fail fast if regex doesn't match.
2. **Tier 2 (LLM via Ix qwen2.5:7b):** structured-output prompt, confidence scoring. Always human-gated (Phase 3).

Phase 1 ships with Tier 1 only.

---

## Adding a Tier 1 extractor

1. **Implement `IExtractor`** in `EventHub.Extractors/Tier1/`:

```csharp
public interface IExtractor
{
    string Name { get; }              // e.g. "BookerSms"
    IReadOnlyList<string> Handles { get; }  // source types: ["sms"], ["email"], ["manual"]
    AppointmentProposal? TryExtract(InboundEnvelope envelope);
}
```

2. **Write fixtures** in `EventHub.Tests/Extractors/` using real SMS/email samples.

3. **Register in `ExtractorRegistry`** — add to the `_tier1` list in priority order.

---

## BookerSmsExtractor (Phase 1 reference)

Handles SMS confirmations from Booker (used by Oly Float & The Soul Space and other wellness studios).

**Canonical regex:**
```
Your appt at (.+?) is on (\w{3},\s*\d{1,2}/\d{1,2})\s+(\d{1,2}:\d{2}\s*(?:am|pm))
```

**Test fixture:**
```
Your appt at Oly Float & The Soul Space is on Fri, 5/15 8:15am.
```

Expected proposal:
```json
{
  "title": "Appt at Oly Float & The Soul Space",
  "start": "2026-05-15T08:15:00",
  "duration_minutes": 60,
  "source_extractor": "BookerSms",
  "confidence": 1.0
}
```

---

## Planned extractors (Phase 2)

| Name | Source | Trigger |
|------|--------|---------|
| ThryvSmsExtractor | sms | "Your appointment at..." (Thryv pattern) |
| SquareAppointmentsExtractor | sms / email | Square Appointments notifications |
| MarianaTeKExtractor | sms | Mariana Tek booking confirmation |
| GenericDentalExtractor | email | "Your dental appointment..." |
| GenericPlumberExtractor | email | "Your service appointment..." |

Phase 3 adds an `LlmExtractor` as the final fallback tier.
