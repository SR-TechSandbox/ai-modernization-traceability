# Workspace Rules — ai-modernization-traceability

@[Canonical Framework Spec](FRAMEWORK_SPEC.md)

## Invariants & Negative Constraints
- Treat `FRAMEWORK_SPEC.md` as the single source of truth. Never invent conflicting tag names, states, or workflows.
- NEVER include ServiceNow integrations, CMDB schema extensions, or native graph databases (e.g., Neo4j) in docs or schemas.
- NEVER state a fixed programme duration (such as "1–3 years"); refer to the life of a modernisation programme or portfolio.
- NEVER store raw mainframe source code, full chat transcripts, or generated document blobs in PostgreSQL DDL or JSON schemas—pointers and compact summaries only.
- Keep `blueprint/executive-brief.md` strictly sized for a **3–4 page** Word/PDF export (~1,400–1,800 words plus compact tables/diagrams). Push exhaustive detail into `docs/01`–`09`.
- Use GitHub-compatible Mermaid diagrams, decision trees, and comparison tables across all documentation.
- Validate all JSON schemas, SQL DDL syntax, internal Markdown links, and Mermaid syntax before reporting any task complete.