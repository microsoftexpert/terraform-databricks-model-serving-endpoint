# 🧱 Databricks **Model Serving Endpoint** Terraform Module

> Provisions a Databricks Model Serving endpoint against the `databricks/databricks` provider
> `~> 1.117.0`. **Naming correction**: this module's initial design assumed the keystone resource
> `databricks_model_serving_endpoint` — that resource **does not exist** in the live pinned
> provider schema. This module targets the confirmed, current resource **`databricks_model_serving`**
> instead (verified via `terraform providers schema -json`, not a guess). Every `.tf` file, every
> example below, and every cross-reference in this README uses `databricks_model_serving`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/databricks%2Fdatabricks-~%3E1.117.0-FF3621)
![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-composite-8957E5)
![Resources](https://img.shields.io/badge/resources-1_keystone_%2B_9_nested_block_families-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-1B3139)

## 🧩 Overview

- 🧠 Creates one `databricks_model_serving` endpoint — a workspace-plane resource serving Unity
 Catalog registered models, Databricks foundation models, or third-party (`external_model`)
 providers behind a single invocation URL.
- 🧬 **Native-nested-block composite** (this library's module design pattern): served entities,
 served models (deprecated), traffic routing, and inference-table auto-capture are all rendered
 as `dynamic` blocks nested inside this resource's own `config` block — mirroring
 `terraform-databricks-job`'s `task`-block treatment. There is no separate `for_each` **resource**
 anywhere in this module.
- 🛡️ AI Gateway support (guardrails, rate limits, usage tracking, inference-table logging,
 fallback config) and a bounded, `sensitive`-flagged third-party credential surface for
 `external_model`-routed traffic.
- 💰 Optional `budget_policy_id` attribution to an account-level Databricks budget policy.
- 🌍 Workspace-plane only — the live schema has no `account_id`-shaped attribute.

> 💡 **Why it matters:** a reader who compares this module's folder name against its keystone
> resource will see `terraform-databricks-model-serving-endpoint` associated with
> `databricks_model_serving_endpoint` and reasonably wonder whether the module or the name is
> wrong. It's the name: that resource never existed in the live `~> 1.117.0` schema. This
> module (and its folder name, kept for naming continuity) target `databricks_model_serving`.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
flowchart LR
 BUDGET["terraform-databricks-budget-policy"]
 style BUDGET fill:#1B3139,color:#fff,stroke:#1B3139,stroke-width:1px

 THIS["terraform-databricks-model-serving-endpoint"]
 style THIS fill:#FF3621,color:#fff,stroke:#1B3139,stroke-width:1px

 MLFLOW["terraform-databricks-mlflow-experiment"]
 style MLFLOW fill:#F2F2F2,color:#1B3139,stroke:#CCCCCC,stroke-width:1px

 VECTORSEARCH["terraform-databricks-vector-search-endpoint"]
 style VECTORSEARCH fill:#F2F2F2,color:#1B3139,stroke:#CCCCCC,stroke-width:1px

 BUDGET -->|"policy_id becomes budget_policy_id"| THIS
 THIS -.->|"same ML domain (no Terraform ID edge)"| MLFLOW
 THIS -.->|"adjacent ML domain (no Terraform ID edge)"| VECTORSEARCH
```

`terraform-databricks-budget-policy` is the only sibling with a real Terraform ID edge into this
module — its `policy_id` output (that module's live schema has **no** `id` attribute at all;
`policy_id` is its actual identifier) feeds `var.budget_policy_id`. `terraform-databricks-mlflow-experiment`
and `terraform-databricks-vector-search-endpoint` are shown as same-/adjacent-domain siblings (ML
tracking and ML vector search, respectively) with no fabricated Consumes/Emits relationship — the
provider schema does not connect them to a serving endpoint by ID.

> ℹ️ As of this writing, `terraform-databricks-budget-policy` is not yet fully authored (no
> `.tf`/README yet). The end-to-end composition example in this
> README's Example Library is written against that module's already-confirmed, schema-verified
> `policy_id` output contract, not a verified cross-module `terraform plan`.

## 🧬 What this builds

```mermaid
flowchart TB
 subgraph INPUTS["var.*"]
 NAMEVARS["name / description / budget_policy_id / route_optimized"]
 SE["served_entities (map, preferred)"]
 SEEM["served_entities_external_models (sensitive map)"]
 SM["served_models (map, deprecated)"]
 TC["traffic_config"]
 ACC["auto_capture_config"]
 AG["ai_gateway"]
 EN["email_notifications"]
 TAGS["tags (list of key/value)"]
 TO["timeouts"]
 end

 KEYSTONE["databricks_model_serving.this"]
 style KEYSTONE fill:#1B3139,color:#fff,stroke:#1B3139,stroke-width:1px

 subgraph NESTED["native-nested dynamic blocks (NOT separate resources)"]
 CONFIG["config block"]
 SEBLOCK["dynamic served_entities + external_model"]
 SMBLOCK["dynamic served_models (deprecated)"]
 TCBLOCK["dynamic traffic_config.routes"]
 ACCBLOCK["dynamic auto_capture_config"]
 AGBLOCK["ai_gateway block (fallback_config / guardrails / rate_limits / usage_tracking_config)"]
 end
 style CONFIG fill:#1B3139,color:#fff,stroke:#1B3139,stroke-width:1px
 style SEBLOCK fill:#1B3139,color:#fff,stroke:#1B3139,stroke-width:1px
 style SMBLOCK fill:#1B3139,color:#fff,stroke:#1B3139,stroke-width:1px
 style TCBLOCK fill:#1B3139,color:#fff,stroke:#1B3139,stroke-width:1px
 style ACCBLOCK fill:#1B3139,color:#fff,stroke:#1B3139,stroke-width:1px
 style AGBLOCK fill:#1B3139,color:#fff,stroke:#1B3139,stroke-width:1px

 subgraph OUTPUTS["outputs"]
 ID["id"]
 SEPID["serving_endpoint_id"]
 URL["endpoint_url"]
 NAMEOUT["name"]
 end

 NAMEVARS --> KEYSTONE
 SE --> SEBLOCK
 SEEM -->|"joined by map key"| SEBLOCK
 SM --> SMBLOCK
 TC --> TCBLOCK
 ACC --> ACCBLOCK
 AG --> AGBLOCK
 KEYSTONE --> CONFIG
 CONFIG --> SEBLOCK
 CONFIG --> SMBLOCK
 CONFIG --> TCBLOCK
 CONFIG --> ACCBLOCK
 KEYSTONE --> AGBLOCK
 EN --> KEYSTONE
 TAGS --> KEYSTONE
 TO --> KEYSTONE

 KEYSTONE --> ID
 KEYSTONE --> SEPID
 KEYSTONE --> URL
 KEYSTONE --> NAMEOUT
```

**Resource inventory:** exactly one Terraform resource, `databricks_model_serving.this`. Every
other box in the diagram above is a `dynamic` block rendered *inside* that single resource, not an
independent resource address — there is no `databricks_served_entity`, `databricks_traffic_route`,
or similar child resource type in the live schema.

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `databricks/databricks` | `~> 1.117.0` |
| Provider block | None — the caller's root module configures `provider "databricks" {}` |
| `tags` | Supported by `databricks_model_serving` (`nesting_mode = "set"`, required `key`) — exposed as `var.tags` |
| `timeouts` | Supported, `create`/`update` only (no `delete`) — exposed as `var.timeouts` |

**Schema notes that bite:**

1. **`databricks_model_serving_endpoint` → `databricks_model_serving` (read this first).** The
 module's original design plan named this module's keystone resource
 `databricks_model_serving_endpoint`. That resource **does not exist** in the live
 `databricks/databricks ~> 1.117.0` schema (confirmed via `terraform providers schema -json`,
 snapshotted at `C:\tmp\databricks_schema\model_serving.json`). The correct, current, non-deprecated
 resource is **`databricks_model_serving`**. This is a fact verified against the machine-readable
 provider schema, not an assumption — re-verify against the live provider schema if a future
 provider version changes this again.
2. **`config.served_models` is deprecated**: "Please use 'config.served_entities' instead of
 'config.served_models'." This module's default/quick-start path uses `served_entities`;
 `served_models` is supported only as a documented legacy variant (`var.served_models`).
3. **The top-level `rate_limits` block is deprecated**: "Please use AI Gateway to manage rate
 limits." This module never renders that block — the only rate-limiting surface exposed is
 `var.ai_gateway.rate_limits`, which maps to the non-deprecated, AI-Gateway-scoped `rate_limits`
 nested *inside* `ai_gateway`.
4. **`ai_gateway.guardrails.input`/`output`'s `invalid_keywords`/`valid_topics` fields are
 deprecated** ("Please use 'pii' and 'safety' instead") — this module types and renders only the
 current `safety`/`pii.behavior` fields.
5. **`tags` is a `set` of `{key (required), value (optional)}` objects, not a `map(string)`.**
 Modeled as `var.tags = list(object({ key = string, value = optional(string) }))` to mirror the
 provider's own repeated-block shape precisely.
6. **`timeouts` supports only `create`/`update`** — no `delete` timeout exists on this resource's
 schema; this module does not offer one.
7. **`id` and `serving_endpoint_id` are two independent computed attributes**, not aliases —
 both are output.
8. **`provider_config.workspace_id`** is present in the live schema but deliberately not exposed
 as a variable — workspace targeting is this library's provider-block concern.
9. **`external_model` supports eight third-party provider configs; this module types four.** See
 Architecture Notes for the full typed-contract-vs-coverage rationale.

## 🔑 Required Databricks Permissions & Scopes

- Workspace-level: model-serving-endpoint creation entitlement. The provider schema itself does
 not encode a permission model — verify the exact entitlement/role name against current
 Databricks workspace-admin documentation at authoring/apply time.
- If `served_entities`/`served_models` references a Unity Catalog registered model: read access to
 the model's catalog/schema (`USE_CATALOG`, `USE_SCHEMA`) and permission to read the specific
 model version being served.
- If `budget_policy_id` is set: no additional grant beyond referencing an existing account-level
 budget policy by ID; the caller does not need account-admin rights to merely reference a policy
 ID from a workspace-plane resource.

## Databricks Prerequisites

- Workspace-level provider context (not account-level) — `databricks_model_serving` is a
 workspace-plane resource, confirmed by the absence of any `account_id`-shaped attribute in its
 schema (only `provider_config.workspace_id`, a framework workspace-targeting attribute).
- The Unity Catalog registered model referenced by `served_entities`/`served_models` must already
 exist with at least one registered version before this module's `apply` — Terraform cannot
 create model versions from within this module.
- If `budget_policy_id` is set, the referenced `terraform-databricks-budget-policy` policy must
 already exist at the account level.

## 📁 Module Structure

```
terraform-databricks-model-serving-endpoint/
├── providers.tf # required_providers only — no provider {} block
├── variables.tf # name, served_entities, served_entities_external_models, served_models,
│ # traffic_config, auto_capture_config, ai_gateway, email_notifications,
│ # tags, timeouts, budget_policy_id, route_optimized, description
├── main.tf # databricks_model_serving.this + every dynamic nested block
├── outputs.tf # id, serving_endpoint_id, endpoint_url, name
├── SCOPE.md # cross-module contract
├── README.md # this file
└── examples/
 └── basic/
 └── main.tf # smallest real, runnable call
```

## ⚙️ Quick Start

```hcl
module "fraud_model_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name        = "fraud-risk-scoring"
  description = "Serves the fraud-risk-scoring Unity Catalog model for real-time inference."

  served_entities = {
    primary = {
      entity_name    = "risk.models.fraud_scoring"
      entity_version = "3"
      workload_size  = "Small"
    }
  }
}
```

The caller's root module configures the provider and its authentication; this module accepts
neither.

## 🔌 Cross-Module Contract

**Consumes:**

| Input | Type | Source module |
|---|---|---|
| `budget_policy_id` | `optional(string)` | `terraform-databricks-budget-policy` output `policy_id` — that module's live schema has no `id` attribute at all; reference `.policy_id` explicitly, never a generic `.id`. |

**Emits:**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Model serving endpoint ID (`databricks_model_serving.this.id`) | Downstream permissions/monitoring tooling |
| `serving_endpoint_id` | Independent computed identifier, distinct from `id` | Client applications invoking the endpoint |
| `endpoint_url` | Computed invocation URL | Client applications invoking the endpoint |
| `name` | Echoes `var.name` | Convenience / cross-referencing |

## 📚 Example Library

<details><summary><strong>1 · Minimal single-entity endpoint</strong></summary>

```hcl
module "minimal_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "minimal-endpoint"

  served_entities = {
    primary = {
      entity_name    = "shared.models.baseline"
      entity_version = "1"
    }
  }
}
```

> ℹ️ `scale_to_zero_enabled` defaults to `true` — this endpoint releases provisioned compute when
> idle rather than holding it indefinitely.
</details>

<details><summary><strong>2 · Endpoint with a description and route optimization</strong></summary>

```hcl
module "optimized_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name            = "low-latency-scoring"
  description     = "Route-optimized endpoint for the low-latency scoring path."
  route_optimized = true

  served_entities = {
    primary = {
      entity_name    = "risk.models.low_latency_scoring"
      entity_version = "2"
      workload_size  = "Medium"
    }
  }
}
```

> ⚠️ Confirm the workspace's route-optimized-serving prerequisites before setting
> `route_optimized = true` — Databricks documents additional infrastructure requirements for this
> feature.
</details>

<details><summary><strong>3 · Always-warm entity (scale-to-zero disabled)</strong></summary>

```hcl
module "always_warm_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "always-warm-endpoint"

  served_entities = {
    primary = {
      entity_name           = "risk.models.fraud_scoring"
      entity_version        = "3"
      workload_size         = "Small"
      scale_to_zero_enabled = false
    }
  }
}
```

> 💡 This module's secure/cost default is `scale_to_zero_enabled = true`. Setting `false` here is
> a deliberate opt-out for a latency-sensitive workload that cannot tolerate a cold start.
</details>

<details><summary><strong>4 · Multi-entity endpoint with an explicit traffic split</strong></summary>

```hcl
module "ab_test_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "fraud-scoring-ab-test"

  served_entities = {
    champion = {
      entity_name    = "risk.models.fraud_scoring"
      entity_version = "3"
    }
    challenger = {
      entity_name    = "risk.models.fraud_scoring"
      entity_version = "4"
    }
  }

  traffic_config = {
    routes = [
      { served_entity_name = "risk.models.fraud_scoring", traffic_percentage = 80 },
      { served_entity_name = "risk.models.fraud_scoring", traffic_percentage = 20 },
    ]
  }
}
```

> ℹ️ `traffic_percentage` values across all routes must sum to exactly 100 — this module enforces
> that at plan time via a `validation {}` block on `var.traffic_config`.
</details>

<details><summary><strong>5 · Inference-table auto-capture (audit logging) enabled</strong></summary>

```hcl
module "audited_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "audited-scoring-endpoint"

  served_entities = {
    primary = {
      entity_name    = "risk.models.fraud_scoring"
      entity_version = "3"
    }
  }

  auto_capture_config = {
    catalog_name      = "risk"
    schema_name       = "inference_logs"
    table_name_prefix = "fraud_scoring"
  }
}
```

> 🔒 `enabled` defaults to `true` once `auto_capture_config` is supplied — a regulated FI naming a
> logging catalog/schema almost always wants capture active immediately, not silently disabled
> pending a second flag.
</details>

<details><summary><strong>6 · Email notifications on config update success/failure</strong></summary>

```hcl
module "notified_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "notified-endpoint"

  served_entities = {
    primary = {
      entity_name    = "risk.models.fraud_scoring"
      entity_version = "3"
    }
  }

  email_notifications = {
    on_update_success = ["ml-platform@financialpartners.com"]
    on_update_failure = ["ml-platform@financialpartners.com", "oncall@financialpartners.com"]
  }
}
```
</details>

<details><summary><strong>7 · AI Gateway with guardrails and usage tracking</strong></summary>

```hcl
module "guardrailed_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "guardrailed-endpoint"

  served_entities = {
    primary = {
      entity_name    = "shared.models.chat_assistant"
      entity_version = "1"
    }
  }

  ai_gateway = {
    guardrails = {
      input = {
        safety = true
        pii    = { behavior = "BLOCK" }
      }
      output = {
        safety = true
      }
    }
    usage_tracking_config = {}
  }
}
```

> 💡 `usage_tracking_config.enabled` defaults to `true` once the block is supplied — matching this
> module's "opting in should not silently no-op" secure-default pattern.
</details>

<details><summary><strong>8 · AI Gateway rate limits (the non-deprecated surface)</strong></summary>

```hcl
module "rate_limited_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "rate-limited-endpoint"

  served_entities = {
    primary = {
      entity_name    = "shared.models.chat_assistant"
      entity_version = "1"
    }
  }

  ai_gateway = {
    rate_limits = [
      {
        calls          = 100
        renewal_period = "minute"
      }
    ]
  }
}
```

> 🔒 This module never renders the deprecated TOP-LEVEL `rate_limits` block — only
> `ai_gateway.rate_limits`, per Databricks' own deprecation guidance.
</details>

<details><summary><strong>9 · AI Gateway inference-table logging + fallback config</strong></summary>

```hcl
module "gateway_logged_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "gateway-logged-endpoint"

  served_entities = {
    primary = {
      entity_name    = "shared.models.chat_assistant"
      entity_version = "1"
    }
  }

  ai_gateway = {
    inference_table_config = {
      catalog_name = "shared"
      schema_name  = "ai_gateway_logs"
    }
    fallback_config = {
      enabled = true
    }
  }
}
```
</details>

<details><summary><strong>10 · External model routing (OpenAI, via a secret-referenced key)</strong></summary>

```hcl
module "openai_proxy_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "openai-proxy-endpoint"

  served_entities = {
    gpt = {
      entity_name = "openai-gpt-proxy"
    }
  }

  served_entities_external_models = {
    gpt = {
      name     = "gpt-proxy"
      provider = "openai"
      task     = "llm/v1/chat"

      openai_config = {
        openai_api_key_plaintext = "{{secrets/shared-openai-scope/api-key}}"
      }
    }
  }
}
```

> 🔒 Prefer a Databricks secret reference string (as shown) over a literal plaintext key even
> though `openai_api_key_plaintext` is the field name — the secret's actual value still never
> passes through this module's own state as anything other than the reference string. The entire
> `served_entities_external_models` variable is marked `sensitive = true` regardless.
</details>

<details><summary><strong>11 · External model routing (Databricks-to-Databricks)</strong></summary>

```hcl
module "cross_workspace_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "cross-workspace-endpoint"

  served_entities = {
    remote = {
      entity_name = "remote-workspace-proxy"
    }
  }

  served_entities_external_models = {
    remote = {
      name     = "remote-proxy"
      provider = "databricks"
      task     = "llm/v1/chat"

      databricks_model_serving_config = {
        databricks_workspace_url       = "https://adb-1111111111111111.1.azuredatabricks.net"
        databricks_api_token_plaintext = "{{secrets/shared-cross-workspace-scope/token}}"
      }
    }
  }
}
```
</details>

<details><summary><strong>12 · External model routing via the generic custom_provider_config escape hatch</strong></summary>

```hcl
module "custom_provider_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "custom-provider-endpoint"

  served_entities = {
    custom = {
      entity_name = "internal-model-proxy"
    }
  }

  served_entities_external_models = {
    custom = {
      name     = "internal-proxy"
      provider = "custom"
      task     = "llm/v1/completions"

      custom_provider_config = {
        custom_provider_url = "https://internal-model-gateway.financialpartners.com/v1/completions"

        bearer_token_auth = {
          token_plaintext = "{{secrets/shared-internal-gateway-scope/token}}"
        }
      }
    }
  }
}
```

> ℹ️ `custom_provider_config` is this module's escape hatch for any HTTP-reachable model API not
> covered by the four explicitly-typed provider configs — see Architecture Notes for the full list
> of omitted providers (`ai21labs_config`, `amazon_bedrock_config`, `cohere_config`,
> `google_cloud_vertex_ai_config`, `palm_config`).
</details>

<details><summary><strong>13 · Legacy served_models path (deprecated, migration reference only)</strong></summary>

```hcl
module "legacy_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name = "not-yet-migrated-endpoint"

  served_models = {
    primary = {
      model_name    = "risk.models.fraud_scoring"
      model_version = "3"
    }
  }
}
```

> 🔒 `served_models` is deprecated in the live provider schema — use for endpoints not yet
> migrated to `served_entities` only. New endpoints should always use example 1's pattern instead.
</details>

<details><summary><strong>14 · Full tags + timeouts + budget policy attribution</strong></summary>

```hcl
module "fully_tagged_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name             = "fully-tagged-endpoint"
  budget_policy_id = "a1b2c3d4-e5f6-7890-abcd-ef1234567890"

  served_entities = {
    primary = {
      entity_name    = "risk.models.fraud_scoring"
      entity_version = "3"
    }
  }

  tags = [
    { key = "team", value = "risk-ml" },
    { key = "cost-center", value = "cc-4521" },
  ]

  timeouts = {
    create = "45m"
    update = "30m"
  }
}
```
</details>

<details><summary><strong>🏗️ 15 · End-to-end composition — budget policy → model serving endpoint</strong></summary>

```hcl
module "ml_budget_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-budget-policy.git?ref=v1.0.0"

  policy_name = "ml-serving-budget"

  custom_tags = [
    { key = "team", value = "risk-ml" },
  ]
}

