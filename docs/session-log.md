# Session log

One entry per working session, newest first. Written by Claude Code or by Leo
at the end of a session; read in claude.ai to update the project plan's
progress log. Keep each entry short.

Template:

```
## YYYY-MM-DD — Phase N — <one-line summary>
- Done: ...
- PRs: #n <title> (merged / open)
- Plan result: e.g. 0 to add, 1 to change, 0 to destroy
- Cost impact: none / +X USD/month
- Open: ...
```

---

## 2026-12-22 — Azure SQL — monitored from srv-mon, on demand

- Done: the srv-mon collectors watch `sqldb-dev` as a contained read-only user
  `svc_mon` (VIEW DATABASE STATE), created by Leo with a laptop script that reads
  the admin password from Secret Manager. Monitoring is off by default because
  polling keeps a serverless database awake: `sudo mon-pack azuresql on` on
  srv-mon turns it on, and it switches itself off after `PAUSE_AFTER_HOURS`
  (set to 10 minutes). The console shows the database grey as PAUSED while off.
  First full cycle ran 2026-12-22: wake-up retry (error 40613, ~1 min), data
  collected, automatic switch-off after 10 minutes.
- PRs (other repos): srv-mon-collectors #12–#15, srv-mon-web #12–#13 (merged).
- Plan result: no changes (docs only).
- Cost impact: none; each 10-minute check uses ~70 minutes of the free
  allowance (the database stays awake for its 60-minute auto-pause delay).
- Open: none in this repo.

## 2026-12-21 — Azure SQL — deployed in francecentral

