#!/usr/bin/env bash
set -euo pipefail

CLOUD="${1:?Usage: bootstrap-state.sh <china|public> <resource-group> <storage-account> <location>}"
RG="${2:?Missing state resource group}"
SA="${3:?Missing globally unique storage account name}"
LOCATION="${4:?Missing location}"

case "$CLOUD" in
  china) az cloud set --name AzureChinaCloud ;;
  public) az cloud set --name AzureCloud ;;
  *) echo "Cloud must be china or public"; exit 2 ;;
esac

az account show >/dev/null
az group create --name "$RG" --location "$LOCATION" >/dev/null

az storage account create \
  --name "$SA" \
  --resource-group "$RG" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --https-only true \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  --output none

az storage container create \
  --name tfstate \
  --account-name "$SA" \
  --auth-mode login \
  --output none

echo "State storage created. Assign Storage Blob Data Contributor to Terraform operators."