module "fraud_model_endpoint" {
  source = "git::https://github.com/microsoftexpert/terraform-databricks-model-serving-endpoint.git?ref=v1.0.0"

  name             = "fraud-risk-scoring"
  description      = "Serves the fraud-risk-scoring Unity Catalog model for real-time inference."
  budget_policy_id = module.ml_budget_policy.policy_id

  served_entities = {
    primary = {
      entity_name    = "risk.models.fraud_scoring"
      entity_version = "3"
      workload_size  = "Small"
    }
  }

  auto_capture_config = {
    catalog_name = "risk"
    schema_name  = "inference_logs"
  }
}
```

> ℹ️ `terraform-databricks-budget-policy` is not yet fully authored at the time this README
> was written (no `.tf`/README yet) — this composition
> reflects that module's already-schema-verified `policy_id` output contract (its live schema has
> no `id` attribute at all), not yet a verified cross-module `terraform plan`. Note the reference
> is `.policy_id`, never `.id`.
</details>

## 📥 Inputs

| Variable | Type | Default | Notes |
|---|---|---|---|
| `name` | `string` | — (required) | Non-empty, unique within the workspace |
| `description` | `string` | `null` | Free text |
| `budget_policy_id` | `string` | `null` | From `terraform-databricks-budget-policy`'s `policy_id` |
| `route_optimized` | `bool` | `false` | Matches API default; performance opt-in |
| `served_entities` | `map(object({...}))` | `{}` | Preferred served-entity surface |
| `served_entities_external_models` | `map(object({...}))` | `{}` | **Sensitive.** Keyed same as `served_entities`; bounded to 4 of 8 provider configs |
| `served_models` | `map(object({...}))` | `{}` | Deprecated legacy path |
| `traffic_config` | `object({ routes = list(object({...})) })` | `null` | Routes must sum to 100% |
| `auto_capture_config` | `object({...})` | `null` | `enabled` defaults `true` once set |
| `email_notifications` | `object({...})` | `null` | On update success/failure |
| `ai_gateway` | `object({...})` | `null` | Fully types every documented AI Gateway sub-block |
| `tags` | `list(object({ key, value }))` | `[]` | Mirrors the schema's `set` shape |
| `timeouts` | `object({ create, update })` | `null` | No `delete` timeout in the schema |

<details><summary>Full variable declarations</summary>

```hcl
variable "name" {
 type = string
 # validation: non-empty
}

