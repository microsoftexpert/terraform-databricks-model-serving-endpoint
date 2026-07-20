terraform {
 required_version = ">= 1.12.0"

 required_providers {
 databricks = {
 source = "databricks/databricks"
 version = "~> 1.117.0"
 }
 }
}

# No provider "databricks" {} block here by design (this library's authentication model). The
# caller's root module configures the provider (workspace host + auth) and passes it in
# implicitly, or explicitly via a `providers = { databricks = databricks.workspace }` map when
# the caller manages multiple workspaces. This module targets the workspace plane exclusively —
# databricks_model_serving has no account_id-shaped attribute in its live schema.
