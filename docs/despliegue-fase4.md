# Fase 4 - Active Directory

Dominio: `corp.andina.example` (`ANDINA`). Sites: `LIM-HQ` y `AQP-BRANCH`.

## Orden de trabajo

1. Reconstruir infraestructura: `bash scripts/deploy.sh`. Validar las 4 VMs y peering.
2. En DC-LIM-01 por Bastion: `01-primary-dc.ps1`. Esperar reinicio y validar bosque con `01b-primary-dns.ps1`.
3. Actualizar `infra/main.bicepparam`: `dnsServersLim = ['10.0.0.100', '20.0.0.100']`; `dnsServersAqp = ['10.0.0.100', '20.0.0.100']` **temporalmente** mientras existe solo el DC de Lima. Ejecutar `bash scripts/deploy.sh`, reiniciar las 3 VMs que no son el DC principal y verificar resolucion DNS en cada una. No borrar infra ni rotar credenciales.
4. Desde DC-AQP-01: `02a-join-secondary.ps1`; tras reinicio, `02b-promote-secondary.ps1`; esperar reinicio.
5. Desde un DC: `03-ad-sites.ps1`.
6. Cuando ambos DC resuelvan AD y repliquen, configurar DNS definitivo en `infra/main.bicepparam`: Lima `['10.0.0.100','20.0.0.100']`; Arequipa `['20.0.0.100','10.0.0.100']`. Redesplegar con `bash scripts/deploy.sh` y renovar DNS/reiniciar VMs como corresponda.
7. En cada PC: `04-join-pc.ps1`; esperar reinicio.
8. En un DC: `05-validate-ad.ps1`. En cada PC: `nltest /dsgetsite`, `nltest /dsgetdc:corp.andina.example`, `Test-ComputerSecureChannel`.

## Evidencias (pendientes de ejecucion)

| Prueba | Resultado |
|---|---|
| Bosque `corp.andina.example` | Pendiente |
| Ambos DC disponibles | Pendiente |
| DNS SRV en ambos DC | Pendiente |
| Replicacion sin fallos | Pendiente |
| Sites y subredes | Pendiente |
| Ambas PCs unidas al dominio | Pendiente |
| Autenticacion de PC-AQP-01 sin DC-LIM-01 | Pendiente |

## Notas

- Los `.ps1` se ejecutan **interactivamente desde PowerShell elevado por Azure Bastion**. `Read-Host -AsSecureString` y `Get-Credential` no funcionan como prompts interactivos normales en Azure Run Command.
- No hay contrasenas en GitHub ni se pide copiarlas al terminal de Cloud Shell.
- **No ejecutar todos los scripts de una sola vez**: hay reinicios y validaciones entre etapas.
- La promocion configura reglas de firewall de Windows que deben verificarse. En la Fase 3, SMB estaba inicialmente bloqueado en DC-AQP-01; revisar firewall si hay conectividad fallida. Los NSG permiten trafico de VNets conectadas por peering, salvo RDP directo.
- Para que Bicep siga siendo la fuente de verdad, registrar cualquier cambio de DNS en `infra/main.bicepparam`, no solo con comandos `az network`.
- No se ejecutaron estos scripts aun. Los resultados se completan con evidencia real.
