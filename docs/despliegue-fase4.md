# Despliegue de la fase 4 (Active Directory)

Se configurará el dominio `corp.andina.example` (`ANDINA`) con dos controladores de dominio, DNS y un Site por sede. Se utilizarán las cuatro VMs de la fase 3.

## Estado de validación

**Pendiente de ejecución en Azure.** Los scripts están incorporados al repositorio, pero todavía no se han probado en las VMs.

- Dominio: `corp.andina.example`.
- Controlador principal: `DC-LIM-01` (`10.0.0.100`).
- Controlador adicional: `DC-AQP-01` (`20.0.0.100`).
- Sites: `LIM-HQ` y `AQP-BRANCH`.
- Clientes: `PC-LIM-01` y `PC-AQP-01`.

## Requisitos

- Azure Cloud Shell (Bash) para desplegar y verificar Azure.
- Azure Bastion para ejecutar PowerShell elevado dentro de cada VM.
- Scripts de `scripts/ad/` disponibles en las VMs correspondientes.
- Credenciales de administración del dominio, sin guardarlas en el repositorio.

Como el laboratorio anterior fue eliminado, primero se debe reconstruir la infraestructura.

## 1. Desplegar

Desde la raíz del repositorio en Cloud Shell:

```bash
bash scripts/deploy.sh
```

Comprobar las VMs y los peerings:

```bash
RG=rg-andina-adsites

az vm list -g "$RG" -d \
  --query "[].{VM:name,Estado:powerState,IPprivada:privateIps,IPpublica:publicIps}" -o table

az network vnet peering list -g "$RG" --vnet-name vnet-lim-prod \
  --query "[].{Nombre:name,Estado:peeringState}" -o table

az network vnet peering list -g "$RG" --vnet-name vnet-aqp-prod \
  --query "[].{Nombre:name,Estado:peeringState}" -o table
```

**Esperado:** cuatro VMs `Running`, sin IP pública y peering `Connected` en ambos sentidos. **Resultado real:** pendiente.

## 2. Crear el dominio en Lima

Ingresar a `DC-LIM-01` mediante Bastion. En PowerShell como administrador, desde la carpeta que contiene los scripts:

```powershell
.\01-primary-dc.ps1
```

El script instala AD DS y DNS, solicita la contraseña DSRM y crea el bosque. La VM se reinicia.

Después del reinicio, validar DNS:

```powershell
.\01b-primary-dns.ps1
Get-ADDomain | Select-Object DNSRoot,NetBIOSName
Resolve-DnsName '_ldap._tcp.dc._msdcs.corp.andina.example' -Type SRV -Server 127.0.0.1
```

**Esperado:** dominio `corp.andina.example`, NetBIOS `ANDINA` y registros SRV de AD. **Resultado real:** pendiente.

## 3. Configurar DNS temporal

Mientras exista únicamente el controlador de Lima, actualizar `infra/main.bicepparam` para usar temporalmente **solo** `10.0.0.100` como DNS en ambas VNets:

```bicep
param dnsServersLim = ['10.0.0.100']
param dnsServersAqp = ['10.0.0.100']
```

Aplicar los cambios desde Cloud Shell:

```bash
bash scripts/deploy.sh
```

