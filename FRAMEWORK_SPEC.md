# Canonical Specification: Traceability Framework for AI-Assisted Mainframe Modernization

**Repository:** `SR-TechSandbox/ai-modernization-traceability`
**Status:** Locked Design Baseline (v1.0)
**Scope:** Active for the full life of a modernization programme or portfolio (e.g., Retail Banking, Business Banking). Do NOT state a fixed 1–3 year programme duration anywhere.

## 1. Non-Negotiable Architecture Decisions
- **Pattern (Option E):** Existing mainframe Discovery / Reverse Engineering (RE) tool owns the deep technical call graph (programs, copybooks, JCL, datasets). A thin **PostgreSQL** overlay owns governance metadata only. Do NOT design a custom CMDB, enterprise CMDB extension, or native graph database.
- **Tool-Agnostic Identity:** Key every overlay record on a canonical asset ID (`type + application/domain + member_name + baseline_tag`) rather than vendor tool internal IDs.
- **First-Class Shared Nodes:** Shared and redundant components are tracked as first-class nodes with explicit consumer links, plus primary and backup SME ("wetware") ownership.
- **Aviation-Inspired RE Principles:** Baseline lower layers before stitching higher layers, preserve line-of-code (LoC) + mainframe SCM baseline pinning, apply confidence tags, and follow SUNECO-style traceability discipline.

## 2. Provenance & Dropped-Rule Governance
- **Extensible Taxonomy:** Store provenance types in a configurable PostgreSQL taxonomy table (with optional sub-type / `JSONB` attributes) so new categories require no schema redesign.
- **Initial Provenance Tags:** `RE-Extracted`, `RE-Dropped`, `Non-RE-Context`, `FE-Reimagined`.
- **Strict Layer Segregation:** `Non-RE-Context` (known issues, hidden off-mainframe processes) and `FE-Reimagined` items attach only at stitched entry-point, journey, or Forward Engineering (FE) layers—never blended into component-level RE baselines.
- **Two-Tier Dropped-Rule Sign-Off:**
  - *Low Risk* (dead code, legacy logging/formatting): logged with LoC + rationale for periodic batch sign-off.
  - *High Risk* (financial, regulatory, state-mutating, batch sort/restart mechanics): requires an explicit Jira sign-off task approved by both SME and Risk/Technology before exclusion locks.

## 3. Workflow, Baselines & Re-Work (Jira-Only)
- **Tool Boundary:** **Jira-only** for review tasks, impact triage, sign-offs, and defects. **ServiceNow is explicitly out of scope** (never include ServiceNow integrations).
- **Iterative Baseline Loop:** Buffer reviewer feedback in context; require an explicit human confirmation gate before regenerating to `vN+1`. Full regeneration occurs only on an explicit "start fresh" instruction.
- **Single Impact-Triage Ticket:** Every defect or code-drift event opens **one** Jira impact-triage ticket first so the owner selects which linked artifacts genuinely need amendment tasks (preventing Jira noise).
- **Immutable Audit History:** Previously approved/closed Jira tickets stay closed. Amendments create new linked tickets (`relates to` / `amends`).
- **Unknown-Epic Fallback:** Unresolved target Epics route to a default triage queue assigned to the Application Owner carrying the canonical asset ID.

