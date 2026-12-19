-- ============================================================================
-- Traceability Framework for AI-Assisted Mainframe Modernization
-- Schema:   PostgreSQL 16+ Governance Overlay (Option E)
-- Baseline: Locked Design Baseline v1.0 (FRAMEWORK_SPEC.md)
--
-- Scope & Invariants:
--   * Thin governance metadata overlay only. Deep technical call graphs stay
--     in the existing mainframe Discovery / Reverse Engineering (RE) tool.
--   * Tool-agnostic canonical identity:
--       TYPE:DOMAIN:MEMBER:BASELINE_TAG (e.g. PROG:PAY:PYMT0100:BL-2026Q4)
--   * Jira-only workflow references (no external ITSM or graph store keys).
--   * Pointers and compact summaries only — NEVER store raw mainframe source
--     code, generated document blobs, or full chat transcripts.
--   * Partition-ready by LIST (portfolio_id) for all 8 operational tables.
--     provenance_taxonomy is a global configurable reference table so new
--     categories require no schema redesign.
--   * Active for the full life of a modernization programme or portfolio.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS traceability;
SET search_path TO traceability, public;

-- ----------------------------------------------------------------------------
-- Shared trigger function: maintain updated_at timestamps
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION traceability.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := clock_timestamp();
    RETURN NEW;
END;
$$;

-- ----------------------------------------------------------------------------
-- 1. provenance_taxonomy (global configurable reference table)
--    Extensible taxonomy with optional sub-type schema & JSONB attributes.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.provenance_taxonomy (
    provenance_code         TEXT        PRIMARY KEY,
    display_name            TEXT        NOT NULL,
    description             TEXT        NOT NULL,
    allowed_layers          TEXT[]      NOT NULL,
    requires_drop_signoff   BOOLEAN     NOT NULL DEFAULT FALSE,
    sub_type_examples       TEXT[]      NOT NULL DEFAULT '{}'::TEXT[],
    attributes              JSONB       NOT NULL DEFAULT '{}'::JSONB,
    is_active               BOOLEAN     NOT NULL DEFAULT TRUE,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    CONSTRAINT chk_prov_allowed_layers CHECK (
        cardinality(allowed_layers) > 0
        AND allowed_layers <@ ARRAY[
            'component_re',
            'stitched_entry_point',
            'journey',
            'forward_engineering'
        ]::TEXT[]
    ),
    CONSTRAINT chk_prov_attributes_object CHECK (
        jsonb_typeof(attributes) = 'object'
    )
);

COMMENT ON TABLE traceability.provenance_taxonomy IS
    'Configurable provenance tag registry. Add new categories via INSERT without schema redesign.';

DROP TRIGGER IF EXISTS trg_provenance_taxonomy_updated_at ON traceability.provenance_taxonomy;
CREATE TRIGGER trg_provenance_taxonomy_updated_at
    BEFORE UPDATE ON traceability.provenance_taxonomy
    FOR EACH ROW EXECUTE FUNCTION traceability.set_updated_at();

INSERT INTO traceability.provenance_taxonomy (
    provenance_code, display_name, description, allowed_layers, requires_drop_signoff, sub_type_examples, attributes
) VALUES
    (
        'RE-Extracted',
        'RE-Extracted',
        'Business rule or behavior extracted directly from pinned mainframe RE baselines with LoC pointers.',
        ARRAY['component_re', 'stitched_entry_point', 'journey'],
        FALSE,
        ARRAY['calculation', 'validation', 'state_transition', 'batch_control'],
        '{"layer_segregated": false}'::JSONB
    ),
    (
        'RE-Dropped',
        'RE-Dropped',
        'Legacy behavior proposed for or approved for exclusion, governed by two-tier risk sign-off.',
        ARRAY['component_re', 'stitched_entry_point', 'journey'],
        TRUE,
        ARRAY['dead_code', 'legacy_logging', 'formatting', 'financial_rule', 'regulatory_rule', 'batch_restart'],
        '{"two_tier_signoff": true}'::JSONB
    ),
    (
        'Non-RE-Context',
        'Non-RE-Context',
        'Known issues, operational workarounds, or hidden off-mainframe processes. Never blended into component RE baselines.',
        ARRAY['stitched_entry_point', 'journey', 'forward_engineering'],
        FALSE,
        ARRAY['known_issue', 'off_mainframe_process', 'manual_workaround', 'external_sla'],
        '{"layer_segregated": true}'::JSONB
    ),
    (
        'FE-Reimagined',
        'FE-Reimagined',
        'Forward Engineering target-state redesign or business-driven delta. Never blended into component RE baselines.',
        ARRAY['stitched_entry_point', 'journey', 'forward_engineering'],
        FALSE,
        ARRAY['target_ux_delta', 'api_consolidation', 'new_business_rule', 'non_functional_redesign'],
        '{"layer_segregated": true}'::JSONB
    )
ON CONFLICT (provenance_code) DO NOTHING;

