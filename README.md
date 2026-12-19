# Traceability Framework for AI-Assisted Mainframe Modernization

**Status:** Locked Design Baseline (v1.0) | **Repository:** `SR-TechSandbox/ai-modernization-traceability` | **Scope:** Full life of a modernization programme or portfolio

A lightweight, **tool-agnostic** governance overlay (**Option E**) that brings aviation-inspired Reverse Engineering (RE) traceability discipline to AI-assisted mainframe modernization — without replacing your existing Discovery/RE tool, duplicating call graphs, or introducing heavy platform bloat.

---

## Key Architectural Decisions

- **Option E (Thin Overlay):** Existing mainframe Discovery / RE tool owns deep technical call graphs (programs, copybooks, JCL, datasets). A thin **PostgreSQL 16+** overlay owns governance metadata only.
- **Tool-Agnostic Identity:** Every record keys on a canonical asset ID — `TYPE:DOMAIN:MEMBER:BASELINE_TAG` (e.g., `PROG:PAY:PYMT0100:BL-2026Q4`) — rather than vendor internal IDs.
- **Jira-Only Workflow Boundary:** Review tasks, single impact-triage tickets, two-tier dropped-rule sign-offs, and defects run exclusively in Jira with immutable closed-ticket history.
- **Compact Pointer Storage:** Active 4-part Agent Context Ledgers store versioned `JSONB` pointers and compact summaries only — zero raw mainframe source code, generated documents, or full chat logs.
- **Paired Git–Confluence Sync:** Stable **Logical Artifact IDs** (e.g., `ART-PAY-001`) link repeatable Git baselines to frozen, versioned Confluence page chains (`v1.0` `Superseded` → `v1.1` `Active`).

---

## High-Level System Architecture

```mermaid
flowchart LR
    MF["Mainframe SCM\n(Pinned Baseline Tags)"] --> DISC["Existing Discovery / RE Tool\n(Deep Call Graph)"]
    DISC -->|"Opaque Pointer +\nCanonical Asset ID"| PG[("PostgreSQL 16+ Overlay\n(Governance Metadata Only,\nPartitioned by portfolio_id)")]
    AI["AI RE / FE Agents\n(Model-Agnostic)"] -->|"Checkpoint-Confirmed\n4-Part Context Ledger"| PG
    PG <-->|"Baselines &\nLedger Snapshots"| GIT["Git\n(Code-Derived Specs &\nRead-Only Exports)"]
    PG <-->|"Logical Artifact ID\nPage Chains & Status Gates"| CONF["Confluence\n(Working Diagrams &\nDesign/Test Context)"]
    PG <-->|"Single Impact-Triage &\nHigh-Risk Drop Sign-Offs"| JIRA["Jira Only\n(Immutable Audit History)"]
```

---

## Repository Navigation

| Path | Status | Description |
|---|---|---|
| [FRAMEWORK_SPEC.md](FRAMEWORK_SPEC.md) | Locked Baseline | Canonical v1.0 specification (single source of truth) |
| [blueprint/executive-brief.md](blueprint/executive-brief.md) | Pass 1 | Crisp 4-page executive & EA brief (ready for Word/PDF export) |
| [blueprint/export-guide.md](blueprint/export-guide.md) | Pass 1 | Pandoc + Mermaid steps to export `.docx` and PDF |
| [schemas/postgres-overlay.sql](schemas/postgres-overlay.sql) | Pass 1 | Runnable PostgreSQL 16+ DDL (9 tables, views, triggers, `portfolio_id` partitioning) |
| [schemas/context-ledger.schema.json](schemas/context-ledger.schema.json) | Pass 1 | Strict Draft 2020-12 JSON Schema for the 4-part Agent Context Ledger |
| [templates/jira-triage-ticket.md](templates/jira-triage-ticket.md) | Pass 1 | Single Jira impact-triage ticket template (dual-owner & fallback routing) |
| [templates/dropped-rule-signoff.md](templates/dropped-rule-signoff.md) | Pass 1 | Two-tier dropped-rule sign-off template (`Low Risk` batch vs `High Risk` dual approval) |
| [templates/handoff-brief.md](templates/handoff-brief.md) | Pass 1 | Rolling Handoff Brief template mapped to Context Ledger Part 4 |
| `docs/01`–`docs/09` | Planned (Pass 2) | Deep-dive living engineering reference documentation |

---

## Pilot-to-Full Adoption Summary

| Tier / Phase | Scope | Typical Duration & Staffing |
|---|---|---|
| **Enterprise Lead Time** | Security/privacy review, PostgreSQL provisioning, Git & Atlassian access | **3–6 weeks** *(parallel where possible)* |
| **Lightweight Pilot Tier** *(Phase 1 — MVP)* | 1 complex capability: canonical IDs, PostgreSQL overlay, 4-part Context Ledger, single Jira triage loop | **4–6 weeks** |
| **Full Overlay** *(Phase 2 — Scale)* | Git–Confluence page-chain sync, on-demand FE pre-flight gate, SCM BAU drift scans, dual-owner alerts | **4–6 weeks** |
| **Total Build / Run** | Core team of **3–4 people** (Backend/Integration, AI/Agentic, part-time Mainframe/Discovery SME, part-time Atlassian/DevSecOps) | **8–12 weeks** build, **~0.25–0.5 FTE** run |

Start with [blueprint/executive-brief.md](blueprint/executive-brief.md) for the stakeholder overview, or inspect [schemas/postgres-overlay.sql](schemas/postgres-overlay.sql) and [schemas/context-ledger.schema.json](schemas/context-ledger.schema.json) for the machine-readable foundation.
