#!/usr/bin/env bash
# Borra el grupo de recursos y purga el Key Vault eliminado (soft-delete),
# para poder volver a desplegar con el mismo nombre.
set -euo pipefail

RG="${RG:-rg-andina-adsites}"

az group delete -n "$RG" --yes
echo "Grupo $RG eliminado."

# Despues de borrar el grupo, el vault queda en soft-delete 7 dias
az keyvault list-deleted --query "[?contains(properties.vaultId, '/resourceGroups/${RG}/')].[name,properties.location]" -o tsv |
while read -r NAME LOCATION; do
  [ -z "$NAME" ] && continue
  echo "Purgando Key Vault $NAME"
  az keyvault purge --name "$NAME" --location "$LOCATION"
done
echo "Listo. Verifica: az group exists -n $RG"
