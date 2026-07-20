# SCOPE.md — terraform-databricks-model-serving-endpoint

> **Discovery correction (read first)**: this module's original design plan assumed
> the keystone resource is `databricks_model_serving_endpoint`. **That resource does not exist** in
> the live `databricks/databricks ~> 1.117.0` schema (verified via
> `terraform providers schema -json` at `C:\tmp\databricks_schema\schema.json`). The correct, current
> resource is **`databricks_model_serving`**, confirmed present and not deprecated. This SCOPE.md, and
> the module's eventual `.tf` files, target `databricks_model_serving`. Re-verify this via
> the live provider schema again at actual authoring time — provider naming can change
> across versions.

## Design intent
Provisions a Databricks Model Serving endpoint (`databricks_model_serving`) as a single unit whose
served-entity configuration is expressed declaratively via `dynamic` blocks nested inside the
keystone's own `config` block — matching the provider's native nested-block schema for this resource,
rather than inventing a separate child resource that the provider does not expose. This module exists
on its own (not folded into `terraform-databricks-mlflow-experiment` or a generic "ML resource" module)
because model serving has its own lifecycle, its own permission surface, and its own cost profile
(provisioned throughput / compute-per-endpoint) distinct from experiment tracking.

## In scope
- `databricks_model_serving.this` (single, keystone)
- No separate `for_each` **resource** for served entities. Per this library's
  native-nested-block-composite shape, the following are all rendered as `dynamic` blocks nested
  inside `config` (and its siblings) on the keystone itself, driven by keyed `map(object(...))`
  variables:
  - `config.served_entities` (preferred; keyed by entity name) — `entity_name`, `entity_version`,
    `workload_size`, `scale_to_zero_enabled`, `burst_scaling_enabled`,
    `min_provisioned_concurrency`/`max_provisioned_concurrency`,
    `min_provisioned_throughput`/`max_provisioned_throughput`, `environment_vars`,
    `instance_profile_arn`, and the nested `external_model` block for non-Databricks model providers.
  - `config.served_models` (deprecated by the provider in favor of `served_entities` — see Provider
    gotchas; supported only as a documented legacy path, not the default example path).
  - `config.traffic_config.routes`, `config.auto_capture_config`.
  - `ai_gateway` (guardrails, rate_limits, usage_tracking_config, inference_table_config,
    fallback_config), `email_notifications`.
- Top-level `tags` (set of `{key, value}`) and `timeouts` (`create`, `update`) — this resource's
  schema genuinely supports both; see Provider gotchas and Design decisions.

## Out of scope / consumed by id
- The Unity Catalog registered model (name + version) referenced by each `served_entities`/
  `served_models` entry's `entity_name`/`entity_version` (or `model_name`/`model_version`) fields —
  owned by whatever process registers models into Unity Catalog. No module in this catalog owns model
  registration; this module consumes the name/version as caller-supplied strings only.
- `budget_policy_id` — owned by `terraform-databricks-budget-policy`, consumed here only by reference.
- Any external (non-Databricks) model provider's API credentials embedded in an `external_model`
  block (e.g. `openai_api_key_plaintext`, `anthropic_api_key_plaintext`) — these are the served
  entity's own credentials to a third-party API, not this module's Databricks auth. They are typed,
  `sensitive = true`-flagged variables, per this library's exception for resource-owned
  identity/credential metadata — see "Design decisions" below for the FINAL, as-authored shape (a
  separate `served_entities_external_models` variable, not a nested field inside `served_entities`).
- Five of the live schema's eight third-party `external_model` provider-config blocks
  (`ai21labs_config`, `amazon_bedrock_config`, `cohere_config`, `google_cloud_vertex_ai_config`,
  `palm_config`) — deliberately not typed by this module (see "Design decisions").

## Consumes
| Input | Type | Source module |
|---|---|---|
| `budget_policy_id` | `optional(string)` | `terraform-databricks-budget-policy` output `policy_id` — **note**: that module's live schema has no top-level `id` attribute at all; its primary identifier is `policy_id`. Do not assume a generic `.id` reference will work when wiring the end-to-end composition example. As of this writing `terraform-databricks-budget-policy` is not yet fully authored (no `.tf`/README yet) — this module's end-to-end composition example is written against its planned contract, flagged with an `> ℹ️` callout. |

## 🔑 Required Databricks Permissions & Scopes
- Workspace-level: model-serving-endpoint creation entitlement. The provider schema itself does not
  encode a permission model (schemas describe resource shape, not RBAC) — verify the exact
  entitlement/role name against current Databricks workspace-admin documentation at authoring time
  rather than treating this bullet as final.
- If `served_entities`/`served_models` references a Unity Catalog registered model: read access to
  the model's catalog/schema (`USE_CATALOG`, `USE_SCHEMA`) and permission to read the specific model
  version being served.
- If `budget_policy_id` is set: no additional grant beyond referencing an existing account-level
  budget policy by ID; the caller does not need account-admin rights to merely reference a policy ID
  from a workspace-plane resource.

## Databricks Prerequisites
- Workspace-level provider context (not account-level) — `databricks_model_serving` is a
  workspace-plane resource; confirmed by the absence of any `account_id`-shaped attribute in its
  schema (only `provider_config.workspace_id`, a framework workspace-targeting attribute).
- The Unity Catalog registered model referenced by `served_entities`/`served_models` must already
  exist with at least one registered version before this module's `apply` — Terraform cannot create
  model versions from within this module.
