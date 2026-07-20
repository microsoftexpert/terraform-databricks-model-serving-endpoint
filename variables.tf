variable "name" {
 type = string
 description = <<-DESCRIPTION
 Name of the model serving endpoint, unique within the workspace.

 The live provider schema marks this attribute Required with no length/character
 constraint documented at the schema level; this module still requires a non-empty string
 at plan time rather than letting an empty string reach the Databricks API.
 DESCRIPTION

 validation {
 condition = length(var.name) > 0
 error_message = "name must not be empty."
 }
}

variable "description" {
 type = string
 default = null
 description = "Free-text description of this model serving endpoint. Optional; leave null to accept the API's default (no description)."
}

variable "budget_policy_id" {
 type = string
 default = null
 description = <<-DESCRIPTION
 ID of an account-level Databricks budget policy to attribute this endpoint's usage/cost to.

 Consumed from `terraform-databricks-budget-policy`'s `policy_id` output — that module's live
 schema has no `id` attribute at all, so do not attempt to reference a generic `.id` when
 wiring this input; reference `.policy_id` explicitly. Leave `null` (the default) to leave
 this endpoint's usage unattributed to any budget policy.
 DESCRIPTION
}

variable "route_optimized" {
 type = bool
 default = false
 description = <<-DESCRIPTION
 Whether to enable Databricks' route-optimized serving path (lower P99 latency, additional
 infrastructure requirements documented by Databricks for this feature).

 Default `false`, matching the API's own default — this is a performance/infrastructure
 opt-in, not a secure-by-default concern in this module's Secure-by-default table, so it is not
 called out as one. Set `true` explicitly once the workspace's
 route-optimized prerequisites are confirmed.
 DESCRIPTION
}

variable "served_entities" {
 type = map(object({
 entity_name = string
 entity_version = optional(string)
 workload_size = optional(string)
 workload_type = optional(string)
 scale_to_zero_enabled = optional(bool, true)
 burst_scaling_enabled = optional(bool)
 min_provisioned_concurrency = optional(number)
 max_provisioned_concurrency = optional(number)
 min_provisioned_throughput = optional(number)
 max_provisioned_throughput = optional(number)
 provisioned_model_units = optional(number)
 environment_vars = optional(map(string), {})
 instance_profile_arn = optional(string)
 }))
 default = {}
 description = <<-DESCRIPTION
 Served entities for this endpoint (the provider's current, non-deprecated served-entity
 surface — prefer this over `served_models` below), keyed by a caller-chosen stable
 identifier (NOT sent to the API — only `entity_name`/`entity_version` inside each object
 are). Rendered as repeated `served_entities` blocks nested inside this resource's own
 `config` block via `dynamic`, per the provider's native-nested-block schema — there is no
 separate `databricks_served_entity` resource type.

 - `entity_name` (required) — Unity Catalog registered model name (`catalog.schema.model`)
 or a Databricks-provided foundation model name. Owned/registered by whatever process
 registers models into Unity Catalog; this module consumes it as a caller-supplied string.
 - `entity_version` — model version to serve. Required in practice for a UC registered
 model; omit for endpoints that only ever serve `external_model`-routed traffic.
 - `workload_size` / `workload_type` — free-text per the live schema (no enum encoded at the
 schema level); consult current Databricks documentation for legal values before setting.
 - `scale_to_zero_enabled` — defaults to `true` in this module (secure/cost default: an idle
 served entity does not hold provisioned compute indefinitely). Set `false` explicitly to
 keep the entity always warm.
 - `environment_vars` — defaults to `{}` so `main.tf` needs no null guard.

 Third-party (`external_model`) credentials for an entry keyed the same as this map are
 supplied via the separate `served_entities_external_models` variable below, NOT here —
 Terraform cannot mark a single object attribute sensitive independently of its siblings, so
 the credential-bearing sub-object is split into its own `sensitive = true` variable (same
 pattern this library already uses in `terraform-databricks-storage-credential`'s cloud-identity
 blocks). Do not add a bare `external_model` field to this object.
 DESCRIPTION

 validation {
 condition = alltrue([for k, v in var.served_entities: length(v.entity_name) > 0])
 error_message = "Every served_entities entry's entity_name must be a non-empty string."
 }
}

