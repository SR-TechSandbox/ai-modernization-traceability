# Traceability Framework for AI-Assisted Mainframe Modernization

**Executive & Enterprise Architecture Brief** | Locked Design Baseline v1.0 | `SR-TechSandbox/ai-modernization-traceability`

---

## Page 1 — Problem, Aviation-Inspired Principles & Target Architecture

### Why AI-Assisted Modernization Needs a Thin Traceability Layer

AI accelerates mainframe Reverse Engineering (RE) and Forward Engineering (FE), yet speed without structured traceability creates four recurring failure modes across the full life of a modernization programme or portfolio: **prompt drift** across sessions and models, **untracked rule drops** in regulated logic, **divergent working docs** between Git and Confluence, and **blind decommissioning** of shared legacy nodes.

This framework solves those gaps with **Option E** — leaving deep technical call graphs inside the existing mainframe Discovery / RE tool while placing a **thin PostgreSQL governance overlay** alongside Git, Confluence, and Jira. It stays intentionally lightweight, tool-agnostic, and **Jira-only** for governance workflows.

### Aviation-Inspired RE Principles

| Principle | Operational Rule |
|---|---|
| **Baseline Bottom-Up** | Lock component-level RE baselines before stitching entry-points, journeys, or FE specs. |
| **Pinned Identity & LoC** | Pin every record to a mainframe SCM baseline tag plus line-of-code (LoC) pointers. |
| **Explicit Confidence** | Tag extracted rules and assets (`High`, `Medium`, `Low`) to expose verification risk early. |
| **SUNECO-Style Discipline** | Maintain bidirectional traceability from legacy code line through decision to target spec. |
| **First-Class Shared Nodes** | Track shared and redundant components explicitly with consumer links and primary/backup SME ("wetware") ownership. |

### Option E + PostgreSQL System Architecture

Every governance record uses a **tool-agnostic canonical asset ID** — `TYPE:DOMAIN:MEMBER:BASELINE_TAG` (for example, `PROG:PAY:PYMT0100:BL-2026Q4`) — rather than vendor-specific internal IDs.

```mermaid
flowchart LR
    MF["Mainframe SCM\n(Pinned Baseline Tags)"] --> DISC["Existing Discovery / RE Tool\n(Owns Deep Call Graph)"]
    DISC -->|"Opaque Pointer +\nCanonical ID"| PG[("PostgreSQL Overlay\n(Governance Metadata Only)")]
    PG ---|"Links & States"| GIT["Git\n(Code-Derived Baselines &\nLedger Snapshots)"]
    PG ---|"Logical Artifact ID\nPage Chains"| CONF["Confluence\n(Stakeholder Working Artifacts)"]
    PG ---|"Single Triage Ticket &\nHigh-Risk Sign-Offs"| JIRA["Jira Only\n(Review, Triage, Sign-Off)"]
    AI["AI RE / FE Agents\n(Model-Agnostic)"] -->|"Checkpoint-Confirmed\n4-Part Context Ledger"| PG
```

**Scope Boundaries:** Deep program/copybook/JCL/dataset call graphs remain in the Discovery tool. No enterprise metadata duplication, custom graph stores, or external ITSM workflows are introduced.

\newpage

## Page 2 — Provenance, Git–Confluence Sync & Single Jira Triage

### Extensible Provenance Taxonomy & Strict Layer Segregation

Provenance types live in a configurable PostgreSQL taxonomy table (`provenance_taxonomy`) with optional sub-types and `JSONB` attributes, allowing new categories without schema redesign.

| Provenance Tag | Purpose | Allowed Layers | Key Rule |
|---|---|---|---|
| `RE-Extracted` | Behavior derived directly from pinned RE code | Component RE, Stitched, Journey | Pin LoC range + confidence tag |
| `RE-Dropped` | Legacy behavior proposed/approved for exclusion | Component RE, Stitched, Journey | Subject to two-tier sign-off below |
| `Non-RE-Context` | Known issues, off-mainframe processes, workarounds | Stitched, Journey, FE **only** | Never blended into component RE |
| `FE-Reimagined` | Target-state redesign or business-driven delta | Stitched, Journey, FE **only** | Never blended into component RE |