- If `budget_policy_id` is set, the referenced `terraform-databricks-budget-policy` policy must already
  exist at the account level.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `id` | Model serving endpoint ID (`databricks_model_serving.this.id`) | Downstream permissions/monitoring tooling |
| `serving_endpoint_id` | A separate computed identifier in the live schema, distinct from `id` — confirmed as-authored: both `id` and `serving_endpoint_id` are independent `computed` attributes in the live schema (`C:\tmp\databricks_schema\model_serving.json`), not aliases of one another | Client applications invoking the endpoint |
| `endpoint_url` | Computed invocation URL | Client applications invoking the endpoint |
| `name` | Echoes `var.name` | Convenience output; matches this library's "id, then name" outputs.tf convention |

## Provider gotchas
- **RENAMED RESOURCE**: see the callout at the top of this document. `databricks_model_serving_endpoint`
  does not exist; the correct resource is `databricks_model_serving`. Re-confirm at authoring time.
- `config.served_models` is **deprecated** ("Please use 'config.served_entities' instead of
  'config.served_models'") — the module's default/quick-start example path uses `served_entities`;
  `served_models` is supported only as a documented legacy variant.
- The top-level `rate_limits` block is **deprecated** ("Please use AI Gateway to manage rate limits")
  in favor of `ai_gateway.rate_limits` — do not default new examples to the deprecated top-level
  block.
- `ai_gateway.guardrails.input`/`output` blocks' `invalid_keywords`/`valid_topics` fields are
  deprecated in favor of the `pii`/`safety` sub-fields — prefer the current fields in examples.
- `tags` uses `nesting_mode = "set"` with a **required** `key` and optional `value` — model this in
  `variables.tf` as a set/list of `{key = string, value = optional(string)}` objects, not a bare
  `map(string)`, since the provider itself models it as a repeated block, not a map attribute.
- `timeouts` supports only `create` and `update` (no `delete`) — do not offer a `delete` timeout
  variable that the schema does not support.
- `provider_config.workspace_id` (optional + computed) is present on this resource, as it is on
  several others in this catalog's live schema snapshot. Default posture: workspace targeting belongs
  to the caller's provider alias (this library's authentication model), not a module variable — do not
  expose `provider_config` unless a concrete multi-workspace need is demonstrated at authoring time.
- `config.served_entities[].external_model` nested block contains numerous third-party-provider
  credential-shaped fields for proxying non-Databricks models (OpenAI, Anthropic, Amazon Bedrock,
  Cohere, Google Vertex AI, PaLM, and a generic `custom_provider_config`). Several sub-fields are
  explicitly marked `sensitive = true` in the schema (`*_api_key_plaintext`, `token_plaintext`,
  `value_plaintext`). **As-authored correction**: Terraform cannot mark a single `object()` attribute
  `sensitive = true` independently of its siblings within one `variable` block. Following this
  library's own precedent in `terraform-databricks-storage-credential` (its Azure/Cloudflare/GCP
  cloud-identity blocks), the credential-bearing `external_model` shape was split into its own,
  entirely-`sensitive = true` variable (`served_entities_external_models`), keyed by the same map key
  as `served_entities`, rather than nested as a field inside `served_entities` itself — nesting it
  there would have forced the whole `served_entities` map (including non-sensitive fields like
  `entity_name`, `workload_size`) to be marked sensitive too.

## Design decisions
Classified as a **native-nested-block composite** (not a composite with a `for_each` child resource)
because the provider models every served-entity/served-model/route/auto-capture concept as a repeated
block inside `config` on `databricks_model_serving` itself — there is no separate
`databricks_served_entity` (or similar) resource type in the live schema. This mirrors
`terraform-databricks-job`'s `task`-block treatment (this library's module design pattern). `tags` and
`timeouts` are exposed as module variables — unlike most Unity Catalog primitives in this library,
this resource's schema genuinely supports both, so this library's house rule ("no universal
tail unless the specific resource supports it") applies in the affirmative here, not the usual
negative case that governs most other modules in this catalog.

**`external_model` typed-contract-vs-coverage tradeoff (SCOPE DECISION, resolved during authoring)**:
the live schema's `external_model` block supports eight third-party provider config blocks. Fully
typing all eight would make this module disproportionately large relative to the rest of this
library's modules (mirroring the reasoning behind `terraform-databricks-cluster`'s bounded `spark_conf`
escape hatch rather than a fully-typed Spark-configuration surface). This module types the four
config blocks judged most likely for Casey's use cases — `openai_config`, `anthropic_config`,
`databricks_model_serving_config` (Databricks-to-Databricks routing), and `custom_provider_config`
(a generic HTTP-reachable-API escape hatch covering any provider not explicitly typed) — and omits
`ai21labs_config`, `amazon_bedrock_config`, `cohere_config`, `google_cloud_vertex_ai_config`, and
`palm_config`. A caller needing an omitted provider config must fork this module or wait for a future
minor version; this is documented in the README's Architecture Notes, not silently dropped.

**`ai_gateway` scope (SCOPE DECISION, resolved during authoring)**: unlike `external_model`, this
module types every documented AI Gateway sub-block present in the live schema —
`fallback_config`, `guardrails` (current `safety`/`pii.behavior` fields only; the deprecated
`invalid_keywords`/`valid_topics` fields are never rendered), `inference_table_config`,
`rate_limits` (the AI-Gateway-scoped, non-deprecated surface), and `usage_tracking_config` — no
bounding was needed here since the live schema's `ai_gateway` surface is small enough to type in
full. The module never renders the sibling top-level `rate_limits` block, which the provider
explicitly deprecates in favor of `ai_gateway.rate_limits`.
