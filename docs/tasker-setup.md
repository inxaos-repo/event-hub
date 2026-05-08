# Tasker Setup — SMS Forwarding to event-hub

This profile runs on the boss's Pixel 8 via [Tasker](https://tasker.joaoapps.com/). It captures incoming SMS messages from known booking senders and forwards them to event-hub's `/v1/inbound/sms` endpoint over Tailscale.

---

## Prerequisites

- Tasker installed on Pixel 8
- Tailscale VPN active (ginaz must be reachable at its Tailscale IP)
- event-hub Phase 1 deployed on ginaz (systemd-runs-docker, port 5200)

---

## Profile: Capture Booking SMS

### Trigger: Event — Phone — Received Text

Configure as SMS received event (not MMS). Filter on sender if desired (Phase 1: no filter — server-side allow-list).

### Task: Forward to event-hub

**Action 1 — Variables → Set**
- Name: `%EVENTHUB_URL`
- To: `http://<TAILSCALE_GINAZ_IP>:5200/v1/inbound/sms`
  *(Replace with actual Tailscale IP once event-hub is deployed)*

**Action 2 — Variables → Set**
- Name: `%EVENTHUB_TOKEN`
- To: `<EVENTHUB_INBOUND_TOKEN>`
  *(Rotate periodically; store in Tasker encrypted variables)*

**Action 3 — Net → HTTP Request**
- Method: `POST`
- URL: `%EVENTHUB_URL`
- Headers:
  ```
  Authorization:Bearer %EVENTHUB_TOKEN
  Content-Type:application/json
  ```
- Body:
  ```json
  {
    "source": "sms",
    "from": "%SMSRN",
    "body": "%SMSRB",
    "received_ts": "%DATE_TIME_ISO",
    "metadata": {
      "device_id": "pixel8-damon"
    }
  }
  ```
  *(Tasker variables: `%SMSRN` = sender number, `%SMSRB` = body, `%DATE_TIME_ISO` = ISO timestamp)*

**Action 4 — Variables → Flash** (optional, for debugging)
- Text: `event-hub: %HTTPR`

---

## Server-side allow-list (Phase 1 default)

event-hub applies an allow-list filter on the server side. In Phase 1, the list includes known booking-platform shortcodes and phone numbers:

```
# Known Booker SMS senders (Phase 1 seed)
+1XXX...     # Oly Float (populate from first real SMS)
```

The list is configured in appsettings.json under `EventHub:SmsAllowList`. Default in Phase 1: **aggressive allow-list** — only known senders pass through. Unknown senders are logged to audit trail but no Telegram alert is sent.

This policy is reviewed weekly and relaxed in Phase 2 once calibration is done.

---

## Token rotation

Rotate `EVENTHUB_INBOUND_TOKEN` in:
1. ginaz env file: `/etc/event-hub/env`
2. Tasker encrypted variable on Pixel 8

---

## Troubleshooting

- **No Telegram notification:** check Tailscale is connected; check `/v1/audit` for the received SMS
- **409 Conflict:** duplicate SMS; already processed
- **401:** token mismatch — re-sync Tasker variable with `/etc/event-hub/env`