-- ----------------------------------------------------------------------------
-- 2. canonical_assets (partitioned by portfolio_id)
--    Tool-agnostic canonical ID = TYPE:DOMAIN:MEMBER:BASELINE_TAG.
--    Tracks first-class shared/redundant nodes & multi-wave lifecycle states.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.canonical_assets (
    portfolio_id            TEXT        NOT NULL,
    canonical_asset_id      TEXT        NOT NULL,
    wave_id                 TEXT,
    asset_type              TEXT        NOT NULL,
    application_domain      TEXT        NOT NULL,
    member_name             TEXT        NOT NULL,
    scm_baseline_tag        TEXT        NOT NULL,
    asset_summary           TEXT,
    is_shared               BOOLEAN     NOT NULL DEFAULT FALSE,
    is_redundant            BOOLEAN     NOT NULL DEFAULT FALSE,
    lifecycle_state         TEXT        NOT NULL DEFAULT 'Legacy-Only',
    loc_count               INTEGER,
    confidence_level        TEXT        NOT NULL DEFAULT 'Medium',
    discovery_tool_ref      TEXT,
    paired_asset_id         TEXT,
    target_epic_key         TEXT,
    application_owner       TEXT        NOT NULL,
    decommissioned_at       TIMESTAMPTZ,
    metadata                JSONB       NOT NULL DEFAULT '{}'::JSONB,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (portfolio_id, canonical_asset_id),
    CONSTRAINT chk_canonical_id_format CHECK (
        canonical_asset_id = asset_type || ':' || application_domain || ':' || member_name || ':' || scm_baseline_tag
        AND asset_type ~ '^[A-Z0-9_-]+$'
        AND application_domain ~ '^[A-Z0-9_-]+$'
        AND member_name ~ '^[A-Z0-9_.-]+$'
        AND scm_baseline_tag ~ '^[A-Za-z0-9_.-]+$'
    ),
    CONSTRAINT chk_asset_lifecycle_state CHECK (
        lifecycle_state IN ('Legacy-Only', 'Dual-Active', 'Modernised-Only')
    ),
    CONSTRAINT chk_asset_confidence_level CHECK (
        confidence_level IN ('High', 'Medium', 'Low')
    ),
    CONSTRAINT chk_asset_loc_non_negative CHECK (
        loc_count IS NULL OR loc_count >= 0
    ),
    CONSTRAINT chk_asset_summary_compact CHECK (
        asset_summary IS NULL OR length(asset_summary) <= 1000
    ),
    CONSTRAINT chk_asset_metadata_object CHECK (
        jsonb_typeof(metadata) = 'object'
    ),
    CONSTRAINT chk_asset_decommissioned_state CHECK (
        decommissioned_at IS NULL OR lifecycle_state = 'Modernised-Only'
    ),
    CONSTRAINT fk_asset_paired FOREIGN KEY (portfolio_id, paired_asset_id)
        REFERENCES traceability.canonical_assets (portfolio_id, canonical_asset_id)
        DEFERRABLE INITIALLY DEFERRED
) PARTITION BY LIST (portfolio_id);

CREATE TABLE IF NOT EXISTS traceability.canonical_assets_default
    PARTITION OF traceability.canonical_assets DEFAULT;

CREATE INDEX IF NOT EXISTS idx_canonical_assets_wave
    ON traceability.canonical_assets (portfolio_id, wave_id)
    WHERE wave_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_canonical_assets_lifecycle
    ON traceability.canonical_assets (portfolio_id, lifecycle_state);
CREATE INDEX IF NOT EXISTS idx_canonical_assets_shared
    ON traceability.canonical_assets (portfolio_id, is_shared)
    WHERE is_shared = TRUE;

COMMENT ON TABLE traceability.canonical_assets IS
    'Tool-agnostic governance anchor keyed by TYPE:DOMAIN:MEMBER:BASELINE_TAG. Stores pointers and compact metadata only.';
COMMENT ON COLUMN traceability.canonical_assets.discovery_tool_ref IS
    'Opaque external pointer to the existing Discovery/RE tool call graph (never used as primary key).';
COMMENT ON COLUMN traceability.canonical_assets.target_epic_key IS
    'Nullable Jira Epic key. When NULL, unresolved items route to the Application Owner default triage queue.';

DROP TRIGGER IF EXISTS trg_canonical_assets_updated_at ON traceability.canonical_assets;
CREATE TRIGGER trg_canonical_assets_updated_at
    BEFORE UPDATE ON traceability.canonical_assets
    FOR EACH ROW EXECUTE FUNCTION traceability.set_updated_at();

