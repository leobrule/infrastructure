# Azure bootstrap (one time)

The Azure side of the pipeline: what `bootstrap/` does for GCP, done with the
Azure CLI because it only needs a handful of resources and no state.

| What | Name | Why |
| --- | --- | --- |
| Resource group | `rg-infra-dev` (North Europe) | The only place the pipeline can create things |
| Entra app + service principal | `github-infrastructure-deployer` | Identity of GitHub Actions in Azure |
| Federated credential | `github-pr` → `repo:leobrule@80791206/infrastructure@1457696611:pull_request` | `terraform-plan` on PRs, no secret |
| Federated credential | `github-env-dev` → `repo:leobrule@80791206/infrastructure@1457696611:environment:dev` | `terraform-apply` / `terraform-destroy` after approval |

The subjects use GitHub's **immutable** format (`owner@id/repo@id`), which this
repo's OIDC tokens carry. A plain `repo:leobrule/infrastructure:...` subject is
refused with `AADSTS700213`. Check the format with
`gh api repos/leobrule/infrastructure/actions/oidc/customization/sub`.
GCP is not affected: its WIF provider matches on `assertion.repository`.
| Role | Contributor on `rg-infra-dev` only | Not on the subscription |
| Resource provider | `Microsoft.Sql` registered | The scoped role can't register it |

## Steps

1. Open **Azure Cloud Shell** (Bash) at <https://shell.azure.com>, signed in as
   an owner of the subscription, and upload `setup-github-oidc.sh` (or paste it).
2. Run it: `bash setup-github-oidc.sh`
   (another subscription: `SUBSCRIPTION_ID=<id> bash setup-github-oidc.sh`).
3. Run the three `gh variable set` lines it prints, on the laptop.
4. Open a PR setting `azure_sql_enabled = true` in `terraform/envs/dev/dev.tfvars`.

Nothing here costs money. The database itself (free offer) is managed by
Terraform in `terraform/modules/azure-sql-free`.

## Remove

```bash
az group delete --name rg-infra-dev            # after azure_sql_enabled = false is applied
az ad app delete --id <AZURE_CLIENT_ID>        # also removes the service principal and credentials
```
