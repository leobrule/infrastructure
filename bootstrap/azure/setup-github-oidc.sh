#!/usr/bin/env bash
# One-time Azure setup for the pipeline (the Azure twin of bootstrap/ on GCP).
# Run it in Azure Cloud Shell (Bash), signed in as an owner of the subscription.
# Safe to re-run: every step checks before creating.
#
# It creates:
#   - resource group rg-infra-dev (the only place the pipeline can touch)
#   - an Entra app registration + service principal for GitHub Actions
#   - two federated credentials (no client secret): PRs (plan) and the dev
#     environment (apply/destroy)
#   - Contributor for that service principal on the resource group only
# and prints the three values to store as GitHub repository variables.
set -euo pipefail

REPO="${REPO:-leobrule/infrastructure}"
RG="${RG:-rg-infra-dev}"
LOCATION="${LOCATION:-northeurope}"
APP_NAME="${APP_NAME:-github-infrastructure-deployer}"
SUBSCRIPTION_ID="${SUBSCRIPTION_ID:-$(az account show --query id -o tsv)}"
# Start of the "sub" claim in GitHub's OIDC tokens. This repo uses GitHub's
# immutable subject format (owner@id/repo@id), not plain "repo:owner/repo".
# Check it with: gh api repos/leobrule/infrastructure/actions/oidc/customization/sub
SUB_PREFIX="${SUB_PREFIX:-repo:leobrule@80791206/infrastructure@1457696611}"

az account set --subscription "$SUBSCRIPTION_ID"
TENANT_ID="$(az account show --query tenantId -o tsv)"
echo "Subscription: $(az account show --query name -o tsv) ($SUBSCRIPTION_ID)"

# Terraform runs with a role scoped to one resource group, so it can't
# register resource providers itself.
az provider register --namespace Microsoft.Sql --wait

az group create --name "$RG" --location "$LOCATION" \
  --tags managed_by=bootstrap repo=infrastructure -o none
RG_ID="$(az group show --name "$RG" --query id -o tsv)"

APP_ID="$(az ad app list --display-name "$APP_NAME" --query '[0].appId' -o tsv)"
if [ -z "$APP_ID" ]; then
  APP_ID="$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)"
fi
SP_ID="$(az ad sp list --filter "appId eq '$APP_ID'" --query '[0].id' -o tsv)"
if [ -z "$SP_ID" ]; then
  SP_ID="$(az ad sp create --id "$APP_ID" --query id -o tsv)"
fi

add_fic() { # name subject description (recreated if the subject differs)
  current="$(az ad app federated-credential list --id "$APP_ID" --query "[?name=='$1'].subject" -o tsv)"
  if [ -n "$current" ] && [ "$current" != "$2" ]; then
    az ad app federated-credential delete --id "$APP_ID" --federated-credential-id "$1"
    current=""
  fi
  if [ -z "$current" ]; then
    az ad app federated-credential create --id "$APP_ID" -o none --parameters "{
      \"name\": \"$1\",
      \"issuer\": \"https://token.actions.githubusercontent.com\",
      \"subject\": \"$2\",
      \"description\": \"$3\",
      \"audiences\": [\"api://AzureADTokenExchange\"]
    }"
  fi
}
add_fic github-pr      "$SUB_PREFIX:pull_request"    "terraform-plan on pull requests"
add_fic github-env-dev "$SUB_PREFIX:environment:dev" "terraform-apply / terraform-destroy (dev environment)"

if [ -z "$(az role assignment list --assignee "$SP_ID" --scope "$RG_ID" --role Contributor --query '[0].id' -o tsv)" ]; then
  az role assignment create --assignee-object-id "$SP_ID" --assignee-principal-type ServicePrincipal \
    --role Contributor --scope "$RG_ID" -o none
fi

cat <<OUT

Done. Store these as GitHub repository VARIABLES (not secrets) in $REPO:

  gh variable set AZURE_CLIENT_ID       --repo $REPO --body $APP_ID
  gh variable set AZURE_TENANT_ID       --repo $REPO --body $TENANT_ID
  gh variable set AZURE_SUBSCRIPTION_ID --repo $REPO --body $SUBSCRIPTION_ID
OUT
