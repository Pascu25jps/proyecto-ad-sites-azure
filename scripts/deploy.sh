#!/usr/bin/env bash
# Despliega toda la infraestructura con un comando.
# Uso:  ./scripts/deploy.sh            (con Bastion)
#       DEPLOY_BASTION=false ./scripts/deploy.sh   (sin Bastion, para pruebas)
set -euo pipefail

RG="${RG:-rg-andina-adsites}"
LOC="${LOC:-brazilsouth}"
DEPLOY_BASTION="${DEPLOY_BASTION:-true}"
export DEPLOY_BASTION
cd "$(dirname "$0")/../infra"

DEPLOYER_OBJECT_ID="$(az ad signed-in-user show --query id -o tsv)"
export DEPLOYER_OBJECT_ID

az group create -n "$RG" -l "$LOC" -o none

# Si ya hay un Key Vault en el grupo, se reutiliza su contrasena: Azure no permite
# cambiar la contrasena de una VM existente al redesplegar.
KV="$(az keyvault list -g "$RG" --query '[0].name' -o tsv 2>/dev/null || true)"
if [ -n "$KV" ]; then
  ADMIN_PASSWORD="$(az keyvault secret show --vault-name "$KV" -n adminPassword --query value -o tsv)"
else
  # 24 caracteres aleatorios + sufijo que garantiza mayuscula, minuscula, numero y simbolo
  ADMIN_PASSWORD="$(openssl rand -base64 18 | tr -d '/+=')Aa1!"
fi
export ADMIN_PASSWORD

time az deployment group create -g "$RG" -f main.bicep -p main.bicepparam \
  --query "properties.outputs" -o json