-- ----------------------------------------------------------------------------
-- 3. asset_consumers (partitioned by portfolio_id)
--    Explicit consumer links for shared & redundant nodes.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.asset_consumers (
    portfolio_id            TEXT        NOT NULL,
    consumer_link_id        UUID        NOT NULL DEFAULT gen_random_uuid(),
    provider_canonical_id   TEXT        NOT NULL,
    consumer_canonical_id   TEXT        NOT NULL,
    consumer_layer          TEXT        NOT NULL DEFAULT 'component_re',
    relationship_kind       TEXT        NOT NULL DEFAULT 'shared_call',
    is_active               BOOLEAN     NOT NULL DEFAULT TRUE,
    notes                   TEXT,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (portfolio_id, consumer_link_id),
    CONSTRAINT uq_asset_consumer_edge UNIQUE (portfolio_id, provider_canonical_id, consumer_canonical_id, relationship_kind),
    CONSTRAINT chk_consumer_not_self CHECK (provider_canonical_id <> consumer_canonical_id),
    CONSTRAINT chk_consumer_layer CHECK (
        consumer_layer IN ('component_re', 'stitched_entry_point', 'journey', 'forward_engineering')
    ),
    CONSTRAINT chk_consumer_relationship_kind CHECK (
        relationship_kind IN ('shared_call', 'copybook_include', 'jcl_step', 'dataset_share', 'api_wrapper', 'redundant_copy')
    ),
    CONSTRAINT chk_consumer_notes_compact CHECK (notes IS NULL OR length(notes) <= 500),
    CONSTRAINT fk_consumer_provider FOREIGN KEY (portfolio_id, provider_canonical_id)
        REFERENCES traceability.canonical_assets (portfolio_id, canonical_asset_id),
    CONSTRAINT fk_consumer_target FOREIGN KEY (portfolio_id, consumer_canonical_id)
        REFERENCES traceability.canonical_assets (portfolio_id, canonical_asset_id)
) PARTITION BY LIST (portfolio_id);

CREATE TABLE IF NOT EXISTS traceability.asset_consumers_default
    PARTITION OF traceability.asset_consumers DEFAULT;

CREATE INDEX IF NOT EXISTS idx_asset_consumers_provider_active
    ON traceability.asset_consumers (portfolio_id, provider_canonical_id)
    WHERE is_active = TRUE;

COMMENT ON TABLE traceability.asset_consumers IS
    'Explicit governance links from shared/redundant nodes to consuming assets. Blocks premature legacy decommissioning.';

DROP TRIGGER IF EXISTS trg_asset_consumers_updated_at ON traceability.asset_consumers;
CREATE TRIGGER trg_asset_consumers_updated_at
    BEFORE UPDATE ON traceability.asset_consumers
    FOR EACH ROW EXECUTE FUNCTION traceability.set_updated_at();

-- Guard trigger: a legacy shared node cannot be decommissioned or retired to
-- Modernised-Only while PostgreSQL shows any remaining active legacy consumer.
CREATE OR REPLACE FUNCTION traceability.prevent_legacy_decommission()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_remaining_legacy_consumers INTEGER;
BEGIN
    IF (NEW.decommissioned_at IS NOT NULL AND OLD.decommissioned_at IS NULL)
       OR (OLD.lifecycle_state IN ('Legacy-Only', 'Dual-Active') AND NEW.lifecycle_state = 'Modernised-Only') THEN
        SELECT COUNT(*)
          INTO v_remaining_legacy_consumers
          FROM traceability.asset_consumers ac
          JOIN traceability.canonical_assets c
            ON c.portfolio_id = ac.portfolio_id
           AND c.canonical_asset_id = ac.consumer_canonical_id
         WHERE ac.portfolio_id = NEW.portfolio_id
           AND ac.provider_canonical_id = NEW.canonical_asset_id
           AND ac.is_active = TRUE
           AND c.decommissioned_at IS NULL
           AND c.lifecycle_state IN ('Legacy-Only', 'Dual-Active');

        IF v_remaining_legacy_consumers > 0 THEN
            RAISE EXCEPTION
                'Cannot decommission or retire % in portfolio %: % active legacy consumer(s) remain.',
                NEW.canonical_asset_id, NEW.portfolio_id, v_remaining_legacy_consumers
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_legacy_decommission ON traceability.canonical_assets;
CREATE TRIGGER trg_prevent_legacy_decommission
    BEFORE UPDATE OF lifecycle_state, decommissioned_at ON traceability.canonical_assets
    FOR EACH ROW EXECUTE FUNCTION traceability.prevent_legacy_decommission();

-- ----------------------------------------------------------------------------
-- 4. sme_ownership (partitioned by portfolio_id)
--    Primary & backup SME ("wetware") ownership + Application/Modernised owners.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.sme_ownership (
    portfolio_id            TEXT        NOT NULL,
    ownership_id            UUID        NOT NULL DEFAULT gen_random_uuid(),
    canonical_asset_id      TEXT        NOT NULL,
    ownership_role          TEXT        NOT NULL,
    owner_name              TEXT        NOT NULL,
    owner_email             TEXT        NOT NULL,
    owner_jira_account_id   TEXT,
    team_name               TEXT,
    is_active               BOOLEAN     NOT NULL DEFAULT TRUE,
    effective_from          DATE        NOT NULL DEFAULT CURRENT_DATE,
    effective_to            DATE,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (portfolio_id, ownership_id),
    CONSTRAINT chk_ownership_role CHECK (
        ownership_role IN ('primary', 'backup', 'application_owner', 'modernised_service_owner')
    ),
    CONSTRAINT chk_ownership_dates CHECK (
        effective_to IS NULL OR effective_to >= effective_from
    ),
    CONSTRAINT fk_sme_asset FOREIGN KEY (portfolio_id, canonical_asset_id)
        REFERENCES traceability.canonical_assets (portfolio_id, canonical_asset_id)
) PARTITION BY LIST (portfolio_id);

CREATE TABLE IF NOT EXISTS traceability.sme_ownership_default
    PARTITION OF traceability.sme_ownership DEFAULT;

