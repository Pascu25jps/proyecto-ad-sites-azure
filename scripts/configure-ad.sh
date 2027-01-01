#!/usr/bin/env bash
# Configura Active Directory sobre las 4 VMs ya desplegadas (fase 3).
# Uso:  ./scripts/configure-ad.sh
# Es repetible: cada etapa comprueba si ya esta hecha y la omite.
set -euo pipefail

RG="${RG:-rg-andina-adsites}"
DOMAIN="corp.andina.example"
NETBIOS="ANDINA"
ADMIN="adm.andina"
DC_LIM="DC-LIM-01"; DC_AQP="DC-AQP-01"
PC_LIM="PC-LIM-01"; PC_AQP="PC-AQP-01"
IP_DC_LIM="10.0.0.100"; IP_DC_AQP="20.0.0.100"

DIR="$(cd "$(dirname "$0")" && pwd)"
AD="$DIR/ad"
SECONDS=0

log() { printf '\n[%02d:%02d] %s\n' $((SECONDS/60)) $((SECONDS%60)) "$*"; }

# ---- Ayudantes -------------------------------------------------------------

# Ejecuta un .ps1 en una VM. Uso: ps_run VM archivo.ps1 [Nombre=Valor ...]
# Falla si el script informa SCRIPT_ERROR.
ps_run() {
  local vm="$1" file="$2"; shift 2
  local args=()
  if [ $# -gt 0 ]; then args=(--parameters "$@"); fi
  local out
  out="$(az vm run-command invoke -g "$RG" -n "$vm" --command-id RunPowerShellScript \
      --scripts @"$file" "${args[@]+"${args[@]}"}" \
      --query "value[?starts_with(code,'ComponentStatus/StdOut')].message | [0]" -o tsv)"
  echo "$out"
  if grep -q "SCRIPT_ERROR" <<<"$out"; then
    echo "ERROR en $vm ejecutando $(basename "$file")" >&2
    exit 1
  fi
}

# Repite una consulta hasta que la salida contenga el texto esperado.
# Uso: wait_until VM 'script PowerShell' TEXTO [intentos]
wait_until() {
  local vm="$1" script="$2" expect="$3" tries="${4:-45}" i out
  for ((i = 1; i <= tries; i++)); do
    out="$(az vm run-command invoke -g "$RG" -n "$vm" --command-id RunPowerShellScript \
        --scripts "$script" \
        --query "value[?starts_with(code,'ComponentStatus/StdOut')].message | [0]" \
        -o tsv 2>/dev/null || true)"
    if grep -q "$expect" <<<"$out"; then return 0; fi
    sleep 20
  done
  echo "Tiempo agotado esperando a $vm ($expect)" >&2
  return 1
}

# Tras programar un reinicio con 'shutdown /r /t 20' hay que dejar que ocurra:
# si se consulta antes, se lee el estado previo al reinicio y se da por bueno.
after_reboot() { echo "  (esperando el reinicio...)"; sleep 75; }

PS_DC_LISTO="try { Get-ADDomain -ErrorAction Stop | Out-Null; \$s = Get-Service NTDS,ADWS,DNS,Netlogon; if (\$s | Where-Object Status -ne 'Running') { 'DC_NO' } else { 'DC_LISTO' } } catch { 'DC_NO' }"
ps_unido() { echo "if ((Get-CimInstance Win32_ComputerSystem).Domain -eq '$DOMAIN') { 'UNIDO_SI' } else { 'UNIDO_NO' }"; }
PS_VIVA="'VM_VIVA'"

set_dns() { # $1 = JSON DNS Lima, $2 = JSON DNS Arequipa
  DNS_LIM="$1" DNS_AQP="$2" "$DIR/deploy.sh" > /dev/null
}

restart_and_wait() { # reinicia las VMs indicadas y espera a que respondan
  local vm
  for vm in "$@"; do az vm restart -g "$RG" -n "$vm" --no-wait; done
  sleep 75
  for vm in "$@"; do wait_until "$vm" "$PS_VIVA" "VM_VIVA"; done
}

# ---- Preparacion -----------------------------------------------------------

log "Comprobando las VMs y leyendo la contrasena del Key Vault"
for vm in "$DC_LIM" "$DC_AQP" "$PC_LIM" "$PC_AQP"; do
  state="$(az vm get-instance-view -g "$RG" -n "$vm" --query "instanceView.statuses[?starts_with(code,'PowerState/')].displayStatus | [0]" -o tsv)"
  echo "  $vm: $state"
  [ "$state" = "VM running" ] || { echo "La VM $vm no esta en ejecucion. Inicia las VMs y reintenta." >&2; exit 1; }
done
KV="$(az keyvault list -g "$RG" --query '[0].name' -o tsv)"
[ -n "$KV" ] || { echo "No hay Key Vault en $RG. Ejecuta primero ./scripts/deploy.sh" >&2; exit 1; }
PASS="$(az keyvault secret show --vault-name "$KV" -n adminPassword --query value -o tsv)"
CRED=("NetbiosName=$NETBIOS" "AdminUser=$ADMIN" "Password=$PASS")
DOM=("DomainName=$DOMAIN")

# ---- Etapas ----------------------------------------------------------------

log "1/9  Instalando AD DS y DNS en los dos DCs"
ps_run "$DC_LIM" "$AD/01-install-features.ps1"
ps_run "$DC_AQP" "$AD/01-install-features.ps1"

log "2/9  Creando el bosque $DOMAIN en $DC_LIM"
ps_run "$DC_LIM" "$AD/02-new-forest.ps1" "${DOM[@]}" "NetbiosName=$NETBIOS" "SafeModePassword=$PASS"
after_reboot
wait_until "$DC_LIM" "$PS_DC_LISTO" "DC_LISTO"
echo "  $DC_LIM listo como controlador de dominio"

log "3/9  DNS de las VNets apuntando a $DC_LIM (redespliegue de Bicep)"
set_dns "[\"$IP_DC_LIM\"]" "[\"$IP_DC_LIM\"]"
restart_and_wait "$DC_AQP"   # los clientes se reinician en la etapa 6, con el DNS final

log "4/9  Uniendo $DC_AQP al dominio"
ps_run "$DC_AQP" "$AD/03-join-domain.ps1" "${DOM[@]}" "${CRED[@]}"
after_reboot
wait_until "$DC_AQP" "$(ps_unido)" "UNIDO_SI"

log "5/9  Promoviendo $DC_AQP a controlador de dominio"
ps_run "$DC_AQP" "$AD/04-promote-dc.ps1" "${DOM[@]}" "${CRED[@]}"
after_reboot
wait_until "$DC_AQP" "$PS_DC_LISTO" "DC_LISTO"

log "6/9  DNS final: cada sede usa su propio DC primero (se reinician las 4 VMs para tomarlo)"
set_dns "[\"$IP_DC_LIM\",\"$IP_DC_AQP\"]" "[\"$IP_DC_AQP\",\"$IP_DC_LIM\"]"
restart_and_wait "$DC_LIM" "$DC_AQP" "$PC_LIM" "$PC_AQP"
for dc in "$DC_LIM" "$DC_AQP"; do wait_until "$dc" "$PS_DC_LISTO" "DC_LISTO"; done

log "7/9  Esperando a que $DC_LIM vea a los dos DCs y creando Sites"
wait_until "$DC_LIM" "try { \$n = @(Get-ADDomainController -Filter *).Count; \"DCS_\$n\" } catch { 'DCS_0' }" "DCS_2"
ps_run "$DC_LIM" "$AD/05-sites.ps1" "${CRED[@]}"

log "8/9  Forwarder DNS hacia Azure en los dos DCs"
ps_run "$DC_LIM" "$AD/06-dns-forwarder.ps1"
ps_run "$DC_AQP" "$AD/06-dns-forwarder.ps1"

log "9/9  Uniendo los clientes al dominio"
for pc in "$PC_LIM" "$PC_AQP"; do
  ps_run "$pc" "$AD/03-join-domain.ps1" "${DOM[@]}" "${CRED[@]}"
done
after_reboot
for pc in "$PC_LIM" "$PC_AQP"; do wait_until "$pc" "$(ps_unido)" "UNIDO_SI"; done

# ---- Resumen ---------------------------------------------------------------

log "Forzando la replicacion entre Sites (evita esperar hasta 15 min para ver las cuentas de los PCs)"
az vm run-command invoke -g "$RG" -n "$DC_LIM" --command-id RunPowerShellScript \
  --scripts "repadmin /syncall /AdeP | Out-Null; 'REPLICACION_FORZADA'" \
  --query "value[?starts_with(code,'ComponentStatus/StdOut')].message | [0]" -o tsv

log "Resumen: Site que reporta cada cliente (nltest /dsgetsite)"
for pc in "$PC_LIM" "$PC_AQP"; do
  site="$(az vm run-command invoke -g "$RG" -n "$pc" --command-id RunPowerShellScript \
      --scripts "(nltest /dsgetsite)[0]" \
      --query "value[?starts_with(code,'ComponentStatus/StdOut')].message | [0]" -o tsv)"
  echo "  $pc -> ${site//$'\n'/ }"
done

echo
echo "Configuracion de AD terminada en $((SECONDS/60)) min $((SECONDS%60)) s."