**Two-Tier Dropped-Rule Sign-Off:**
- **Low Risk** *(dead code, legacy logging/formatting)*: Log LoC pointer and rationale for periodic batch sign-off.
- **High Risk** *(financial, regulatory, state-mutating, batch sort/restart mechanics)*: Requires a dedicated Jira sign-off task approved by **both** SME **and** Risk/Technology before exclusion locks in PostgreSQL.

### Paired Git–Confluence Sync & Logical Artifact ID Page Chains

Git owns repeatable, code-derived baselines (component BREs, stitched baselines, FE specs). Confluence owns stakeholder-enriched working artifacts (diagrams, labels, design/test context). PostgreSQL binds both to a stable **Logical Artifact ID** (e.g., `ART-PAY-001`) pointing to an immutable chain of physical Confluence pages: **`v1.0` (`Superseded`, frozen) → `v1.1` (`Active`, `supersedes: v1.0`)**.

- **Sync States:** `In-Sync` | `Git-Ahead` | `Confluence-Ahead` | `Superseded`.
- **Noise Control & Pre-Flight Gate:** Flag `Confluence-Ahead` only on Confluence Content Status transitions (e.g., *Reviewed / Ready*) or via an on-demand **FE pre-flight check** right before FE pulls a Git spec — never on every draft save.
- **Cause Classification on Amendment (`v1.0` → `v1.1`):**
  - *RE-Impacting Defect:* Amend affected Git/RE artifacts, increment RE baseline to `vN+1`, and reconcile Confluence `v1.1`.
  - *Business-Driven Change:* Leave legacy RE baselines untouched; tag the delta `FE-Reimagined` or `Non-RE-Context` and route a linked Jira amendment task to the active FE Epic.

### Single Jira Impact-Triage Flow

```mermaid
flowchart LR
    EV["Defect or BAU\nDrift Event"] --> T1["ONE Jira\nImpact-Triage Ticket"]
    T1 --> FB{"Target Epic\nKnown?"}
    FB -- No --> Q["Application Owner\nTriage Queue\n(Carries Canonical ID)"]
    FB -- Yes --> SEL["Owner Selects\nAffected Artifacts"]
    Q --> SEL
    SEL --> L1["New Linked Amendment\nTasks (relates to / amends)"]
    SEL --> L2["Closed History\nRemains Immutable"]
```

Opening **one** triage ticket prevents Jira ticket storms. Previously approved or closed tickets are never reopened — amendments create new linked tickets (`relates to` / `amends`). Reviewer feedback buffers in context until an explicit human confirmation gate authorizes regenerating to `vN+1` (full regeneration runs only on an explicit *"start fresh"* instruction).

\newpage

## Page 3 — Agent Context Ledger, Co-Existence & BAU Drift

### Four-Part Model-Agnostic Agent Context Ledger

To eliminate session amnesia and vendor lock-in across AI assistants, each Logical Artifact maintains a structured, versioned `JSONB` ledger in PostgreSQL (validated against Draft 2020-12 JSON Schema):

| Part | Role | Key Content (Pointers & Summaries Only) |
|---|---|---|
| **1. Objective & Scope Anchor** | Stops prompt drift | Canonical asset ID, SCM baseline tag, lifecycle state, in/out boundaries |
| **2. Decision & Deliberation Log** | Captures rationale | SME clarifications, confidence shifts, drop decisions, Jira links |
| **3. Pending Feedback Buffer** | Buffers rework safely | Reviewer comments held until human confirmation gate approves `vN+1` |
| **4. Rolling Handoff Brief** | Enables warm starts | Current sync state, open risks, next actions, key pointers, active owners |

An optional **`ai_model_provenance`** block records model name/version where permitted by enterprise policy. **Write control** is strictly checkpoint-based (*end of session*, *formal handoff*, or *before locking `vN+1`*) — never gating every individual prompt.

**Storage & Hygiene Guardrails:** Store pointers and compact summaries only — zero raw mainframe source code, generated document blobs, or full chat logs. Export read-only JSON/Markdown snapshots to Git at approved baselines, compact resolved drafts afterwards, and partition operational PostgreSQL tables by `portfolio_id` (and wave metadata).

### Multi-Wave Co-Existence Lifecycle & Decommission Guard

```mermaid
flowchart LR
    L["Legacy-Only\n(Mainframe Active)"] -->|"Wave Cutover\nBegins"| D["Dual-Active\n(Paired Legacy <-> Modernised\nVersion Links)"]
    D -->|"0 Active Legacy\nConsumers Verified"| M["Modernised-Only\n(Eligible to Retire Legacy)"]
    M -.->|"Blocked by Trigger if\nAny Legacy Consumer Remains"| D
```