CREATE UNIQUE INDEX IF NOT EXISTS uq_sme_one_active_role
    ON traceability.sme_ownership (portfolio_id, canonical_asset_id, ownership_role)
    WHERE is_active = TRUE;

COMMENT ON TABLE traceability.sme_ownership IS
    'Primary and backup SME ("wetware"), Application Owner, and Modernised Service Owner registry.';

DROP TRIGGER IF EXISTS trg_sme_ownership_updated_at ON traceability.sme_ownership;
CREATE TRIGGER trg_sme_ownership_updated_at
    BEFORE UPDATE ON traceability.sme_ownership
    FOR EACH ROW EXECUTE FUNCTION traceability.set_updated_at();

-- ----------------------------------------------------------------------------
-- 5. tracked_rules (partitioned by portfolio_id)
--    Rule-level provenance & two-tier dropped-rule sign-off.
--    Strict layer segregation: Non-RE-Context & FE-Reimagined never attach to
--    component_re. Compact summaries + LoC pointers only (no raw source code).
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.tracked_rules (
    portfolio_id            TEXT        NOT NULL,
    rule_id                 TEXT        NOT NULL,
    canonical_asset_id      TEXT        NOT NULL,
    provenance_code         TEXT        NOT NULL,
    provenance_sub_type     TEXT,
    artifact_layer          TEXT        NOT NULL,
    rule_summary            TEXT        NOT NULL,
    source_pointer          TEXT,
    loc_start               INTEGER,
    loc_end                 INTEGER,
    confidence_level        TEXT        NOT NULL DEFAULT 'Medium',
    baseline_version        TEXT        NOT NULL DEFAULT 'v1.0',
    risk_tier               TEXT,
    drop_rationale          TEXT,
    drop_status             TEXT        NOT NULL DEFAULT 'not_dropped',
    jira_signoff_key        TEXT,
    sme_approved_by         TEXT,
    sme_approved_at         TIMESTAMPTZ,
    risk_tech_approved_by   TEXT,
    risk_tech_approved_at   TIMESTAMPTZ,
    attributes              JSONB       NOT NULL DEFAULT '{}'::JSONB,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (portfolio_id, rule_id),
    CONSTRAINT fk_rule_asset FOREIGN KEY (portfolio_id, canonical_asset_id)
        REFERENCES traceability.canonical_assets (portfolio_id, canonical_asset_id),
    CONSTRAINT fk_rule_provenance FOREIGN KEY (provenance_code)
        REFERENCES traceability.provenance_taxonomy (provenance_code),
    CONSTRAINT chk_rule_artifact_layer CHECK (
        artifact_layer IN ('component_re', 'stitched_entry_point', 'journey', 'forward_engineering')
    ),
    CONSTRAINT chk_rule_layer_segregation CHECK (
        NOT (provenance_code IN ('Non-RE-Context', 'FE-Reimagined') AND artifact_layer = 'component_re')
    ),
    CONSTRAINT chk_rule_summary_compact CHECK (
        length(trim(rule_summary)) > 0 AND length(rule_summary) <= 1000
    ),
    CONSTRAINT chk_rule_loc_range CHECK (
        (loc_start IS NULL AND loc_end IS NULL)
        OR (loc_start IS NOT NULL AND loc_start >= 1 AND (loc_end IS NULL OR loc_end >= loc_start))
    ),
    CONSTRAINT chk_rule_confidence CHECK (
        confidence_level IN ('High', 'Medium', 'Low')
    ),
    CONSTRAINT chk_rule_risk_tier CHECK (
        risk_tier IS NULL OR risk_tier IN ('Low Risk', 'High Risk')
    ),
    CONSTRAINT chk_rule_drop_status CHECK (
        drop_status IN (
            'not_dropped',
            'pending_batch_signoff',
            'pending_high_risk_signoff',
            'excluded_approved',
            'reinstated'
        )
    ),
    CONSTRAINT chk_rule_drop_governance CHECK (
        (provenance_code <> 'RE-Dropped' AND risk_tier IS NULL AND drop_status = 'not_dropped')
        OR (
            provenance_code = 'RE-Dropped'
            AND risk_tier IS NOT NULL
            AND drop_rationale IS NOT NULL
            AND length(trim(drop_rationale)) > 0
            AND drop_status <> 'not_dropped'
        )
    ),
    CONSTRAINT chk_rule_high_risk_dual_signoff CHECK (
        NOT (risk_tier = 'High Risk' AND drop_status = 'excluded_approved')
        OR (
            jira_signoff_key IS NOT NULL
            AND sme_approved_at IS NOT NULL
            AND risk_tech_approved_at IS NOT NULL
        )
    ),
    CONSTRAINT chk_rule_low_risk_status CHECK (
        NOT (risk_tier = 'Low Risk' AND drop_status = 'pending_high_risk_signoff')
    ),
    CONSTRAINT chk_rule_attributes_object CHECK (
        jsonb_typeof(attributes) = 'object'
    )
) PARTITION BY LIST (portfolio_id);

CREATE TABLE IF NOT EXISTS traceability.tracked_rules_default
    PARTITION OF traceability.tracked_rules DEFAULT;

CREATE INDEX IF NOT EXISTS idx_tracked_rules_asset_prov
    ON traceability.tracked_rules (portfolio_id, canonical_asset_id, provenance_code);