## 4. Paired Git–Confluence Sync & Versioned Page Chains
- **Loosely Coupled Pair:** Git owns repeatable, code-derived baselines (component BREs, stitched baselines, FE specs). Confluence owns stakeholder-enriched working artifacts (draw.io diagrams, labels, design/test context).
- **Logical Artifact ID & Page Chains:** PostgreSQL links capabilities, Git baselines, and Jira tickets to a stable **Logical Artifact ID** (e.g., `ART-PAY-001`) pointing to a chain of physical Confluence pages (`v1.0` `Superseded` -> `v1.1` `Active`, `supersedes: v1.0`), preserving frozen approved pages when teams clone pages for revisions.
- **Sync States:** `In-Sync`, `Git-Ahead`, `Confluence-Ahead`, `Superseded`.
- **Noise Control & Pre-Flight Gate:** Trigger `Confluence-Ahead` on Confluence Content Status transitions (e.g., *Reviewed / Ready*) or via an on-demand **FE pre-flight check** right before FE pulls a Git spec—never on every draft save.
- **Cause Classification on Amendment (`v1.0` -> `v1.1`):**
  - *RE-Impacting Defect:* Open amendment tasks on affected Git/RE artifacts, increment RE baseline to `vN+1`, and reconcile with Confluence `v1.1`.
  - *Business-Driven Change:* Leave legacy RE baselines untouched; tag the delta `FE-Reimagined` or `Non-RE-Context` and route a linked Jira amendment task to the active FE Epic (or Application Owner triage queue).

## 5. Agent Context Ledger & Database Hygiene
- **Four-Part Model-Agnostic Ledger:**
  1. Objective & Scope Anchor (locks canonical ID, mainframe baseline, boundaries against prompt drift)
  2. Decision & Deliberation Log (SME clarifications, confidence shifts, Jira links)
  3. Pending Feedback Buffer (held until human confirmation gate)
  4. Rolling Handoff Brief (warm-start summary for personnel/model handoffs)
  - *Optional field:* `ai_model_provenance` (model name/version where allowed by enterprise policy).
- **Write Control:** Checkpoint-based human confirmation (end of session, formal handoff, or before locking `vN+1`)—never gate every individual prompt.
- **Storage & Hygiene:** Active ledger stored as versioned `JSONB` in PostgreSQL; read-only JSON/Markdown snapshot exported to Git at approved baselines. Store pointers and compact summaries only (no raw mainframe source code, generated documents, or full chat logs). Compact resolved drafts after Git export and partition tables by portfolio/wave.

## 6. Multi-Wave Co-Existence & BAU Code Drift
- **Node Lifecycle States:** `Legacy-Only`, `Dual-Active`, `Modernised-Only` with paired legacy-to-modernised version links. A legacy shared node cannot be decommissioned while PostgreSQL shows any remaining legacy consumer.
- **BAU Drift Scans:** **On-demand + wave-checkpoint** scans (no forced fixed schedule) against pinned mainframe SCM tags, reporting drifted component counts and change volume.
- **Dual-Active Notification:** BAU drift on a `Dual-Active` shared component automatically tags **both** the legacy artifact owner and the modernised service owner on the single Jira triage ticket.

## 7. Adoption, Effort, Documentation & CTO/EA Defence
- **Two Adoption Tiers:**
  - *Lightweight Pilot Tier:* Start on one complex capability with canonical IDs, PostgreSQL overlay, Context Ledger, and the single Jira triage loop.
  - *Full Overlay:* Add Confluence sync, FE pre-flight checks, and SCM drift scanners once teams feel the pull.
- **Estimated Delivery:** 8–12 weeks across Phase 1 (Pilot/MVP: 4–6 wks) and Phase 2 (Scale: 4–6 wks) with a 3–4 person core team (Backend/Integration, AI/Agentic, part-time Mainframe/Discovery SME, part-time Atlassian/DevSecOps), ~0.25–0.5 FTE run, plus 3–6 weeks enterprise governance/provisioning lead time.
- **Hybrid Documentation Format:**
  - `blueprint/executive-brief.md`: Crisp **3–4 page** shareable executive & EA brief (ready for Word/PDF export).
  - `README.md`, `docs/01`–`09`, `schemas/`, `templates/`: Deep-dive living engineering reference in Git.
- **Visual-First Standard:** Use Mermaid diagrams, decision trees, charts, and compact tables across every document so readers can scan concepts visually.
- **Five CTO/EA Pushbacks to Address:** Shadow CMDB/manual entry, discovery vendor lock-in, Audit & Risk trust in AI outputs, Git–Confluence sync discipline under sprint pressure, and PostgreSQL cost/bloat.