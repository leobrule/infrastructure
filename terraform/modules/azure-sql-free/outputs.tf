output "server_name" {
  value = azapi_resource.server.name
}

output "server_fqdn" {
  description = "Host to connect to, port 1433, TLS required."
  value       = azapi_resource.server.output.properties.fullyQualifiedDomainName
}

output "database_name" {
  value = azapi_resource.database.name
}

output "admin_user" {
  value = var.admin_user
}

output "admin_password_secret" {
  description = "GCP Secret Manager secret holding the admin password."
  value       = google_secret_manager_secret.admin.secret_id
}