CREATE INDEX IF NOT EXISTS idx_tracked_rules_pending_high_risk
    ON traceability.tracked_rules (portfolio_id, drop_status)
    WHERE risk_tier = 'High Risk' AND drop_status = 'pending_high_risk_signoff';

COMMENT ON TABLE traceability.tracked_rules IS
    'Compact rule governance records with provenance tags, layer segregation, and two-tier dropped-rule sign-off. No raw mainframe code.';

DROP TRIGGER IF EXISTS trg_tracked_rules_updated_at ON traceability.tracked_rules;
CREATE TRIGGER trg_tracked_rules_updated_at
    BEFORE UPDATE ON traceability.tracked_rules
    FOR EACH ROW EXECUTE FUNCTION traceability.set_updated_at();

-- ----------------------------------------------------------------------------
-- 6. logical_artifacts (partitioned by portfolio_id)
--    Stable Logical Artifact ID (e.g. ART-PAY-001) pairing Git baselines,
--    Confluence page chains, and Jira tickets.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.logical_artifacts (
    portfolio_id                TEXT        NOT NULL,
    logical_artifact_id         TEXT        NOT NULL,
    wave_id                     TEXT,
    canonical_asset_id          TEXT        NOT NULL,
    artifact_type               TEXT        NOT NULL,
    artifact_title              TEXT        NOT NULL,
    git_repo                    TEXT        NOT NULL,
    git_path                    TEXT        NOT NULL,
    git_baseline_version        TEXT        NOT NULL,
    git_commit_sha              TEXT,
    sync_state                  TEXT        NOT NULL DEFAULT 'In-Sync',
    paired_legacy_artifact_id   TEXT,
    target_epic_key             TEXT,
    triage_queue_key            TEXT        NOT NULL DEFAULT 'APP-OWNER-TRIAGE',
    amendment_cause             TEXT,
    last_jira_ticket_key        TEXT,
    last_preflight_at           TIMESTAMPTZ,
    last_preflight_status       TEXT,
    created_at                  TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at                  TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (portfolio_id, logical_artifact_id),
    CONSTRAINT fk_logical_artifact_asset FOREIGN KEY (portfolio_id, canonical_asset_id)
        REFERENCES traceability.canonical_assets (portfolio_id, canonical_asset_id),
    CONSTRAINT fk_logical_artifact_paired_legacy FOREIGN KEY (portfolio_id, paired_legacy_artifact_id)
        REFERENCES traceability.logical_artifacts (portfolio_id, logical_artifact_id)
        DEFERRABLE INITIALLY DEFERRED,
    CONSTRAINT chk_logical_artifact_id_format CHECK (
        logical_artifact_id ~ '^ART-[A-Z0-9]+-[0-9]{3,}$'
    ),
    CONSTRAINT chk_logical_artifact_type CHECK (
        artifact_type IN ('component_bre', 'stitched_baseline', 'journey_spec', 'fe_spec')
    ),
    CONSTRAINT chk_logical_artifact_sync_state CHECK (
        sync_state IN ('In-Sync', 'Git-Ahead', 'Confluence-Ahead', 'Superseded')
    ),
    CONSTRAINT chk_logical_artifact_amendment_cause CHECK (
        amendment_cause IS NULL OR amendment_cause IN ('RE-Impacting Defect', 'Business-Driven Change')
    ),
    CONSTRAINT chk_logical_artifact_preflight_status CHECK (
        last_preflight_status IS NULL OR last_preflight_status IN ('pass', 'blocked_confluence_ahead', 'blocked_pending_signoff')
    )
) PARTITION BY LIST (portfolio_id);

CREATE TABLE IF NOT EXISTS traceability.logical_artifacts_default
    PARTITION OF traceability.logical_artifacts DEFAULT;

CREATE INDEX IF NOT EXISTS idx_logical_artifacts_sync_state
    ON traceability.logical_artifacts (portfolio_id, sync_state);
CREATE INDEX IF NOT EXISTS idx_logical_artifacts_asset
    ON traceability.logical_artifacts (portfolio_id, canonical_asset_id);

COMMENT ON TABLE traceability.logical_artifacts IS
    'Stable Logical Artifact ID linking Git code-derived baselines, Confluence versioned page chains, and Jira tickets.';

DROP TRIGGER IF EXISTS trg_logical_artifacts_updated_at ON traceability.logical_artifacts;
CREATE TRIGGER trg_logical_artifacts_updated_at
    BEFORE UPDATE ON traceability.logical_artifacts
    FOR EACH ROW EXECUTE FUNCTION traceability.set_updated_at();

