# NATIVE-NESTED-BLOCK COMPOSITE (this library's module design pattern): databricks_model_serving
# models every served-entity/served-model/route/auto-capture concept as a repeated block nested
# inside its own `config` block, not as a separate resource type — mirroring
# terraform-databricks-job's `task` block treatment. There is therefore no `for_each` **resource**
# anywhere in this file; every keyed map(object()) variable is rendered via a `dynamic` block
# nested inside the single keystone resource below.
resource "databricks_model_serving" "this" {
 name = var.name
 description = var.description
 budget_policy_id = var.budget_policy_id
 route_optimized = var.route_optimized

 # `config` (max_items = 1) is rendered only when the caller actually populated one of its
 # children — an empty config block is never useful and would only add noise to the plan.
 dynamic "config" {
 for_each = (length(var.served_entities) > 0 ||
 length(var.served_models) > 0 ||
 var.traffic_config != null ||
 var.auto_capture_config != null) ? [1]: []

 content {
 dynamic "auto_capture_config" {
 for_each = var.auto_capture_config != null ? [var.auto_capture_config]: []
 content {
 catalog_name = try(auto_capture_config.value.catalog_name, null)
 schema_name = try(auto_capture_config.value.schema_name, null)
 table_name_prefix = try(auto_capture_config.value.table_name_prefix, null)
 enabled = try(auto_capture_config.value.enabled, null)
 }
 }

 # Preferred, non-deprecated served-entity surface. Keyed by the caller's own stable
 # identifier (var.served_entities' map key) purely to keep this dynamic block's diffs
 # stable when an entry is added/removed from the middle of the map — the key itself is
 # never sent to the Databricks API, only entity_name/entity_version are.
 dynamic "served_entities" {
 for_each = var.served_entities
 content {
 entity_name = served_entities.value.entity_name
 entity_version = try(served_entities.value.entity_version, null)
 workload_size = try(served_entities.value.workload_size, null)
 workload_type = try(served_entities.value.workload_type, null)
 scale_to_zero_enabled = try(served_entities.value.scale_to_zero_enabled, null)
 burst_scaling_enabled = try(served_entities.value.burst_scaling_enabled, null)
 min_provisioned_concurrency = try(served_entities.value.min_provisioned_concurrency, null)
 max_provisioned_concurrency = try(served_entities.value.max_provisioned_concurrency, null)
 min_provisioned_throughput = try(served_entities.value.min_provisioned_throughput, null)
 max_provisioned_throughput = try(served_entities.value.max_provisioned_throughput, null)
 provisioned_model_units = try(served_entities.value.provisioned_model_units, null)
 environment_vars = try(served_entities.value.environment_vars, null)
 instance_profile_arn = try(served_entities.value.instance_profile_arn, null)

 # Joined from the separate, sensitive-marked var.served_entities_external_models map
 # by the SAME key — see variables.tf for why the credential-bearing sub-object lives
 # in its own variable rather than nested inside var.served_entities itself.
 dynamic "external_model" {
 for_each = lookup(var.served_entities_external_models, served_entities.key, null) != null ? [var.served_entities_external_models[served_entities.key]]: []
 content {
 name = external_model.value.name
 provider = external_model.value.provider
 task = external_model.value.task

 dynamic "openai_config" {
 for_each = external_model.value.openai_config != null ? [external_model.value.openai_config]: []
 content {
 openai_api_base = try(openai_config.value.openai_api_base, null)
 openai_api_key_plaintext = try(openai_config.value.openai_api_key_plaintext, null)
 openai_api_type = try(openai_config.value.openai_api_type, null)
 openai_api_version = try(openai_config.value.openai_api_version, null)
 openai_deployment_name = try(openai_config.value.openai_deployment_name, null)
 openai_organization = try(openai_config.value.openai_organization, null)
 microsoft_entra_client_id = try(openai_config.value.microsoft_entra_client_id, null)
 microsoft_entra_client_secret_plaintext = try(openai_config.value.microsoft_entra_client_secret_plaintext, null)
 microsoft_entra_tenant_id = try(openai_config.value.microsoft_entra_tenant_id, null)
 }
 }

 dynamic "anthropic_config" {
 for_each = external_model.value.anthropic_config != null ? [external_model.value.anthropic_config]: []
 content {
 anthropic_api_key_plaintext = try(anthropic_config.value.anthropic_api_key_plaintext, null)
 }
 }

 dynamic "databricks_model_serving_config" {
 for_each = external_model.value.databricks_model_serving_config != null ? [external_model.value.databricks_model_serving_config]: []
 content {
 databricks_workspace_url = databricks_model_serving_config.value.databricks_workspace_url
 databricks_api_token_plaintext = try(databricks_model_serving_config.value.databricks_api_token_plaintext, null)
 }
 }

 dynamic "custom_provider_config" {
 for_each = external_model.value.custom_provider_config != null ? [external_model.value.custom_provider_config]: []
 content {
 custom_provider_url = custom_provider_config.value.custom_provider_url

 dynamic "api_key_auth" {
 for_each = custom_provider_config.value.api_key_auth != null ? [custom_provider_config.value.api_key_auth]: []
 content {
 key = api_key_auth.value.key
 value_plaintext = try(api_key_auth.value.value_plaintext, null)
 }
 }

 dynamic "bearer_token_auth" {
 for_each = custom_provider_config.value.bearer_token_auth != null ? [custom_provider_config.value.bearer_token_auth]: []
 content {
 token_plaintext = try(bearer_token_auth.value.token_plaintext, null)
 }
 }
 }
 }
 }
 }
 }
 }

 # DEPRECATED legacy path ("Please use 'config.served_entities' instead of
 # 'config.served_models'") — rendered only when the caller explicitly populates
 # var.served_models; never the default/quick-start path.
 dynamic "served_models" {
 for_each = var.served_models
 content {
 model_name = served_models.value.model_name
 model_version = served_models.value.model_version
 workload_size = try(served_models.value.workload_size, null)
 workload_type = try(served_models.value.workload_type, null)
 scale_to_zero_enabled = try(served_models.value.scale_to_zero_enabled, null)
 burst_scaling_enabled = try(served_models.value.burst_scaling_enabled, null)
 min_provisioned_concurrency = try(served_models.value.min_provisioned_concurrency, null)
 max_provisioned_concurrency = try(served_models.value.max_provisioned_concurrency, null)
 min_provisioned_throughput = try(served_models.value.min_provisioned_throughput, null)
 max_provisioned_throughput = try(served_models.value.max_provisioned_throughput, null)
 provisioned_model_units = try(served_models.value.provisioned_model_units, null)
 environment_vars = try(served_models.value.environment_vars, null)
 instance_profile_arn = try(served_models.value.instance_profile_arn, null)
 }
 }

 dynamic "traffic_config" {
 for_each = var.traffic_config != null ? [var.traffic_config]: []
 content {
 dynamic "routes" {
 for_each = traffic_config.value.routes
 content {
 served_entity_name = try(routes.value.served_entity_name, null)
 served_model_name = try(routes.value.served_model_name, null)
 traffic_percentage = routes.value.traffic_percentage
 }
 }
 }
 }
 }
 }

 # AI Gateway — the CURRENT rate-limiting surface (ai_gateway.rate_limits). This module never
 # renders the sibling DEPRECATED top-level `rate_limits` block ("Please use AI Gateway to
 # manage rate limits") — see variables.tf and README Schema notes that bite.
 dynamic "ai_gateway" {
 for_each = var.ai_gateway != null ? [var.ai_gateway]: []
 content {
 dynamic "fallback_config" {
 for_each = ai_gateway.value.fallback_config != null ? [ai_gateway.value.fallback_config]: []
 content {
 enabled = fallback_config.value.enabled
 }
 }

 dynamic "guardrails" {
 for_each = ai_gateway.value.guardrails != null ? [ai_gateway.value.guardrails]: []
 content {
 dynamic "input" {
 for_each = guardrails.value.input != null ? [guardrails.value.input]: []
 content {
 safety = try(input.value.safety, null)

 dynamic "pii" {
 for_each = input.value.pii != null ? [input.value.pii]: []
 content {
 behavior = try(pii.value.behavior, null)
 }
 }
 }
 }

 dynamic "output" {
 for_each = guardrails.value.output != null ? [guardrails.value.output]: []
 content {
 safety = try(output.value.safety, null)

 dynamic "pii" {
 for_each = output.value.pii != null ? [output.value.pii]: []
 content {
 behavior = try(pii.value.behavior, null)
 }
 }
 }
 }
 }
 }

 dynamic "inference_table_config" {
 for_each = ai_gateway.value.inference_table_config != null ? [ai_gateway.value.inference_table_config]: []
 content {
 catalog_name = try(inference_table_config.value.catalog_name, null)
 schema_name = try(inference_table_config.value.schema_name, null)
 table_name_prefix = try(inference_table_config.value.table_name_prefix, null)
 enabled = try(inference_table_config.value.enabled, null)
 }
 }

 dynamic "rate_limits" {
 for_each = ai_gateway.value.rate_limits
 content {
 calls = try(rate_limits.value.calls, null)
 key = try(rate_limits.value.key, null)
 principal = try(rate_limits.value.principal, null)
 renewal_period = rate_limits.value.renewal_period
 tokens = try(rate_limits.value.tokens, null)
 }
 }

 dynamic "usage_tracking_config" {
 for_each = ai_gateway.value.usage_tracking_config != null ? [ai_gateway.value.usage_tracking_config]: []
 content {
 enabled = try(usage_tracking_config.value.enabled, null)
 }
 }
 }
 }

 dynamic "email_notifications" {
 for_each = var.email_notifications != null ? [var.email_notifications]: []
 content {
 on_update_success = try(email_notifications.value.on_update_success, null)
 on_update_failure = try(email_notifications.value.on_update_failure, null)
 }
 }

 # nesting_mode = "set" in the live schema — repeated `tags` blocks, not a map(string)
 # attribute. See variables.tf for why var.tags is a list(object({ key, value })).
 dynamic "tags" {
 for_each = var.tags
 content {
 key = tags.value.key
 value = try(tags.value.value, null)
 }
 }

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 }
 }

 # `provider_config` (workspace_id) is deliberately never exposed as a variable — workspace
 # targeting is this library's provider-block concern (this library's authentication model), not
 # a per-resource override a module call could use to silently contradict its own provider.
}