- Done: after the OIDC fix (#19) the apply reached Azure, then failed with
  `ProvisioningDisabled`: this subscription can't create SQL servers in
  northeurope, westeurope, germanywestcentral or switzerlandnorth. Moved the
  database to francecentral (#20; the resource group stays in northeurope).
  The failed create kept its server name reserved in northeurope (409
  `InvalidResourceLocation`), so the name's random suffix now changes with the
  region (#21). Apply succeeded: server `sql-infra-dev-888622`, database
  `sqldb-dev`, admin password in Secret Manager `sql-infra-dev-sqladmin-password`.
- By hand, outside Terraform: a firewall rule for Leo's home IP (portal;
  kept out of `dev.tfvars` because the repo is public).
- PRs: #19 OIDC subject fix, #20 francecentral, #21 server name per region (merged).
- Plan result: #21 apply: server + database added.
- Cost impact: none (free offer, AutoPause when the monthly allowance is used).
- Open: none. The reserved name `sql-infra-dev-e5d16c` in northeurope needs no action.

## 2026-12-21 — Azure SQL — apply failed at Azure sign-in

- Done: PR #18 apply created the random values and the GCP secret, then failed
  on the server: `AADSTS700213`, no federated credential for subject
  `repo:leobrule@80791206/infrastructure@1457696611:environment:dev`. The repo
  uses GitHub's immutable OIDC subjects; the bootstrap script used the plain format.
  The PR plan never noticed: planning a create doesn't call Azure.
- Fix: script now uses the immutable prefix and recreates credentials whose
  subject differs. Rerun it in Cloud Shell, then rerun the failed apply.
- Open: rerun apply (expected: server + database, 2 to add). Done, see above.

## 2026-12-18 — Azure SQL — free-offer database added (off)

- Done: module `azure-sql-free` (azapi: server, free-offer serverless database,
  firewall rules, admin password in GCP Secret Manager), wired into `envs/dev`
  behind `azure_sql_enabled = false`; Azure OIDC env vars in the three workflows;
  `bootstrap/azure` Cloud Shell script for the resource group, Entra app,
  federated credentials and RG-scoped Contributor.
- Why azapi: azurerm 5.16 has no free-offer setting; the ARM API has
  `useFreeLimit` and `freeLimitExhaustionBehavior` (2023-08-01).
- PRs: `dev: add Azure SQL Database (free offer), off by default` (open).
- Plan result: no changes (switch off; no Azure credentials needed).
- Cost impact: none now; 0 when on (free offer with AutoPause).
- Open: run `bootstrap/azure`, set the GitHub variables, then a PR with
  `azure_sql_enabled = true`.

## 2026-11-27 — Phase 5 — mysql-dev turned off again

- Done: `mysql_enabled = false` in `dev.tfvars` to destroy `mysql-dev` (Leo's request).
- PRs: `dev: turn mysql-dev off` (open).
- Plan result: expected 0 to add, 0 to change, 9 to destroy (as in PR #8).
- Cost impact: -9-14 USD/month (`db-f1-micro`); nothing billed while off.
- Data: the instance, its databases and its automated backups are deleted.
- Open: Cloud SQL Auth Proxy connection check still not done; needs the
  instance on. Ansible playbook from srv-iac after the next turn-on.

## 2026-11-26 — Phase 5 — mysql-dev turned back on

- Done: PR #8 merged and applied (9 destroyed, no instances left). Then
  `mysql_enabled = true` in `dev.tfvars` to deploy `mysql-dev` again.
- PRs: #8 `dev: turn mysql-dev off` (merged); `dev: turn mysql-dev on` (open).
- Plan result: 9 to add, 0 to change, 0 to destroy.
- Cost impact: +9–14 USD/month (`db-f1-micro`) while on.
- Risk: the name `mysql-dev` was deleted on 2026-11-25 18:29 UTC; Cloud SQL
  may block reusing it for up to a week. If the apply fails on the name,
  wait and rerun `terraform-apply` (the 2026-11-21 → 11-25 reuse worked).
- Open: run the Ansible playbook from srv-iac once the instance is up.

## 2026-11-25 (later) — Phase 5 — mysql-dev turned off with the switch

- Done: PR #7 merged and applied (9 added, `mysql-dev` RUNNABLE, MySQL 8.4,
  databases: `training` only). Then `mysql_enabled = false` in `dev.tfvars`
  to turn it off again. The Ansible playbook was not run on this instance
  (no `appdb` yet, no appdb secrets in Secret Manager).
- PRs: #7 `dev: add mysql_enabled on/off switch` (merged);
  `dev: turn mysql-dev off` (open).
- Plan result: 0 to add, 0 to change, 9 to destroy (instance, `dbadmin`,
  `training`, 2 secrets, 2 versions, 2 random_password). Nothing replaced.
- Cost impact: −9–14 USD/month (back to about 0).
- Open: turning it back on within about a week may fail on the reused name
  `mysql-dev`. Ansible run against Cloud SQL still to do. Learned: the
  pipeline never runs Ansible; Terraform owns `training`, Ansible owns `appdb`.

## 2026-11-25 — Phases 4–5 — mysql_enabled on/off switch

- Done: `mysql_enabled` variable in `envs/dev` (default `true`); the module
  call has `count = var.mysql_enabled ? 1 : 0`, a `moved` block
  (`module.mysql` → `module.mysql[0]`) so a running instance is kept, and
  outputs use `one(module.mysql[*].…)` (null when off). Set `true` in
  `dev.tfvars`, so merging recreates `mysql-dev`. Runbook updated (switch is
  now the usual on/off; manual workflows kept for emergencies).
- PRs: #6 `ansible: create appdb with admin and read-write users` merged by
  Leo; `dev: add mysql_enabled on/off switch` (open).
- Plan result: 9 to add, 0 to change, 0 to destroy (instance absent since
  the 2026-11-21 destroy).
- Cost impact: `db-f1-micro` ≈ 9–14 USD/month while on; turn off after sessions.
- Risk: Cloud SQL blocks reusing a deleted instance name for up to a week
  (last destroy 2026-11-21 23:40 UTC). If the apply fails on the name, wait
  and rerun `terraform-apply`.
- Open: after the apply, run the Ansible playbook from srv-iac (Auth Proxy check).

## 2026-11-23 — Phase 6 — first Ansible playbook: appdb and its users

- Done: `ansible/` scaffold (ansible.cfg, inventory for `mysql-dev`, role
  `mysql_app_db`, playbook `mysql-app-db.yml`, README). Creates database
  `appdb`, user `appdb_admin` (ALL on `appdb.*`) and `appdb_rw` (DML on
  `appdb.*`); passwords generated once and stored in Secret Manager
  (`mysql-dev-appdb_admin-password`, `mysql-dev-appdb_rw-password`).
  Uses the `ansible.mysql` collection (`community.mysql` is deprecated).
- Tested in a sandbox against MySQL 8.0 with a stand-in for gcloud: dry run,
  first run (changed=4), rerun (changed=0), grants checked, `appdb_rw` can't
  CREATE TABLE, `appdb_admin` can. ansible-lint: production profile passes.
  Not yet run against Cloud SQL.
- PRs: `ansible: create appdb with admin and read-write users` (open).
- Plan result: no Terraform change (0/0/0 expected).
- Cost impact: none; 2 Secret Manager secrets (well under 0.01 USD/month).
- Open: deploy `mysql-dev`, start the Auth Proxy on srv-iac, run the playbook
  (also closes the Auth Proxy check). `mysql_enabled` switch still to do.

## 2026-11-21 — Phase 5 — dev tier back to db-f1-micro

- Done: PR #2 merged (no apply: `terraform-apply` only runs on `terraform/**`).
  `dev.tfvars` tier `db-custom-2-7680` → `db-f1-micro`.
- PRs: #3 `dev: set mysql-dev tier to db-f1-micro` — merged and applied.
- Plan result: 9 to add, 0 to change, 0 to destroy (`mysql-dev` recreated at
  `db-f1-micro`).
- Issue: the apply ran **without waiting for approval**: the `dev` environment
  had no protection rules (required reviewer missing). Fixed: Leo set as
  required reviewer on `dev` (self-review allowed; admin bypass and
  any-branch deploy left as they were).
- Then: `terraform-destroy` run (approved by Leo through the restored gate);
  `gcloud sql instances list` shows 0 instances.
- Cost impact: a few cents (instance up ~15 min); now none.
- Open: consider turning off admin bypass on `dev` and limiting deploys to
  `main`; Phase 6 (Ansible) postponed.

## 2026-11-21 — Phase 3 — bootstrap state migrated to GCS

- Done: backed up `bootstrap/terraform.tfstate` to
  `Downloads\bootstrap-terraform.tfstate.2026-11-21.bak`; ran
  `terraform init -migrate-state` in `bootstrap/`. State is now at
  `gs://mysqlproject-501213-tfstate/bootstrap/default.tfstate` (16 resources).
  `terraform plan` in bootstrap: No changes. Old local `terraform.tfstate*`
  moved to Downloads (`bootstrap-terraform.tfstate*`).
- PRs: #2 `bootstrap: store state in GCS (prefix bootstrap)` — merged
  (also adds `CLAUDE.md`, this log, `docs/runbook-powershell.md`).
- Plan result: bootstrap 0/0/0; pipeline plan for `envs/dev` see PR comment.
- Cost impact: none (one small object in the existing bucket).
- Open: delete the Downloads backups once comfortable.

## 2026-11-21 — Phase 3 — main protected, docs for Claude Code

- Done: ruleset `protect-main` created (PR required, `terraform-plan` check required,
  no force push, no deletion, no bypass). Added `CLAUDE.md`, this log and
  `docs/runbook-powershell.md`. `bootstrap/versions.tf` now has the GCS backend
  (prefix `bootstrap`); migration script prepared in Downloads.
- Open: run `terraform init -migrate-state` for bootstrap and merge its PR;
  Phase 6 (Ansible) postponed.

## 2026-11-14 to 2026-11-21 — Phases 4–5 — first deploy and PR flow proven

- Done: bootstrap applied from the laptop; repo variables `GCP_WIF_PROVIDER`,
  `GCP_SA_EMAIL` set; `dev` environment with Leo as required reviewer.
- PRs: #1 `dev: scale mysql-dev to 2 vCPU (db-custom-2-7680)` — merged and applied.
  Same PR fixed the tflint install step (install script URL returned 404).
- Then: `mysql-dev` destroyed to stop costs. Bootstrap kept.

## 2026-11-13 to 2026-11-14 — Phases 2–3 — repo created

- Done: wrote bootstrap, `cloudsql-mysql` module, `envs/dev`, plan/apply/destroy
  workflows; `gh repo create leobrule/infrastructure --public --source . --push`.
- Issue: Windows application control blocked the Google provider exe; fixed on the laptop.