-- ----------------------------------------------------------------------------
-- 7. confluence_page_versions (partitioned by portfolio_id)
--    Chain of physical Confluence pages (v1.0 Superseded -> v1.1 Active).
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.confluence_page_versions (
    portfolio_id            TEXT        NOT NULL,
    page_version_id         UUID        NOT NULL DEFAULT gen_random_uuid(),
    logical_artifact_id     TEXT        NOT NULL,
    version_label           TEXT        NOT NULL,
    confluence_page_id      TEXT        NOT NULL,
    confluence_space_key    TEXT        NOT NULL,
    page_url                TEXT        NOT NULL,
    page_status             TEXT        NOT NULL DEFAULT 'Draft',
    content_status_label    TEXT,
    supersedes_version_id   UUID,
    amendment_cause         TEXT,
    jira_amendment_key      TEXT,
    is_frozen               BOOLEAN     NOT NULL DEFAULT FALSE,
    approved_by             TEXT,
    approved_at             TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (portfolio_id, page_version_id),
    CONSTRAINT uq_confluence_artifact_version UNIQUE (portfolio_id, logical_artifact_id, version_label),
    CONSTRAINT uq_confluence_physical_page UNIQUE (portfolio_id, confluence_page_id),
    CONSTRAINT fk_confluence_logical_artifact FOREIGN KEY (portfolio_id, logical_artifact_id)
        REFERENCES traceability.logical_artifacts (portfolio_id, logical_artifact_id),
    CONSTRAINT fk_confluence_supersedes FOREIGN KEY (portfolio_id, supersedes_version_id)
        REFERENCES traceability.confluence_page_versions (portfolio_id, page_version_id),
    CONSTRAINT chk_confluence_version_label CHECK (
        version_label ~ '^v[0-9]+\.[0-9]+$'
    ),
    CONSTRAINT chk_confluence_page_status CHECK (
        page_status IN ('Draft', 'Active', 'Superseded')
    ),
    CONSTRAINT chk_confluence_superseded_frozen CHECK (
        page_status <> 'Superseded' OR is_frozen = TRUE
    ),
    CONSTRAINT chk_confluence_no_self_supersede CHECK (
        supersedes_version_id IS NULL OR supersedes_version_id <> page_version_id
    ),
    CONSTRAINT chk_confluence_amendment_cause CHECK (
        amendment_cause IS NULL OR amendment_cause IN ('RE-Impacting Defect', 'Business-Driven Change')
    )
) PARTITION BY LIST (portfolio_id);

CREATE TABLE IF NOT EXISTS traceability.confluence_page_versions_default
    PARTITION OF traceability.confluence_page_versions DEFAULT;

CREATE UNIQUE INDEX IF NOT EXISTS uq_confluence_one_active_page
    ON traceability.confluence_page_versions (portfolio_id, logical_artifact_id)
    WHERE page_status = 'Active';

COMMENT ON TABLE traceability.confluence_page_versions IS
    'Versioned chain of physical Confluence pages per Logical Artifact ID, preserving frozen approved pages on revision.';

DROP TRIGGER IF EXISTS trg_confluence_page_versions_updated_at ON traceability.confluence_page_versions;
CREATE TRIGGER trg_confluence_page_versions_updated_at
    BEFORE UPDATE ON traceability.confluence_page_versions
    FOR EACH ROW EXECUTE FUNCTION traceability.set_updated_at();

-- ----------------------------------------------------------------------------
-- 8. context_ledgers (partitioned by portfolio_id)
--    Active 4-part model-agnostic Agent Context Ledger (versioned JSONB).
--    Compact pointers/summaries only; export read-only snapshot to Git at
--    approved baselines and compact resolved drafts afterwards.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.context_ledgers (
    portfolio_id            TEXT        NOT NULL,
    ledger_id               UUID        NOT NULL DEFAULT gen_random_uuid(),
    wave_id                 TEXT,
    logical_artifact_id     TEXT        NOT NULL,
    canonical_asset_id      TEXT        NOT NULL,
    ledger_version          INTEGER     NOT NULL,
    ledger_status           TEXT        NOT NULL DEFAULT 'active',
    ledger_payload          JSONB       NOT NULL,
    ai_model_provenance     JSONB,
    checkpoint_trigger      TEXT,
    confirmed_by            TEXT,
    confirmed_at            TIMESTAMPTZ,
    git_snapshot_path       TEXT,
    git_snapshot_sha        TEXT,
    compacted_at            TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (portfolio_id, ledger_id),
    CONSTRAINT uq_context_ledger_version UNIQUE (portfolio_id, logical_artifact_id, ledger_version),
    CONSTRAINT fk_ledger_logical_artifact FOREIGN KEY (portfolio_id, logical_artifact_id)
        REFERENCES traceability.logical_artifacts (portfolio_id, logical_artifact_id),
    CONSTRAINT fk_ledger_canonical_asset FOREIGN KEY (portfolio_id, canonical_asset_id)
        REFERENCES traceability.canonical_assets (portfolio_id, canonical_asset_id),
    CONSTRAINT chk_ledger_version_positive CHECK (ledger_version >= 1),
    CONSTRAINT chk_ledger_status CHECK (
        ledger_status IN ('active', 'checkpointed', 'exported', 'compacted')
    ),
    CONSTRAINT chk_ledger_checkpoint_trigger CHECK (
        checkpoint_trigger IS NULL
        OR checkpoint_trigger IN ('end_of_session', 'formal_handoff', 'pre_baseline_lock')
    ),
    CONSTRAINT chk_ledger_four_parts CHECK (
        jsonb_typeof(ledger_payload) = 'object'
        AND ledger_payload ? 'objective_and_scope_anchor'
        AND ledger_payload ? 'decision_and_deliberation_log'
        AND ledger_payload ? 'pending_feedback_buffer'
        AND ledger_payload ? 'rolling_handoff_brief'
    ),
    CONSTRAINT chk_ledger_payload_compact CHECK (
        octet_length(ledger_payload::text) <= 262144
    ),
    CONSTRAINT chk_ledger_ai_provenance_object CHECK (
        ai_model_provenance IS NULL OR jsonb_typeof(ai_model_provenance) = 'object'
    ),
    CONSTRAINT chk_ledger_checkpoint_confirmation CHECK (
        ledger_status = 'active'
        OR (checkpoint_trigger IS NOT NULL AND confirmed_by IS NOT NULL AND confirmed_at IS NOT NULL)
    ),
    CONSTRAINT chk_ledger_exported_pointer CHECK (
        ledger_status NOT IN ('exported', 'compacted')
        OR (git_snapshot_path IS NOT NULL AND git_snapshot_sha IS NOT NULL)
    )
) PARTITION BY LIST (portfolio_id);