variable "description" {
 type = string
 default = null
}

variable "budget_policy_id" {
 type = string
 default = null
}

variable "route_optimized" {
 type = bool
 default = false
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
 # validation: every entity_name non-empty
}

variable "served_entities_external_models" {
 type = map(object({
 name = string
 provider = string
 task = string
 openai_config = optional(object({... }))
 anthropic_config = optional(object({... }))
 databricks_model_serving_config = optional(object({... }))
 custom_provider_config = optional(object({... }))
 }))
 default = {}
 sensitive = true
}

variable "served_models" {
 type = map(object({
 model_name = string
 model_version = string
 #...same sizing/scaling fields as served_entities
 }))
 default = {}
 # validation: model_name/model_version non-empty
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
 # validation: traffic_percentage values sum to 100
}

variable "auto_capture_config" {
 type = object({
 catalog_name = optional(string)
 schema_name = optional(string)
 table_name_prefix = optional(string)
 enabled = optional(bool, true)
 })
 default = null
}

variable "email_notifications" {
 type = object({
 on_update_success = optional(list(string), [])
 on_update_failure = optional(list(string), [])
 })
 default = null
}

variable "ai_gateway" {
 type = object({
 fallback_config = optional(object({ enabled = bool }))
 guardrails = optional(object({... }))
 inference_table_config = optional(object({... }))
 rate_limits = optional(list(object({... })), [])
 usage_tracking_config = optional(object({ enabled = optional(bool, true) }))
 })
 default = null
}

