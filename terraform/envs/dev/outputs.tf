# Outputs are null while mysql_enabled = false.
output "mysql_instance_name" {
  value = one(module.mysql[*].instance_name)
}

output "mysql_connection_name" {
  value = one(module.mysql[*].connection_name)
}

output "mysql_public_ip" {
  value = one(module.mysql[*].public_ip)
}

output "mysql_admin_user" {
  value = one(module.mysql[*].admin_user)
}

output "mysql_admin_password_secret" {
  value = one(module.mysql[*].admin_password_secret)
}

output "mysql_root_password_secret" {
  value = one(module.mysql[*].root_password_secret)
}

# Outputs are null while azure_sql_enabled = false.
output "azure_sql_server_fqdn" {
  value = one(module.azure_sql[*].server_fqdn)
}

output "azure_sql_database_name" {
  value = one(module.azure_sql[*].database_name)
}

output "azure_sql_admin_user" {
  value = one(module.azure_sql[*].admin_user)
}

output "azure_sql_admin_password_secret" {
  value = one(module.azure_sql[*].admin_password_secret)
}
