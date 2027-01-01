# Despliegue de la fase 4 (Active Directory por script)

Convierte el laboratorio manual en un proceso repetible: bosque, segundo DC,
Sites, subnets, Site Link y union de los clientes, sin pasos manuales.

## Estado de validacion

El codigo pasa la validacion de sintaxis (PowerShell y bash) y el flujo se probo
con un `az` simulado. **Todavia no se ha ejecutado contra las VMs reales**:
actualizar esta seccion con los tiempos medidos cuando se valide.

## Requisitos

- Fases 2 y 3 desplegadas (`./scripts/deploy.sh`) con las 4 VMs en `VM running`.
- Repositorio actualizado en Cloud Shell (`git pull`).

## 1. Ejecutar

Solo la configuracion de AD (con la infraestructura ya desplegada):

```bash
cd ~/proyecto-ad-sites-azure
./scripts/configure-ad.sh
```

Todo desde cero, un solo comando (Azure y AD):

```bash
./scripts/up.sh
```

## Que hace, etapa por etapa

| Etapa | Accion | Donde |
|---|---|---|
| 1 | Instalar AD DS y DNS | DC-LIM-01 y DC-AQP-01 |
| 2 | Crear el bosque `corp.andina.example` y reiniciar | DC-LIM-01 |
| 3 | DNS de las VNets = DC de Lima (redespliegue de Bicep) y reinicio | DC-AQP-01 |
| 4 | Unir DC-AQP-01 al dominio y reiniciar | DC-AQP-01 |
| 5 | Promover DC-AQP-01 a controlador y reiniciar | DC-AQP-01 |
| 6 | DNS final: cada sede usa su DC primero (redespliegue de Bicep) y reinicio | las 4 VMs |
| 7 | Esperar a que se vean los 2 DCs; crear Sites, subnets y Site Link; mover los DCs | DC-LIM-01 |
| 8 | Forwarder DNS hacia 168.63.129.16 | ambos DCs |
| 9 | Unir PC-LIM-01 y PC-AQP-01 al dominio, reiniciar y forzar la replicacion | clientes y DC-LIM-01 |

Resultado esperado en AD:

| Elemento | Valor |
|---|---|
| Sites | `LIM-HQ` y `AQP-BRANCH` |
| Subnets | `10.0.0.0/24` y `10.0.2.0/24` en `LIM-HQ`; `20.0.0.0/24` en `AQP-BRANCH` |
| Site Link | `LIM-HQ-to-AQP-BRANCH`, costo 100, cada 15 min |
| DCs | DC-LIM-01 en `LIM-HQ`, DC-AQP-01 en `AQP-BRANCH` |

## 2. Verificar

```bash
RG=rg-andina-adsites

az vm run-command invoke -g $RG -n DC-LIM-01 --command-id RunPowerShellScript --scripts "
Write-Output '--- SUBNETS ---'
Get-ADReplicationSubnet -Filter * | ForEach-Object { \$_.Name + ' -> ' + \$_.Site }
Write-Output '--- DCs ---'
Get-ADDomainController -Filter * | ForEach-Object { \$_.Name + ' -> ' + \$_.Site }
Write-Output '--- SITE LINK ---'
Get-ADReplicationSiteLink -Filter * | ForEach-Object { \$_.Name + ' | Cost=' + \$_.Cost + ' | Sites=' + (\$_.SitesIncluded -join ',') }
repadmin /replsummary" --query "value[0].message" -o tsv

for pc in PC-LIM-01 PC-AQP-01; do
  az vm run-command invoke -g $RG -n $pc --command-id RunPowerShellScript \
    --scripts "(Get-CimInstance Win32_ComputerSystem).Domain; nltest /dsgetsite" \
    --query "value[0].message" -o tsv
done
```

Esperado: PC-LIM-01 devuelve `corp.andina.example` y `LIM-HQ`; PC-AQP-01 devuelve
`corp.andina.example` y `AQP-BRANCH`. La replicacion no debe mostrar fallos.

El script fuerza la replicacion al final (`repadmin /syncall /AdeP`). Aun asi, si una cuenta
de PC no se ve de inmediato desde el otro DC, puede tardar hasta 15 minutos: es la
replicacion entre Sites, no un error.

## 3. Idempotencia

Volver a ejecutar `./scripts/configure-ad.sh` no debe cambiar nada. Cada etapa debe
mostrar `SKIP`, `ya existe` o `ya esta`. Anotar el tiempo.

## Si algo falla

| Sintoma | Causa probable | Que hacer |
|---|---|---|
| `SCRIPT_ERROR: ...` | Un cmdlet fallo; el mensaje indica cual | Corregir y volver a ejecutar: las etapas hechas se omiten |
| `Tiempo agotado esperando a <VM>` | La VM no volvio tras un reinicio | Revisar *Boot diagnostics* de esa VM en el portal |
| Falla la union al dominio | La VM no resuelve el dominio | `Resolve-DnsName corp.andina.example` en la VM; reiniciarla para renovar el DNS |
| `Access denied` en Sites | Credenciales o replicacion incompleta | Repetir la etapa 7 despues de unos minutos |

## Decisiones de esta fase

| # | Decision | Motivo | Compromiso aceptado |
|---|---|---|---|
| 18 | El reinicio se programa con `shutdown /r /t 20` en vez de `-Restart` | `run-command` alcanza a devolver el resultado antes de que la VM caiga | Hay que esperar el reinicio desde fuera |
| 19 | Cada script es idempotente (`SKIP` si ya esta hecho) | Permite reintentar tras un fallo sin reconstruir todo | Mas codigo de comprobacion |
| 20 | Pausa tras cada reinicio y esperas activas | Sin la pausa se lee el estado previo al reinicio y se da por listo | Unos 75 s fijos por reinicio |
| 21 | Los cmdlets de AD llevan credenciales explicitas | `run-command` corre como SYSTEM, que no siempre puede escribir en la configuracion de AD | La credencial viaja como parametro |
| 22 | El DNS de las VNets se cambia con dos redespliegues de Bicep | El repositorio sigue siendo la fuente de verdad | Cada redespliegue suma 1 a 2 minutos |
| 23 | La contrasena viaja como parametro de `run-command` | Es lo que permite automatizar sin Bastion | Queda en el historial de la extension de la VM; mejora: identidad administrada que lea el Key Vault (bloque B) |
| 24 | `deploy.sh` conserva el DNS que ya tienen las VNets | Un redespliegue normal no debe devolverlas al DNS de Azure y romper el dominio | Para cambiar el DNS hay que indicarlo (`DNS_LIM`, `DNS_AQP`) |
| 25 | En la etapa 6 se reinician tambien los DCs | Un DC solo toma su lista de DNS al renovar la concesion; sin esto queda con un solo servidor y la prueba de caida de DC-LIM-01 (fase 5) no seria valida | 2 reinicios mas (unos 3 min) |