variable "tags" {
 type = list(object({ key = string, value = optional(string) }))
 default = []
}

variable "timeouts" {
 type = object({ create = optional(string), update = optional(string) })
 default = null
}
```

</details>

## 🧾 Outputs

| Output | Description | Sensitive? |
|---|---|---|
| `id` | Model serving endpoint ID | No |
| `serving_endpoint_id` | Independent computed identifier, distinct from `id` | No |
| `endpoint_url` | Computed invocation URL | No |
| `name` | Echoes `var.name` | No |

None of this module's outputs are marked `sensitive` — the credential-bearing input
(`served_entities_external_models`) is itself marked `sensitive = true` at the variable level, but
nothing computed from it is echoed back out.

## 🧠 Architecture Notes

- **Native-nested-block composite, not a for_each child resource.** `served_entities`,
 `served_models`, `traffic_config.routes`, and `auto_capture_config` are all `dynamic` blocks
 nested inside `databricks_model_serving.this`'s own `config` block — the provider has no
 separate resource type for any of them. This mirrors `terraform-databricks-job`'s `task`-block
 treatment exactly (this library's module design pattern).
- **`config` is rendered conditionally.** `main.tf` only emits a `config` block at all when the
 caller populated at least one of `served_entities`, `served_models`, `traffic_config`, or
 `auto_capture_config` — an empty `config {}` adds noise without value.
- **`served_entities_external_models` is a deliberately separate, wholly `sensitive = true`
 variable**, keyed by the same map key as `served_entities`, joined in `main.tf` via
 `lookup(var.served_entities_external_models, served_entities.key, null)`. Terraform cannot mark
 a single `object` attribute sensitive independently of its siblings — nesting `external_model`
 inside `served_entities` would have forced the ENTIRE `served_entities` map (including
 non-sensitive fields like `entity_name`, `workload_size`) to be masked in plan/apply output.
 This exact pattern — split the credential-bearing sub-object into its own `sensitive = true`
 variable — already exists in this library's `terraform-databricks-storage-credential` module (its
 Azure/Cloudflare/GCP cloud-identity blocks); this module follows that precedent rather than
 inventing a new one.
- **`external_model` typed-contract-vs-coverage tradeoff.** The live schema's `external_model`
 block supports eight third-party provider configs (`ai21labs_config`, `amazon_bedrock_config`,
 `anthropic_config`, `cohere_config`, `custom_provider_config`,
 `databricks_model_serving_config`, `google_cloud_vertex_ai_config`, `openai_config`,
 `palm_config`). Fully typing all eight would make this module disproportionately large relative
 to the rest of this library, so — mirroring `terraform-databricks-cluster`'s bounded `spark_conf`
 escape hatch rather than a fully-typed Spark configuration surface — this module types
 `openai_config`, `anthropic_config`, `databricks_model_serving_config`, and
 `custom_provider_config` (a generic HTTP-reachable-API escape hatch), and omits
 `ai21labs_config`, `amazon_bedrock_config`, `cohere_config`, `google_cloud_vertex_ai_config`, and
 `palm_config`. A caller needing an omitted provider must fork this module or wait for a future
 minor version.
- **`ai_gateway` is fully typed, not bounded**, because its live-schema surface is small enough
 that no coverage tradeoff was needed — every documented sub-block (`fallback_config`,
 `guardrails` current fields, `inference_table_config`, `rate_limits`, `usage_tracking_config`)
 is represented.
- **The deprecated top-level `rate_limits` block is never rendered.** Only
 `ai_gateway.rate_limits` (the current, non-deprecated surface) is exposed, per the provider's own
 deprecation guidance ("Please use AI Gateway to manage rate limits").
- **`tags` mirrors the schema's `set`-of-objects shape**, not a `map(string)` — the provider
 requires a `key` per entry and treats `value` as optional, and models the whole thing as a
 repeated block rather than an attribute.
- **`for_each` over keyed maps is used for every `dynamic` block**, keyed by the caller's own
 stable identifier (never the API-facing `entity_name`/`model_name` directly), so removing one
 entry from the middle of a map does not disturb any other entry's rendered block — the same
 discipline this library applies to genuine `for_each` **resources** elsewhere, applied here at
 the `dynamic`-block level as this library's house convention.
- **`provider_config.workspace_id` is deliberately unexposed** — workspace targeting is this
 library's provider-block concern (this library's authentication model), not a per-resource override
 a module call could use to silently contradict its own provider.

## 🧱 Design Principles

| Concern | Secure default | Opt-out (caller must set explicitly) |
|---|---|---|
| Served-entity/served-model compute scale-to-zero | `scale_to_zero_enabled` defaults to `true` on every `served_entities`/`served_models` entry | Set `scale_to_zero_enabled = false` per entry to keep it always warm |
| Inference-table logging (`auto_capture_config.enabled`) | Defaults to `true` once `auto_capture_config` is supplied | Set `enabled = false` explicitly to declare the catalog/schema without activating capture |
| AI Gateway inference-table logging (`ai_gateway.inference_table_config.enabled`) | Defaults to `true` once the block is supplied | Set `enabled = false` explicitly |
| AI Gateway usage tracking (`ai_gateway.usage_tracking_config.enabled`) | Defaults to `true` once the block is supplied | Set `enabled = false` explicitly |
| Third-party model credentials | Entire `served_entities_external_models` variable is `sensitive = true` | N/A — not a toggle; a structural consequence of the credential leaf fields it contains |

## 🚀 Runbook

```powershell
cd terraform-databricks-model-serving-endpoint
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin consumers to an immutable tag — `?ref=v1.0.0` — never a branch. This module is plan-only; a
human applies from CI after review.

