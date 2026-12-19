# Template: Two-Tier Dropped-Rule Sign-Off

> **Purpose:** Govern exclusion of legacy behavior tagged `RE-Dropped` under the two-tier risk sign-off model. **Jira-only workflow.** Never paste raw mainframe source code — record LoC pointers, discovery references, and compact summaries only.

---

## Two-Tier Sign-Off Routing

| Risk Tier | Typical Examples | Sign-Off Mechanism | Lock Condition |
|---|---|---|---|
| **Low Risk** | Dead code, unreachable paragraphs, legacy logging, display formatting | Logged with LoC range + rationale for **periodic batch sign-off** | Batch ticket approved by SME |
| **High Risk** | Financial calculations, regulatory checks, state-mutating writes, batch sort/restart mechanics | **Dedicated Jira sign-off task** (one per rule or cohesive decision) | Approved by **both** SME **and** Risk/Technology before exclusion locks |

```mermaid
flowchart LR
    A["Candidate RE-Dropped Rule"] --> B{"Risk Tier?"}
    B -- "Low Risk" --> C["Log LoC + Rationale\nPeriodic Batch Sign-Off"]
    B -- "High Risk" --> D["Dedicated Jira Sign-Off Task"]
    D --> E["SME Approval"]
    D --> F["Risk / Tech Approval"]
    E --> G{"Both Approved?"}
    F --> G
    G -- Yes --> H["Lock excluded_approved\nin PostgreSQL Overlay"]
    G -- No --> I["Keep pending_high_risk_signoff\nor Reinstate Rule"]
```

---

## Ticket Summary Format

- **High Risk:** `[DROP-SIGNOFF][HIGH] <CANONICAL_ASSET_ID> | <RULE_ID>`
- **Low Risk Batch:** `[DROP-BATCH][LOW] <PORTFOLIO_ID> / <WAVE_ID> | <YYYY-MM-DD>`

---

## 1. Context Metadata

| Field | Value |
|---|---|
| **Portfolio / Wave** | `<portfolio_id>` / `<wave_id>` |
| **Canonical Asset ID** | `<TYPE:DOMAIN:MEMBER:BASELINE_TAG>` |
| **Logical Artifact ID** | `<ART-XXX-000>` |
| **Provenance Tag** | `RE-Dropped` |
| **Artifact Layer** | `component_re` / `stitched_entry_point` / `journey` |
| **Risk Tier** | `Low Risk` / `High Risk` |
| **Pinned SCM Baseline Tag** | `<BL-YYYYQN>` |
| **Related Triage / Parent Ticket** | `<JIRA-KEY or n/a>` *(immutable link: `relates to`)* |

---

## 2. Candidate Dropped Rule(s)

| Rule ID | Sub-Type | LoC Range | Discovery / Source Pointer | Compact Summary (No Raw Code) | Exclusion Rationale | Confidence |
|---|---|---|---|---|---|---|
| `<RULE-001>` | `<e.g. dead_code / financial_rule>` | `<start-end>` | `<opaque_pointer>` | `<1-2 sentence summary>` | `<why excluded>` | `High / Med / Low` |
| `<RULE-002>` | `<sub_type>` | `<start-end>` | `<opaque_pointer>` | `<1-2 sentence summary>` | `<why excluded>` | `High / Med / Low` |

---

## 3. Impact & Reversibility Check *(Required for High Risk)*

- **Financial / Regulatory Exposure:** `<None / Low / Describe control or replacement>`
- **State Mutation / Data Integrity Impact:** `<None / Describe target-state handling>`
- **Batch Sort / Restart / Recovery Mechanics:** `<None / Describe replacement or confirmation>`
- **Downstream Consumer Check (Shared Nodes):** `<count>` active consumers reviewed (`<none impacted / list canonical IDs>`)
- **Replacement Coverage (`FE-Reimagined` / `RE-Extracted`):** `<pointer if moved/redesigned, or n/a>`

---

## 4. Approval Gate

### SME Approval *(Required for Low Risk batch & High Risk)*
- **Decision:** `Approved` / `Rejected — Reinstate` / `Deferred`
- **Primary / Backup SME:** `@<sme_name>`
- **Timestamp (UTC):** `<YYYY-MM-DDTHH:MM:SSZ>`
- **Notes:** `<compact rationale>`

### Risk / Technology Approval *(MANDATORY for High Risk)*
- **Decision:** `Approved` / `Rejected — Reinstate` / `Deferred`
- **Risk / Technology Approver:** `@<risk_tech_approver>`
- **Timestamp (UTC):** `<YYYY-MM-DDTHH:MM:SSZ>`
- **Notes:** `<compact rationale>`

---

## 5. Post-Approval Overlay Update Checklist

- [ ] Update `traceability.tracked_rules`: set `drop_status = 'excluded_approved'` (only after **both** timestamps populated for `High Risk`).
- [ ] Record `jira_signoff_key`, `sme_approved_by/at`, and `risk_tech_approved_by/at` in PostgreSQL.
- [ ] Append compact decision reference to Part 2 (`decision_and_deliberation_log`) of the active Context Ledger.
- [ ] Leave this approved Jira ticket **closed**; any future reversal opens a new linked amendment ticket (`amends` / `relates to`).