variable "served_entities_external_models" {
 type = map(object({
 name = string
 provider = string
 task = string

 openai_config = optional(object({
 openai_api_base = optional(string)
 openai_api_key_plaintext = optional(string)
 openai_api_type = optional(string)
 openai_api_version = optional(string)
 openai_deployment_name = optional(string)
 openai_organization = optional(string)
 microsoft_entra_client_id = optional(string)
 microsoft_entra_client_secret_plaintext = optional(string)
 microsoft_entra_tenant_id = optional(string)
 }))

 anthropic_config = optional(object({
 anthropic_api_key_plaintext = optional(string)
 }))

 databricks_model_serving_config = optional(object({
 databricks_workspace_url = string
 databricks_api_token_plaintext = optional(string)
 }))

 custom_provider_config = optional(object({
 custom_provider_url = string

 api_key_auth = optional(object({
 key = string
 value_plaintext = optional(string)
 }))

 bearer_token_auth = optional(object({
 token_plaintext = optional(string)
 }))
 }))
 }))
 default = {}
 sensitive = true
 description = <<-DESCRIPTION
 Third-party (`external_model`) model-provider configuration for `served_entities` entries
 that proxy a non-Databricks model, keyed by the SAME key used in `var.served_entities` so
 `main.tf` can join the two maps. Rendered as the `external_model` block nested inside the
 corresponding `served_entities` block.

 SCOPE DECISION (typed-contract-vs-coverage tradeoff, following this library's
 `terraform-databricks-cluster` `spark_conf` precedent): the live schema's `external_model`
 block supports SEVEN third-party provider config blocks (`ai21labs_config`,
 `amazon_bedrock_config`, `anthropic_config`, `cohere_config`, `custom_provider_config`,
 `databricks_model_serving_config`, `google_cloud_vertex_ai_config`, `openai_config`,
 `palm_config`). Fully typing all of them would make this module disproportionately large
 relative to the rest of this library's modules. This module types the four bounded to our
 most likely use cases — `openai_config`, `anthropic_config`,
 `databricks_model_serving_config` (Databricks-to-Databricks routing), and
 `custom_provider_config` (a generic escape hatch for any HTTP-reachable model API) — and
 OMITS `ai21labs_config`, `amazon_bedrock_config`, `cohere_config`,
 `google_cloud_vertex_ai_config`, and `palm_config`. A caller needing one of the omitted
 provider configs must fork this module or wait for a future minor version that adds it; see
 Architecture Notes in the README for the full rationale.

 Every `*_plaintext` leaf field here is the served entity's own credential to a third-party
 API — not this module's Databricks provider authentication — but is still credential
 material, so this ENTIRE variable is marked `sensitive = true` (Terraform cannot mark a
 single object attribute sensitive independently of its siblings; `name`/`provider`/`task`
 are masked in plan/apply output as an accepted side effect of protecting the plaintext
 credential fields, matching this library's `terraform-databricks-storage-credential`
 precedent). Prefer the non-plaintext `*_api_key`/`*_token` sibling fields (Databricks secret
 references, e.g. `{{secrets/scope/key}}`) over the `*_plaintext` fields wherever the target
 provider config supports both — this module does not omit the non-plaintext fields, but the
 live schema shows `openai_config`/`anthropic_config`/`databricks_model_serving_config`
 genuinely offer both, so this description flags the safer choice explicitly.
 DESCRIPTION
}