## 🧪 Testing

`terraform validate` / `terraform fmt -check` catch: missing required arguments, the `name`
non-empty validation, the `served_entities`/`served_models` non-empty-string validations, the
`traffic_config.routes` sum-to-100 validation, and any malformed nested `dynamic` block structure.
They do **not** catch: whether the applying identity actually holds model-serving-endpoint creation
entitlement, whether a referenced Unity Catalog model/version actually exists, whether an
`external_model` credential is valid against the third-party provider's own API, or whether a
referenced `budget_policy_id` actually exists at the account level. Those require an actual
`plan`/`apply` against a live workspace, out of scope for this authoring process.

## 💬 Example Output

```
$ terraform output
endpoint_url = "https://adb-1234567890123456.7.azuredatabricks.net/serving-endpoints/fraud-risk-scoring/invocations"
id = "fraud-risk-scoring"
name = "fraud-risk-scoring"
serving_endpoint_id = "a1b2c3d4e5f6789012345678"
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `terraform validate` fails referencing `databricks_model_serving_endpoint` in a hand-edited copy of this module | Someone reverted to this module's originally planned (non-existent) resource name | Use `databricks_model_serving` — see Schema notes that bite #1 |
| `terraform validate` fails on `traffic_config` | Route `traffic_percentage` values don't sum to exactly 100 | Adjust routes so the full set sums to 100 |
| `terraform validate` fails on a `served_entities`/`served_models` entry | `entity_name` (or `model_name`/`model_version`) is an empty string | Supply a non-empty Unity Catalog model name/version |
| Apply fails with a permissions error on `budget_policy_id` | The referenced account-level budget policy doesn't exist, or was deleted after this module's `plan` | Confirm the policy exists via `terraform-databricks-budget-policy` before applying |
| Apply fails on an `external_model` entry | Third-party API credential invalid, or the served entity's key in `served_entities_external_models` doesn't match a key in `served_entities` | Verify the credential and that both maps use the SAME key for the same served entity |
| A caller's plan silently omits AI Gateway rate limiting | Caller set the deprecated top-level `rate_limits` in a fork of this module instead of `ai_gateway.rate_limits` | This module never exposes the deprecated top-level block by design — use `var.ai_gateway.rate_limits` |
| Terraform state shows `served_entities_external_models` fully redacted, including `provider`/`task` | Expected — the entire variable is `sensitive = true` because some of its leaf fields are credentials, and Terraform cannot mask individual attributes | Not a bug; see Architecture Notes for the `terraform-databricks-storage-credential` precedent |

## 🔗 Related Docs

- [`databricks_model_serving` provider resource](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/model_serving)
- `terraform-databricks-budget-policy` (upstream, `policy_id` source for `budget_policy_id`)
- `terraform-databricks-mlflow-experiment`, `terraform-databricks-vector-search-endpoint` (same-/adjacent-domain siblings, no Terraform ID edge)
- `terraform-databricks-job` (sibling native-nested-block composite, structural precedent)
- `terraform-databricks-storage-credential` (precedent for splitting a credential-bearing sub-object into its own `sensitive = true` variable)
- This module's `SCOPE.md`

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
