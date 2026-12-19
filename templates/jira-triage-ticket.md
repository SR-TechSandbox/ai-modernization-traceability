# Template: Single Jira Impact-Triage Ticket

> **Purpose:** Open **one** Jira impact-triage ticket per defect or BAU code-drift event before creating any amendment tasks. This prevents Jira noise and preserves an immutable audit history. **Jira-only workflow** — previously approved/closed tickets stay closed.

---

## Ticket Summary Format

`[TRIAGE] <EVENT_TYPE> | <CANONICAL_ASSET_ID> | <LOGICAL_ARTIFACT_ID>`

**Example:** `[TRIAGE] BAU-Drift | PROG:PAY:PYMT0100:BL-2026Q4 | ART-PAY-001`

---

## 1. Event & Identity Metadata

| Field | Value |
|---|---|
| **Portfolio / Wave** | `<portfolio_id>` / `<wave_id>` |
| **Canonical Asset ID** | `<TYPE:DOMAIN:MEMBER:BASELINE_TAG>` |
| **Logical Artifact ID** | `<ART-XXX-000>` |
| **Node Lifecycle State** | `Legacy-Only` / `Dual-Active` / `Modernised-Only` |
| **Is Shared / Redundant Node?** | `Yes` / `No` *(if Yes, list consumer count below)* |
| **Event Trigger** | `Defect` / `BAU Drift (On-Demand)` / `BAU Drift (Wave Checkpoint)` |
| **Pinned SCM Baseline Tag** | `<BL-YYYYQN>` |
| **Detected SCM Tag / Commit** | `<detected_tag_or_n/a>` |
| **Drifted Component Count / LoC Volume** | `<count>` components / `<loc_delta>` LoC *(if drift)* |
| **Current Sync State** | `In-Sync` / `Git-Ahead` / `Confluence-Ahead` / `Superseded` |
| **Cause Classification** | `RE-Impacting Defect` / `Business-Driven Change` / `TBD during triage` |
| **Target Epic Key** | `<PROJ-123>` *(or `UNRESOLVED` -> route to Application Owner triage queue)* |
| **Fallback Queue** | `APP-OWNER-TRIAGE` (assigned to Application Owner with Canonical Asset ID) |

---

## 2. Owner Notification & Dual-Active Tagging

- **Primary SME (Legacy):** `@<primary_sme>`
- **Backup SME (Legacy):** `@<backup_sme>`
- **Application Owner:** `@<application_owner>`
- **Modernised Service Owner *(REQUIRED if `Dual-Active`)*:** `@<modernised_service_owner>`

> **Dual-Active Guard:** If the impacted shared component is in `Dual-Active`, tag **both** the legacy artifact owner and the modernised service owner on this single triage ticket before moving out of triage.

---

## 3. Triage Decision Flow

```mermaid
flowchart TD
    A["Defect or BAU Drift Event"] --> B["Open ONE Jira Impact-Triage Ticket"]
    B --> C{"Is Node Dual-Active?"}
    C -- Yes --> D["Tag Legacy Owner + Modernised Service Owner"]
    C -- No --> E["Tag Primary/Backup SME"]
    D --> F{"Target Epic Known?"}
    E --> F
    F -- No --> G["Route to Application Owner Triage Queue"]
    F -- Yes --> H["Classify Cause"]
    G --> H
    H -- "RE-Impacting Defect" --> I["Spawn Linked Amendment Tasks\nGit/RE vN+1 + Confluence v1.1"]
    H -- "Business-Driven Change" --> J["Leave RE Baseline Untouched\nTag FE-Reimagined / Non-RE-Context"]
```

---

## 4. Compact Change / Defect Summary

> *Pointers and compact summaries only — do NOT paste raw mainframe source code or full chat transcripts.*

- **Summary (<= 5 lines):** `<what changed or failed, observed impact>`
- **Discovery / RE Tool Pointer:** `<opaque_ref_or_url>`
- **Git Baseline Path & SHA:** `<repo/path @ sha>`
- **Confluence Active Page (`vN.M`):** `<page_url>`
- **Active Legacy Consumers *(if shared node)*:** `<count>` active (`<list top consumer canonical IDs>`)

---

## 5. Linked Artifact Impact Selection *(Completed by Owner)*

Select **only** the linked artifacts that genuinely require amendment tasks. Leave unaffected artifacts untouched.

- [ ] **Component BRE (Git):** `<ART-XXX-001>` — Amendment needed? `Yes / No` — New ticket key: `<TBD>`
- [ ] **Stitched Baseline (Git):** `<ART-XXX-002>` — Amendment needed? `Yes / No` — New ticket key: `<TBD>`
- [ ] **Confluence Working Page:** `<page_url>` (clone to `vN+1`, mark prior `Superseded` & frozen) — New ticket key: `<TBD>`
- [ ] **FE Spec / Active FE Epic:** `<PROJ-456>` (tag delta `FE-Reimagined` or `Non-RE-Context`) — New ticket key: `<TBD>`
- [ ] **No Amendment Required:** Rationale recorded below; close triage ticket.

---

## 6. Immutable Audit Trail Checklist

- [ ] Prior approved/closed Jira tickets remain **closed** (do not reopen).
- [ ] Every spawned amendment ticket links back using `relates to` or `amends`.
- [ ] Overlay updated in PostgreSQL (`drift_scans.jira_triage_ticket_key`, `logical_artifacts.sync_state`, `context_ledgers` decision log pointer).
- [ ] Pending feedback buffered for explicit human confirmation before regenerating Git baseline to `vN+1`.
