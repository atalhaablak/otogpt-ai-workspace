# Automation idea: weekly fleet manager digest (n8n)

A weekly e-mail that tells each fleet manager what needs a decision and what is coming up, so they act before drivers
hit dead ends or deadlines. Endpoints are **ASSUMPTION** (they build on the [entitlement request](../features/fleet-entitlement-request/spec.md)
and [maintenance reminders](../features/maintenance-reminders/spec.md) specs).

| Part | Design |
|---|---|
| **Trigger** | n8n Cron, Monday 08:00 Europe/Istanbul |
| **Nodes** | Cron → HTTP: list fleets with digest enabled → Split per fleet → HTTP ×3 (pending requests, expiries in the next 30 days, last week's usage) → Code: build compact JSON (counts + IDs + masked plates) → OpenRouter: summary → Code: validate output → E-mail (SMTP/SendGrid) to the fleet's manager(s) → HTTP: log result to the API |
| **Data sources** | **.NET API only**, through a dedicated read-only service account scoped to digest endpoints. **Never direct Supabase** |
| **Secrets** | In the n8n credential store (encrypted): API client credentials, OpenRouter key, mail key. Never in workflow JSON, which is exported to git without credentials |
| **What the AI decides** | Wording, ordering by urgency, a 3–5 bullet summary in TR or EN |
| **What it does not** | It doesn't approve or reject requests, change data, choose recipients or invent numbers. Every number in the e-mail comes from the API JSON, and the Code node rejects output that contains numbers not in the input |
| **Personal data** | Only what the manager already sees in OtoGPT. Driver names are not sent to OpenRouter (IDs and masked plates only). Names are filled into a template after the AI step |
| **Failure handling** | Retry API/LLM calls 3× with backoff. If OpenRouter fails, send a **plain template digest** without a summary. If the API fails, skip that fleet and alert. n8n error workflow → Slack/Sentry alert. Idempotency key per fleet + week so a re-run doesn't double-send |
| **Success metric** | Median time from entitlement request to decision drops (target −50% ⚠️). Digest open rate > 50%. Guardrail: unsubscribe rate |