PostgreSQL links paired legacy and modernised versions and tracks explicit consumer edges for every shared component. A **database guard trigger** blocks decommissioning or retiring a legacy shared node while any active `Legacy-Only` or `Dual-Active` consumer remains.

### On-Demand BAU Drift Scans & Dual-Owner Tagging

Rather than forcing a rigid cron schedule, BAU drift scans run **on-demand and at wave checkpoints** against pinned mainframe SCM tags. Each scan logs drifted component counts and LoC change volume in `drift_scans`.

- **Single Triage Ticket:** Drift opens **one** Jira impact-triage ticket carrying the canonical asset ID and change summary.
- **Dual-Active Automatic Notification:** When drift hits a `Dual-Active` shared component, PostgreSQL requires tagging **both** the legacy artifact owner and the modernised service owner on that single Jira ticket so parallel teams never diverge silently.

\newpage

## Page 4 — Adoption Path, Delivery Effort & CTO/EA Defence

### Two-Tier Adoption Path

```mermaid
flowchart LR
    P["Tier 1: Lightweight Pilot Tier\n• 1 Complex Capability\n• Canonical IDs + PG Overlay\n• 4-Part Context Ledger\n• Single Jira Triage Loop"] -->|"Teams Feel\nthe Pull"| F["Tier 2: Full Overlay\n• Git–Confluence Sync & Page Chains\n• On-Demand FE Pre-Flight Gate\n• SCM BAU Drift Scanners\n• Dual-Active Owner Tagging"]
```

Start small to prove value without workflow friction. Adopt Confluence sync, pre-flight gates, and drift scanning once delivery squads experience tangible benefit from clean baselines and lower rework.

### Delivery Effort, Core Team & Lead Time

| Phase | Duration | Focus & Key Deliverables |
|---|---|---|
| **Enterprise Lead Time** | **3–6 weeks** | Security/privacy review, PostgreSQL provisioning, Atlassian/Git API tokens *(parallel where possible)* |
| **Phase 1 — Pilot / MVP** | **4–6 weeks** | Canonical IDs, PostgreSQL overlay DDL, Context Ledger schema, single Jira triage loop on 1 capability |
| **Phase 2 — Scale** | **4–6 weeks** | Confluence versioned page-chain sync, FE pre-flight gate, SCM BAU drift scanner, dual-owner alerts |
| **Total Build Delivery** | **8–12 weeks** | Core team of **3–4 people**: Backend/Integration, AI/Agentic, part-time Mainframe/Discovery SME, part-time Atlassian/DevSecOps |
| **Steady-State Run** | **~0.25–0.5 FTE** | Partition hygiene, taxonomy upkeep, drift check facilitation across the life of the portfolio |

### CTO & Enterprise Architecture Pushback Matrix

| # | Common Pushback | Built-In Framework Control |
|---|---|---|
| **1** | **"Is this a shadow CMDB requiring heavy manual entry?"** | No. Existing Discovery/RE tool owns the call graph. PostgreSQL holds only thin governance metadata seeded from SCM tags, Git commits, and Jira/Confluence events. |
| **2** | **"Are we locked into our Discovery/RE vendor?"** | No. Every record keys on a tool-agnostic canonical ID (`TYPE:DOMAIN:MEMBER:BASELINE_TAG`). Vendor internal IDs sit only in an opaque, replaceable pointer field. |
| **3** | **"Why should Audit & Risk trust AI-generated outputs?"** | Bottom-up baselining, LoC + SCM pinning, confidence tags, strict layer segregation, dual SME + Risk/Tech Jira sign-off on `High Risk` drops, and immutable closed-ticket audit history. |
| **4** | **"Will Git–Confluence sync break under sprint pressure?"** | No draft-save noise. Sync fires only on Confluence Content Status transitions (*Reviewed / Ready*) or an on-demand FE pre-flight check, backed by frozen `v1.0` → `v1.1` page chains. |
| **5** | **"Won't PostgreSQL bloat and drive up run cost?"** | Zero raw mainframe code, generated docs, or full chat logs stored — compact JSONB pointers only, Git-snapshot compaction after approval, and `portfolio_id` list partitioning. |
