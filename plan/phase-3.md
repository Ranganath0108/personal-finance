# Phase 3: Ingestion & auto-categorisation (outline)

Refine when Phase 2 is done. Parsers are pluggable rules, never per-bank code (D-07).

- **P3-01** `raw_messages` + authenticated ingestion webhook on FastAPI (retry-safe; stores raw first)
- **P3-02** Parser engine driven by a `parse_rules` table (regex/template per bank or UPI format)
- **P3-03** Transaction creation with dedupe via `(user_id, source, external_ref)`
- **P3-04** "Unparsed" inbox UI: review, fix, and create a rule from an example
- **P3-05** Email ingestion (Gmail API or forwarding address)
- **P3-06** SMS ingestion via phone-side forwarder (Android app / iOS Shortcut) to the webhook
- **P3-07** Auto-categorisation: merchant rules, learned from the user's own corrections
- **P3-08** Statement upload (CSV, then PDF) as fallback
- **P3-09** Per-user ingestion tokens and a setup guide for testers

**Open:** Gmail API OAuth verification limits for testers; iOS SMS forwarding options.
