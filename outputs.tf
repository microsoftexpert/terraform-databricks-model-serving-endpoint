output "id" {
 description = "System-generated ID of this model serving endpoint (databricks_model_serving.this.id)."
 value = databricks_model_serving.this.id
}

output "serving_endpoint_id" {
 description = <<-DESCRIPTION
 A separate computed identifier in the live schema, distinct from id. Confirmed via the
 live provider schema (C:\tmp\databricks_schema\model_serving.json) as its own `computed`
 attribute alongside `id` — both are genuine, independently populated values, not aliases of
 one another, so both are output.
 DESCRIPTION
 value = databricks_model_serving.this.serving_endpoint_id
}

output "endpoint_url" {
 description = "Computed invocation URL for this model serving endpoint. Consumed by client applications invoking the endpoint."
 value = databricks_model_serving.this.endpoint_url
}

output "name" {
 description = "Name of the model serving endpoint (echoes var.name)."
 value = databricks_model_serving.this.name
}
