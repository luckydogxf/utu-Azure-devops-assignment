#!/usr/bin/env bash
set -euo pipefail
RG="${1:?Usage: verify-infrastructure.sh <resource-group> <aks-vnet-name> <shared-vnet-name>}"
AKS_VNET="${2:?Missing AKS VNet name}"
SHARED_VNET="${3:?Missing shared VNet name}"

echo "=== AKS VNet peerings ==="
az network vnet peering list -g "$RG" --vnet-name "$AKS_VNET" \
  --query "[].{name:name,state:peeringState,access:allowVirtualNetworkAccess}" -o table

echo "=== Shared VNet peerings ==="
az network vnet peering list -g "$RG" --vnet-name "$SHARED_VNET" \
  --query "[].{name:name,state:peeringState,access:allowVirtualNetworkAccess}" -o table

echo "=== AKS nodes ==="
az aks list -g "$RG" --query "[].{name:name,state:provisioningState}" -o table
