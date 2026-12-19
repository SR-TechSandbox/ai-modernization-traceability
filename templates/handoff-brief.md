# Template: Rolling Handoff Brief (Context Ledger Part 4)

> **Purpose:** Compact warm-start brief enabling seamless handoffs between SMEs, engineers, or AI models without replaying full chat logs. Aligned 1:1 with `rolling_handoff_brief` in [context-ledger.schema.json](../schemas/context-ledger.schema.json). **Checkpoint-based confirmation only** (end of session, formal handoff, or before locking `vN+1`).

---

## 1. Checkpoint & Scope Anchor

| Field | Value |
|---|---|
| **Ledger ID / Version** | `<uuid>` / `v<ledger_version>` |
| **Ledger Status** | `active` / `checkpointed` / `exported` / `compacted` |
| **Checkpoint Trigger** | `end_of_session` / `formal_handoff` / `pre_baseline_lock` |
| **Confirmed By / At (UTC)** | `@<human_owner>` / `<YYYY-MM-DDTHH:MM:SSZ>` |
| **Portfolio / Wave** | `<portfolio_id>` / `<wave_id>` |
| **Canonical Asset ID** | `<TYPE:DOMAIN:MEMBER:BASELINE_TAG>` |
| **Logical Artifact ID** | `<ART-XXX-000>` |
| **Current Baseline Version** | `v<N.M>` |
| **Node Lifecycle State** | `Legacy-Only` / `Dual-Active` / `Modernised-Only` |
| **Git–Confluence Sync State** | `In-Sync` / `Git-Ahead` / `Confluence-Ahead` / `Superseded` |
| **Target Epic Key** | `<PROJ-123>` *(or `null` -> Application Owner triage queue)* |
| **Start Fresh Requested?** | `false` *(set `true` only on explicit human "start fresh" instruction)* |

### Optional: AI Model Provenance *(include where allowed by enterprise policy)*

| Provider | Model Name | Model Version | Policy Approved? | Notes |
|---|---|---|---|---|
| `<provider_or_n/a>` | `<model_name>` | `<version_or_n/a>` | `true` / `false` | `<compact note>` |

---

## 2. Executive Handoff Summary

> *Max ~1,200 chars. Compact state summary only — no raw mainframe source code, generated documents, or full chat logs.*

`<2–4 crisp sentences: where the baseline stands, what was decided this session, what is still buffered pending confirmation, and the single most important thing the next person/model must not forget.>`

---

## 3. Active Wetware Ownership

| Role | Owner | Notes |
|---|---|---|
| **Primary SME** | `@<primary_sme>` | Core domain authority |
| **Backup SME** | `@<backup_sme>` | Continuity / leave cover |
| **Application Owner** | `@<application_owner>` | Unknown-Epic triage fallback |
| **Modernised Service Owner** | `@<modernised_service_owner_or_n/a>` | Required if `Dual-Active` |

---

## 4. Key Pointers *(Zero Raw Blobs)*

| Label | System (`git` / `confluence` / `jira` / `discovery_tool` / `postgres_overlay`) | Pointer / Reference |
|---|---|---|
| Component BRE Baseline | `git` | `<repo/path @ sha>` |
| Active Confluence Page | `confluence` | `<page_url (vN.M Active)>` |
| Open Triage / Sign-Off Ticket | `jira` | `<JIRA-KEY>` |
| Discovery Call-Graph Anchor | `discovery_tool` | `<opaque_ref>` |
| Ledger Snapshot Export | `git` | `<ledgers/ART-XXX-000/vN.json @ sha>` |

---

## 5. Pending Feedback Buffer Snapshot *(Held Until Human Gate)*

- **Buffered Items Count:** `<N>` (`approved_for_regen`: `<X>`, `buffered`: `<Y>`, `deferred`: `<Z>`)
- **Highlight(s):**
  - `FB-001` (`<affected_layer>`): `<compact summary>` — gate status: `buffered`

---

## 6. Open Risks & Immediate Next Actions

### Open Risks
- `<Risk 1 — e.g., High Risk RE-Dropped rule RULE-004 awaiting Risk/Tech approval>`
- `<Risk 2 — e.g., Confluence page v1.1 marked Reviewed; FE pre-flight blocked until reconciled>`

### Immediate Next Actions
- [ ] `<Action 1 — owner + expected gate>`
- [ ] `<Action 2 — owner + expected gate>`
- [ ] `<Action 3 — confirm checkpoint & export read-only snapshot to Git if baseline locked>`

---

## 7. Storage & Hygiene Check

- [ ] No raw mainframe source code, generated document blobs, or full chat transcripts pasted.
- [ ] All resolved decisions recorded in Part 2 (`decision_and_deliberation_log`) with Jira/LoC pointers.
- [ ] Active ledger conforms to [context-ledger.schema.json](../schemas/context-ledger.schema.json).
- [ ] Resolved drafts scheduled for compaction after read-only Git snapshot export.