variable "served_models" {
 type = map(object({
 model_name = string
 model_version = string
 workload_size = optional(string)
 workload_type = optional(string)
 scale_to_zero_enabled = optional(bool, true)
 burst_scaling_enabled = optional(bool)
 min_provisioned_concurrency = optional(number)
 max_provisioned_concurrency = optional(number)
 min_provisioned_throughput = optional(number)
 max_provisioned_throughput = optional(number)
 provisioned_model_units = optional(number)
 environment_vars = optional(map(string), {})
 instance_profile_arn = optional(string)
 }))
 default = {}
 description = <<-DESCRIPTION
 DEPRECATED legacy served-model entries, keyed by a caller-chosen stable identifier. The
 live provider schema marks this entire block deprecated: "Please use 'config.served_entities'
 instead of 'config.served_models'." Supported here only as a documented legacy path for
 endpoints not yet migrated — do not use this for new endpoints; use `served_entities`
 instead. `model_name` and `model_version` are both required by the provider (unlike
 `served_entities`' optional `entity_name`/`entity_version`).
 DESCRIPTION

 validation {
 condition = alltrue([
 for k, v in var.served_models: length(v.model_name) > 0 && length(v.model_version) > 0
 ])
 error_message = "Every served_models entry's model_name and model_version must be non-empty strings."
 }
}

variable "traffic_config" {
 type = object({
 routes = list(object({
 served_entity_name = optional(string)
 served_model_name = optional(string)
 traffic_percentage = number
 }))
 })
 default = null
 description = <<-DESCRIPTION
 Traffic-splitting routes across this endpoint's `served_entities`/`served_models`, rendered
 as `config.traffic_config.routes`. Leave `null` (the default) for a single-entity endpoint
 with no explicit split (the API-implied 100% route to the sole served entity).

 Each route names exactly one of `served_entity_name` (matches a `served_entities` entry's
 `entity_name`) or `served_model_name` (matches a `served_models` entry's `model_name`) — this
 module does not enforce the exactly-one rule via `validation {}` because either field being
 absent is a legal, provider-accepted route shape (see Architecture Notes for the reasoning
 parallel to the cluster module's `autoscale`/`num_workers` precedent). `traffic_percentage`
 is required per route; this module DOES validate that the full route set sums to 100.
 DESCRIPTION

 validation {
 condition = var.traffic_config == null || sum([for r in var.traffic_config.routes: r.traffic_percentage]) == 100
 error_message = "traffic_config.routes' traffic_percentage values must sum to exactly 100."
 }
}

variable "auto_capture_config" {
 type = object({
 catalog_name = optional(string)
 schema_name = optional(string)
 table_name_prefix = optional(string)
 enabled = optional(bool, true)
 })
 default = null
 description = <<-DESCRIPTION
 Inference-table auto-capture configuration, rendered as `config.auto_capture_config`. Leave
 `null` (the default) to leave inference logging unconfigured.

 Secure default: when this block IS supplied, `enabled` defaults to `true` — a regulated FI
 that goes to the trouble of naming a `catalog_name`/`schema_name` for inference logging
 almost always wants that logging active immediately, not silently disabled pending a second
 explicit flag. Set `enabled = false` explicitly to declare the target catalog/schema without
 yet turning on capture. See the README's Architecture Notes and Design Principles for this
 secure-by-default rationale.
 DESCRIPTION
}

variable "email_notifications" {
 type = object({
 on_update_success = optional(list(string), [])
 on_update_failure = optional(list(string), [])
 })
 default = null
 description = "Email addresses notified on endpoint config update success/failure. Leave null (the default) for no email notifications."
}

variable "ai_gateway" {
 type = object({
 fallback_config = optional(object({
 enabled = bool
 }))

 guardrails = optional(object({
 input = optional(object({
 safety = optional(bool)
 pii = optional(object({
 behavior = optional(string)
 }))
 }))
 output = optional(object({
 safety = optional(bool)
 pii = optional(object({
 behavior = optional(string)
 }))
 }))
 }))

 inference_table_config = optional(object({
 catalog_name = optional(string)
 schema_name = optional(string)
 table_name_prefix = optional(string)
 enabled = optional(bool, true)
 }))

 rate_limits = optional(list(object({
 calls = optional(number)
 key = optional(string)
 principal = optional(string)
 renewal_period = string
 tokens = optional(number)
 })), [])

 usage_tracking_config = optional(object({
 enabled = optional(bool, true)
 }))
 })
 default = null
 description = <<-DESCRIPTION
 AI Gateway configuration for this endpoint, rendered as the top-level `ai_gateway` block.
 Leave `null` (the default) for no AI Gateway configuration.

 SCOPE DECISION (bounded coverage, following this library's `spark_conf`-precedent
 approach): this module types `fallback_config`, `guardrails` (current `safety`/`pii.behavior`
 fields only — the deprecated `invalid_keywords`/`valid_topics` fields are deliberately
 OMITTED, never rendered), `inference_table_config`, `rate_limits` (the AI-Gateway-scoped,
 NON-deprecated `rate_limits` — see `main.tf`'s comment distinguishing this from the
 deprecated TOP-LEVEL `rate_limits` block, which this module never exposes), and
 `usage_tracking_config`. This covers every documented AI Gateway sub-block in the live
 schema, so no further bounding was needed here (unlike `external_model`'s seven-provider
 matrix above).

 Secure defaults baked into the nested optional fields: `inference_table_config.enabled` and
 `usage_tracking_config.enabled` both default to `true` once their parent block is supplied,
 for the same "opting in should not silently no-op" reasoning as `auto_capture_config` above.
 `guardrails.input.pii.behavior` / `guardrails.output.pii.behavior` are left as free-text
 strings (no `validation {}` enum) because the live schema does not encode a closed enum for
 this field and this module does not want to invent one that could reject a legal, undocumented
 API value — consult current Databricks AI Gateway documentation for legal values before
 setting.

 This module NEVER renders the DEPRECATED top-level `rate_limits` block (a sibling of
 `ai_gateway` in the live schema, not nested inside it) — Databricks' own deprecation message
 reads "Please use AI Gateway to manage rate limits," so `ai_gateway.rate_limits` (this field)
 is the only rate-limiting surface this module exposes.
 DESCRIPTION
}

variable "tags" {
 type = list(object({
 key = string
 value = optional(string)
 }))
 default = []
 description = <<-DESCRIPTION
 Tags for this model serving endpoint, rendered as repeated top-level `tags` blocks.

 The live provider schema models `tags` with `nesting_mode = "set"` and a REQUIRED `key`
 (optional `value`) — a repeated block, not a `map(string)` attribute. This module types
 `var.tags` as a `list(object({ key = string, value = optional(string) }))` to mirror that
 shape precisely (a bare `map(string)` cannot express two entries sharing intent with
 different values the way the provider's own set-of-objects shape can, and would silently
 collapse a caller's duplicate-key attempt instead of surfacing it). Defaults to `[]` so
 `main.tf` needs no null guard.
 DESCRIPTION
}

variable "timeouts" {
 type = object({
 create = optional(string)
 update = optional(string)
 })
 default = null
 description = <<-DESCRIPTION
 Per-operation timeout overrides for this resource. The live provider schema supports ONLY
 `create` and `update` on `databricks_model_serving` — there is no `delete` timeout in this
 resource's schema, so this module does not offer one (this library's house rule:
 add a `timeouts` variable only when the specific resource's schema genuinely supports it,
 and only with the exact sub-fields the schema exposes). Leave `null` (the default) to accept
 the provider's own default timeouts. Values are Go duration strings, e.g. `"30m"`, `"1h"`.
 DESCRIPTION
}