Reiniciar o renovar la configuración de red de las VMs que deban adoptar el nuevo DNS. En `DC-AQP-01`, comprobar:

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4
Resolve-DnsName '_ldap._tcp.dc._msdcs.corp.andina.example' -Type SRV
```

**Esperado:** resolución mediante `10.0.0.100`. **Resultado real:** pendiente.

## 4. Configurar controlador de Arequipa

En `DC-AQP-01`, PowerShell elevado:

```powershell
.\02a-join-secondary.ps1
```

El script solicita credenciales del dominio, une el servidor a `corp.andina.example` y lo reinicia.

Después del reinicio:

```powershell
.\02b-promote-secondary.ps1
```

El script solicita credenciales y contraseña DSRM, instala AD DS/DNS y promueve el segundo DC. La VM se reinicia nuevamente.

**Esperado:** `DC-AQP-01` incorporado como controlador adicional. **Resultado real:** pendiente.

## 5. Configurar Sites y DNS definitivo

En un controlador de dominio, con PowerShell elevado:

```powershell
.\03-ad-sites.ps1
```

| Site | Subredes |
|---|---|
| `LIM-HQ` | `10.0.0.0/24`, `10.0.2.0/24` |
| `AQP-BRANCH` | `20.0.0.0/24` |

Site Link: `LIM-HQ-to-AQP-BRANCH`, costo `100`, frecuencia `15 min`.

Cuando ambos DC resuelvan DNS y repliquen correctamente, configurar los DNS definitivos en `infra/main.bicepparam`:

```bicep
param dnsServersLim = ['10.0.0.100', '20.0.0.100']
param dnsServersAqp = ['20.0.0.100', '10.0.0.100']
```

Aplicar con:

```bash
bash scripts/deploy.sh
```

Actualizar la configuración DNS en las VMs mediante renovación de red o reinicio, según corresponda.

**Resultado real:** pendiente.

## 6. Unir las PCs al dominio

Ejecutar en `PC-LIM-01` y `PC-AQP-01`, cada una desde PowerShell elevado:

```powershell
.\04-join-pc.ps1
```

Después de cada reinicio, verificar en ambas PCs:

```powershell
nltest /dsgetsite
nltest /dsgetdc:corp.andina.example
Test-ComputerSecureChannel
```

**Esperado:** `PC-LIM-01` en `LIM-HQ`, `PC-AQP-01` en `AQP-BRANCH` y canal seguro `True`. **Resultado real:** pendiente.

## 7. Verificar

En un controlador de dominio, PowerShell elevado:

```powershell
.\05-validate-ad.ps1
repadmin /replsummary
repadmin /showrepl /errorsonly
dcdiag /test:Advertising /test:DNS /test:Replications
```

| Prueba | Resultado esperado | Resultado real |
|---|---|---|
| Bosque y dominio | `corp.andina.example` | Pendiente |
| Controladores | 2 DC disponibles | Pendiente |
| DNS | Registros SRV en ambos DC | Pendiente |
| Replicación | Sin errores | Pendiente |
| Sites y subredes | Lima y Arequipa correctos | Pendiente |
| PCs unidas | Ambas en el dominio | Pendiente |
| Resiliencia | Arequipa autentica sin DC-LIM-01 | Pendiente (fase 5) |

La prueba de caída del controlador principal se documentará en la fase 5.

## 8. Destruir

Solo al terminar las pruebas y guardar las evidencias:

```bash
bash scripts/destroy.sh
```

El script elimina el grupo de recursos y purga el Key Vault. **La purga es irreversible.** No se ha ejecutado en esta fase.

## Decisiones de esta fase

| Decisión | Motivo |
|---|---|
| Un dominio y dos controladores | Centralizar identidades y mantener servicio en ambas sedes |
| DNS de AD en cada VNet | Permitir localizar los controladores de dominio |
| Un Site por sede | Asociar clientes y controladores según su red |
| PowerShell por etapas | Validar cada promoción y reinicio antes de avanzar |

## Costos medidos

Pendiente de medir con Azure Cost Management, filtrado por `rg-andina-adsites`. La infraestructura de la fase 3 fue eliminada antes de iniciar esta fase.

## Resultado medido

| Métrica | Valor |
|---|---|
| Tiempo de despliegue | Pendiente |
| DCs configurados | Pendiente |
| PCs unidas al dominio | Pendiente |
| Replicación | Pendiente |
| Costo registrado | Pendiente |

**Fase 4: pendiente de ejecución y validación en Azure.**

> Los scripts requieren sesiones interactivas por Bastion: `Get-Credential` y `Read-Host -AsSecureString` no deben ejecutarse esperando interacción mediante Azure Run Command. No ejecutar todos los scripts de una sola vez.
