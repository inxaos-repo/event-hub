# event-hub Webhook Specification

Version: 0.1 (Phase 1 draft)

---

## Authentication

All endpoints require Bearer token authentication:

```
Authorization: Bearer <EVENTHUB_INBOUND_TOKEN>
```

Token is configured via environment variable `EventHub__InboundToken`.

---

## Common Envelope

All inbound endpoints accept the same top-level envelope:

```json
{
  "source": "sms | email | manual",
  "from": "<sender identifier — phone number, email address, or submitter name>",
  "body": "<raw message body>",
  "received_ts": "<ISO 8601 UTC — e.g. 2026-05-08T21:00:00Z>",
  "metadata": { ... }
}
```

### Source-specific `metadata`

#### `sms`
```json
{
  "device_id": "pixel8-damon",
  "carrier_name": "T-Mobile"
}
```

#### `email`
```json
{
  "message_id": "<rfc822-message-id>",
  "subject": "Email subject line",
  "mail_hub_version": "1.2.3"
}
```

#### `manual`
```json
{
  "submitted_by": "bob:telegram",
  "channel": "telegram",
  "note": "Optional free-text note from submitter"
}
```

---

## Endpoints

### `POST /v1/inbound/sms`

Ingest an SMS message from Tasker on the boss's Pixel 8.

**Request:** Common envelope with `source: "sms"`.

**Response (202 Accepted):**
```json
{
  "audit_id": "sms-a1b2c3d4e5f6a7b8",
  "status": "queued",
  "message": "SMS received; extractor running."
}
```

**Response (409 Conflict — duplicate):**
```json
{
  "audit_id": "sms-a1b2c3d4e5f6a7b8",
  "status": "duplicate",
  "message": "Already seen this message."
}
```

---

### `POST /v1/inbound/email`

Ingest an email envelope forwarded by mail-hub (Phase 2).

**Request:** Common envelope with `source: "email"`.

**Response:** Same 202/409 shape as `/v1/inbound/sms`.

---

### `POST /v1/inbound/manual`

Manually ingest an event description from any channel (Bob, Telegram, CLI, etc.).

The `body` field is a free-text description of the event. Phase 1 passes it through to the Telegram approval gate with `submitted_by` metadata. Phase 3 adds LLM extraction for poorly-formed descriptions.

**Request:** Common envelope with `source: "manual"`.

**Response:** Same 202/409 shape.

---

### `GET /healthz`

Liveness/readiness probe.

**Response (200):**
```json
{ "ok": true, "status": "live" }
```

---

### `GET /v1/audit`

Query the SQLite audit log. Supports simple filters.

**Query params:** `?limit=20&source=sms&status=confirmed`

**Response (200):**
```json
{
  "records": [
    {
      "audit_id": "sms-a1b2c3d4e5f6a7b8",
      "source": "sms",
      "from": "+13601234567",
      "received_ts": "2026-05-08T21:00:00Z",
      "status": "confirmed",
      "ews_item_id": "AAMkAGI...",
      "created_at": "2026-05-08T21:00:05Z"
    }
  ],
  "total": 1
}
```

---

## Idempotency

All inbound endpoints are idempotent. The `audit_id` is deterministic:

```
audit_id = "{source}-{sha256(from + received_ts + body[:100])[:16]}"
```

Submitting the same envelope twice returns `409 Conflict` with the existing `audit_id`. This is safe to retry from Tasker or any unreliable client.

---

## Error responses

| HTTP | Meaning |
|------|---------|
| 202 | Queued/accepted — extractor running or awaiting approval |
| 400 | Bad request — missing required fields |
| 401 | Missing or invalid Bearer token |
| 409 | Duplicate — already seen this message |
| 500 | Internal error — check `/healthz` and logs |