CREATE TABLE IF NOT EXISTS traceability.context_ledgers_default
    PARTITION OF traceability.context_ledgers DEFAULT;

CREATE INDEX IF NOT EXISTS idx_context_ledgers_payload_gin
    ON traceability.context_ledgers USING GIN (ledger_payload);
CREATE INDEX IF NOT EXISTS idx_context_ledgers_status
    ON traceability.context_ledgers (portfolio_id, ledger_status);

COMMENT ON TABLE traceability.context_ledgers IS
    'Versioned JSONB 4-part Agent Context Ledger (pointers & compact summaries only; no raw source code or chat logs).';

DROP TRIGGER IF EXISTS trg_context_ledgers_updated_at ON traceability.context_ledgers;
CREATE TRIGGER trg_context_ledgers_updated_at
    BEFORE UPDATE ON traceability.context_ledgers
    FOR EACH ROW EXECUTE FUNCTION traceability.set_updated_at();

-- ----------------------------------------------------------------------------
-- 9. drift_scans (partitioned by portfolio_id)
--    On-demand + wave-checkpoint BAU code-drift scans against pinned SCM tags.
--    Dual-Active shared nodes must tag both legacy and modernised owners.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS traceability.drift_scans (
    portfolio_id                TEXT        NOT NULL,
    scan_id                     UUID        NOT NULL DEFAULT gen_random_uuid(),
    wave_id                     TEXT,
    scan_trigger                TEXT        NOT NULL,
    canonical_asset_id          TEXT        NOT NULL,
    pinned_scm_tag              TEXT        NOT NULL,
    detected_scm_tag            TEXT        NOT NULL,
    drifted_component_count     INTEGER     NOT NULL DEFAULT 0,
    change_volume_loc           INTEGER     NOT NULL DEFAULT 0,
    change_summary              TEXT,
    is_dual_active              BOOLEAN     NOT NULL DEFAULT FALSE,
    jira_triage_ticket_key      TEXT,
    notified_owners             JSONB       NOT NULL DEFAULT '{}'::JSONB,
    scanned_by                  TEXT        NOT NULL,
    scanned_at                  TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    PRIMARY KEY (portfolio_id, scan_id),
    CONSTRAINT fk_drift_canonical_asset FOREIGN KEY (portfolio_id, canonical_asset_id)
        REFERENCES traceability.canonical_assets (portfolio_id, canonical_asset_id),
    CONSTRAINT chk_drift_scan_trigger CHECK (
        scan_trigger IN ('on_demand', 'wave_checkpoint')
    ),
    CONSTRAINT chk_drift_counts_non_negative CHECK (
        drifted_component_count >= 0 AND change_volume_loc >= 0
    ),
    CONSTRAINT chk_drift_summary_compact CHECK (
        change_summary IS NULL OR length(change_summary) <= 1000
    ),
    CONSTRAINT chk_drift_notified_owners_object CHECK (
        jsonb_typeof(notified_owners) = 'object'
    ),
    CONSTRAINT chk_drift_dual_active_owners CHECK (
        NOT (is_dual_active AND jira_triage_ticket_key IS NOT NULL)
        OR (
            notified_owners ? 'legacy_owner'
            AND notified_owners ? 'modernised_owner'
            AND jsonb_typeof(notified_owners->'legacy_owner') = 'string'
            AND jsonb_typeof(notified_owners->'modernised_owner') = 'string'
            AND length(trim(notified_owners->>'legacy_owner')) > 0
            AND length(trim(notified_owners->>'modernised_owner')) > 0
        )
    )
) PARTITION BY LIST (portfolio_id);

CREATE TABLE IF NOT EXISTS traceability.drift_scans_default
    PARTITION OF traceability.drift_scans DEFAULT;

CREATE INDEX IF NOT EXISTS idx_drift_scans_asset_time
    ON traceability.drift_scans (portfolio_id, canonical_asset_id, scanned_at DESC);
CREATE INDEX IF NOT EXISTS idx_drift_scans_dual_active
    ON traceability.drift_scans (portfolio_id, is_dual_active)
    WHERE is_dual_active = TRUE AND drifted_component_count > 0;

COMMENT ON TABLE traceability.drift_scans IS
    'On-demand and wave-checkpoint BAU drift scans against pinned mainframe SCM tags. No forced fixed schedule.';

-- ----------------------------------------------------------------------------
-- Governance Views
-- ----------------------------------------------------------------------------

