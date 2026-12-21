# Settings for the dev environment.
# To change the database: edit this file on a branch, open a PR, read the plan
# comment, merge, then approve the "dev" environment to apply.
#
# Changes that RESTART the instance: tier, most database_flags, activation_policy.
# Changes that REPLACE the instance (data lost): name, disk_type, region, edition downgrade paths.

project_id  = "mysqlproject-501213"
region      = "europe-west1"
environment = "dev"

# On/off switch. false: Terraform DESTROYS mysql-dev and its data (Ansible can
# recreate appdb and its users afterwards). true: Terraform creates it again.
# For a pause that keeps the data, leave this true and set
# activation_policy = "NEVER" instead (you still pay for the disk).
mysql_enabled = false

mysql = {
  name             = "mysql-dev"
  database_version = "MYSQL_8_4"
  edition          = "ENTERPRISE"

  # Shared core, 0.6 GB RAM (~9-14 USD/month). Was db-custom-2-7680
  # (2 vCPU, 7.5 GB, ~99 USD/month). Zonal, 10 GB HDD, no autoresize.
  tier              = "db-custom-1-3840" # 1 vCPU, 3.75 GB: performance_schema needs >= 3 GB (POC only, ~50 USD/month)
  availability_type = "ZONAL"
  disk_type         = "PD_HDD"
  disk_size_gb      = 10
  disk_autoresize   = false

  # Set to "NEVER" to stop the instance when you're not using it.
  activation_policy = "ALWAYS"

  deletion_protection = false # training only

  backup_enabled     = true
  backup_start_time  = "02:00" # UTC
  retained_backups   = 7
  binary_log_enabled = false

  maintenance_day          = 7 # Sunday
  maintenance_hour         = 3 # UTC
  maintenance_update_track = "stable"

  query_insights_enabled = false

  database_flags = { performance_schema = "on" } # srv-mon monitoring reads performance_schema

  databases  = ["training"]
  admin_user = "dbadmin"
}

# --- Azure SQL Database (free offer) -------------------------------------------
# Cost: 0. Free offer = 100,000 vCore-seconds, 32 GB data, 32 GB backup per
# month. With AutoPause it pauses when the allowance is used up and is never
# billed. Needs the one-time setup in bootstrap/azure/README.md first.
# false: Terraform DESTROYS the server, the database and its data.
azure_sql_enabled = true

azure_sql = {
  name           = "sql-infra-dev" # random suffix added: sql-infra-dev-xxxxxx
  resource_group = "rg-infra-dev"  # created by bootstrap/azure/setup-github-oidc.sh
  location       = "francecentral" # SQL provisioning is restricted for this subscription in northeurope/westeurope; all free databases share one region
  database_name  = "sqldb-dev"
  admin_user     = "sqladmin"

  max_size_gb                    = 32          # free offer limit
  auto_pause_delay_minutes       = 60          # pause after 1 h idle
  free_limit_exhaustion_behavior = "AutoPause" # never bill; "BillOverUsage" keeps it running

  # Firewall: name = public IPv4. Empty = no one can connect.
  allowed_ips = {}
}
