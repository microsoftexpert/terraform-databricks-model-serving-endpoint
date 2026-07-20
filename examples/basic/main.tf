terraform {
 required_version = ">= 1.12.0"

 required_providers {
 databricks = {
 source = "databricks/databricks"
 version = "~> 1.117.0"
 }
 }
}

# Example root module — a real caller configures this provider block against a real
# WORKSPACE-plane host and credential; this stub exists only so this example validates
# standalone. databricks_model_serving is a workspace-plane resource (no account_id-shaped
# attribute in its live schema) — never point this at an accounts.*.databricks.net host.
provider "databricks" {
 host = "https://adb-0000000000000000.0.azuredatabricks.net"
}

module "fraud_model_endpoint" {
 source = "../../"

 name = "fraud-risk-scoring"
 description = "Serves the fraud-risk-scoring Unity Catalog model for real-time inference."

 served_entities = {
 primary = {
 entity_name = "risk.models.fraud_scoring"
 entity_version = "3"
 workload_size = "Small"
 }
 }
}