-- Decommission readiness for shared/redundant legacy nodes
CREATE OR REPLACE VIEW traceability.v_decommission_readiness AS
SELECT
    a.portfolio_id,
    a.canonical_asset_id,
    a.lifecycle_state,
    a.is_shared,
    a.application_owner,
    COUNT(ac.consumer_link_id) FILTER (
        WHERE ac.is_active = TRUE
          AND c.decommissioned_at IS NULL
          AND c.lifecycle_state IN ('Legacy-Only', 'Dual-Active')
    ) AS active_legacy_consumer_count,
    CASE
        WHEN COUNT(ac.consumer_link_id) FILTER (
            WHERE ac.is_active = TRUE
              AND c.decommissioned_at IS NULL
              AND c.lifecycle_state IN ('Legacy-Only', 'Dual-Active')
        ) = 0 THEN 'eligible_for_decommission'
        ELSE 'blocked_active_legacy_consumers'
    END AS decommission_gate_status
FROM traceability.canonical_assets a
LEFT JOIN traceability.asset_consumers ac
    ON ac.portfolio_id = a.portfolio_id
   AND ac.provider_canonical_id = a.canonical_asset_id
LEFT JOIN traceability.canonical_assets c
    ON c.portfolio_id = ac.portfolio_id
   AND c.canonical_asset_id = ac.consumer_canonical_id
WHERE a.decommissioned_at IS NULL
  AND a.lifecycle_state IN ('Legacy-Only', 'Dual-Active')
GROUP BY a.portfolio_id, a.canonical_asset_id, a.lifecycle_state, a.is_shared, a.application_owner;

-- Pending High Risk dropped-rule exclusions requiring SME + Risk/Tech approval
CREATE OR REPLACE VIEW traceability.v_high_risk_pending_signoffs AS
SELECT
    portfolio_id,
    canonical_asset_id,
    rule_id,
    artifact_layer,
    provenance_sub_type,
    drop_rationale,
    jira_signoff_key,
    (sme_approved_at IS NOT NULL)       AS sme_approved,
    (risk_tech_approved_at IS NOT NULL) AS risk_tech_approved,
    updated_at
FROM traceability.tracked_rules
WHERE provenance_code = 'RE-Dropped'
  AND risk_tier = 'High Risk'
  AND drop_status = 'pending_high_risk_signoff';

-- Git-Confluence sync drift overview
CREATE OR REPLACE VIEW traceability.v_sync_drift_summary AS
SELECT
    la.portfolio_id,
    la.logical_artifact_id,
    la.canonical_asset_id,
    la.git_baseline_version,
    la.sync_state,
    la.amendment_cause,
    COALESCE(la.target_epic_key, la.triage_queue_key) AS routing_destination,
    cpv.version_label        AS active_confluence_version,
    cpv.content_status_label AS confluence_status_label,
    la.last_preflight_status,
    la.last_preflight_at
FROM traceability.logical_artifacts la
LEFT JOIN traceability.confluence_page_versions cpv
    ON cpv.portfolio_id = la.portfolio_id
   AND cpv.logical_artifact_id = la.logical_artifact_id
   AND cpv.page_status = 'Active';

-- Dual-Active BAU drift alerts
CREATE OR REPLACE VIEW traceability.v_dual_active_drift_alerts AS
SELECT
    portfolio_id,
    scan_id,
    wave_id,
    scan_trigger,
    canonical_asset_id,
    pinned_scm_tag,
    detected_scm_tag,
    drifted_component_count,
    change_volume_loc,
    jira_triage_ticket_key,
    notified_owners->>'legacy_owner'     AS legacy_owner,
    notified_owners->>'modernised_owner' AS modernised_owner,
    scanned_at
FROM traceability.drift_scans
WHERE is_dual_active = TRUE
  AND drifted_component_count > 0;

-- ----------------------------------------------------------------------------
-- Example Portfolio Partitions (uncomment & adjust per programme/portfolio)
-- ----------------------------------------------------------------------------
-- CREATE TABLE traceability.canonical_assets_retail_banking
--     PARTITION OF traceability.canonical_assets FOR VALUES IN ('retail_banking');
-- CREATE TABLE traceability.asset_consumers_retail_banking
--     PARTITION OF traceability.asset_consumers FOR VALUES IN ('retail_banking');
-- CREATE TABLE traceability.sme_ownership_retail_banking
--     PARTITION OF traceability.sme_ownership FOR VALUES IN ('retail_banking');
-- CREATE TABLE traceability.tracked_rules_retail_banking
--     PARTITION OF traceability.tracked_rules FOR VALUES IN ('retail_banking');
-- CREATE TABLE traceability.logical_artifacts_retail_banking
--     PARTITION OF traceability.logical_artifacts FOR VALUES IN ('retail_banking');
-- CREATE TABLE traceability.confluence_page_versions_retail_banking
--     PARTITION OF traceability.confluence_page_versions FOR VALUES IN ('retail_banking');
-- CREATE TABLE traceability.context_ledgers_retail_banking
--     PARTITION OF traceability.context_ledgers FOR VALUES IN ('retail_banking');
-- CREATE TABLE traceability.drift_scans_retail_banking
--     PARTITION OF traceability.drift_scans FOR VALUES IN ('retail_banking');
