# Despliegue de la fase 3 (Key Vault y VMs)

Se suma a la red de la fase 2: Key Vault con la contraseña de administrador y 4 VMs Windows Server 2022 sin IP pública. La configuración de Active Directory corresponde a la fase 4.

## Estado de validación

**Desplegado y validado en Azure for Students el 31/12/2026.**

- Bicep compila y pasa el linter sin advertencias.
- Validación ARM: `Succeeded`.
- `what-if`: 21 recursos por crear.
- 4 VMs en estado `Running`.
- Key Vault, Bastion y peering verificados.
- Conectividad SMB y restricciones de firewall comprobadas.
- Segundo despliegue realizado sin recrear VMs.

## Requisitos

- Azure Cloud Shell (Bash).
- Suscripción Azure for Students.
- Proveedores `Microsoft.Compute`, `Microsoft.Network` y `Microsoft.KeyVault` registrados.
- Grupo de recursos `rg-andina-adsites`.

Cuotas verificadas:

| Región | Cuota regional | Familia | Cuota familiar |
|---|---|---|---|
| Brazil South | 6 vCPU | DSv4 | 4 vCPU |
| Chile Central | 6 vCPU | Bsv2 | 10 vCPU |

Tamaños disponibles sin restricciones: `Standard_D2s_v4` y `Standard_B2s_v2`.

## 1. Desplegar

Clonar el repositorio:

```bash
git clone https://github.com/Pascu25jps/proyecto-ad-sites-azure.git
cd proyecto-ad-sites-azure
```

Validar Bicep:

```bash
az bicep build --file infra/main.bicep
az bicep lint --file infra/main.bicep
```

Validar con Azure:

```bash
export DEPLOYER_OBJECT_ID="$(az ad signed-in-user show --query id -o tsv)"
export ADMIN_PASSWORD="$(openssl rand -base64 24)Aa1!"
export DEPLOY_BASTION=true

az deployment group what-if \
  -g rg-andina-adsites \
  -f infra/main.bicep \
  -p infra/main.bicepparam

az deployment group validate \
  -g rg-andina-adsites \
  -f infra/main.bicep \
  -p infra/main.bicepparam
```

Resultado: `Succeeded`, sin errores.

Desplegar:

```bash
bash scripts/deploy.sh
```

El script genera la contraseña, la guarda en Key Vault y despliega la infraestructura.

| Medición | Resultado |
|---|---|
| Primer despliegue | 14 min 16.536 s |
| VMs creadas | 4 |
| Bastion | bastion-lim-prod |
| Key Vault | kv-andina-corzsnu6l3rpm |
| IP pública NAT | 20.226.3.189 |

## 2. Verificar

Máquinas virtuales:

```bash
RG=rg-andina-adsites

az vm list -g $RG -d \
  --query "[].{VM:name,Estado:powerState,Region:location,IPprivada:privateIps,IPpublica:publicIps}" \
  -o table
```

| VM | Región | IP privada | Estado |
|---|---|---|---|
| DC-LIM-01 | Brazil South | 10.0.0.100 | Running |
| PC-LIM-01 | Brazil South | 10.0.2.10 | Running |
| DC-AQP-01 | Chile Central | 20.0.0.100 | Running |
| PC-AQP-01 | Chile Central | 20.0.0.10 | Running |

Ninguna VM tiene IP pública.

Key Vault:

```bash
KV=kv-andina-corzsnu6l3rpm

az keyvault secret show \
  --vault-name $KV \
  -n adminPassword \
  --query "{Nombre:name,Estado:attributes.enabled}" \
  -o table
```

Resultado: `adminPassword = True`.

Peering:

```bash
az network vnet peering list -g $RG \
  --vnet-name vnet-lim-prod \
  --query "[].{Nombre:name,Estado:peeringState}" -o table

az network vnet peering list -g $RG \
  --vnet-name vnet-aqp-prod \
  --query "[].{Nombre:name,Estado:peeringState}" -o table
```

Resultado: `Connected` en ambos sentidos.

Bastion:

```bash
az network bastion show -g $RG \
  -n bastion-lim-prod \
  --query "{Nombre:name,Estado:provisioningState,SKU:sku.name}" \
  -o table
```

Resultado: `Succeeded`, SKU `Basic`.

También se ingresó correctamente a `DC-LIM-01` mediante Azure Bastion con el usuario `adm.andina`.

### Pruebas de conectividad

Se utilizó `az vm run-command invoke` con `Test-NetConnection`.

Ejemplo desde `DC-LIM-01`:

```bash
az vm run-command invoke \
  -g $RG \
  -n DC-LIM-01 \
  --command-id RunPowerShellScript \
  --scripts 'Test-NetConnection -ComputerName 20.0.0.100 -Port 445 | Select-Object ComputerName,RemotePort,TcpTestSucceeded | Format-List' \
  --query "value[].message" -o tsv
```

| Prueba | Resultado |
|---|---|
| RDP directo Lima → Arequipa (3389) | False |
| SMB Lima → Arequipa (445), inicial | False |
| SMB dentro de Arequipa (445), inicial | False |
| SMB dentro de Arequipa (445), tras regla | True |
| SMB Lima → Arequipa (445), final | True |
| SMB PC-LIM-01 → DC-AQP-01 (445), final | False |

El puerto 445 de `DC-AQP-01` estaba escuchando, pero las reglas de entrada SMB estaban deshabilitadas.

Se creó una regla en Windows Firewall y posteriormente se restringió a los equipos utilizados en las pruebas:

```powershell
New-NetFirewallRule `
  -DisplayName "LAB-AD-SMB-445" `
  -Direction Inbound `
  -Action Allow `
  -Protocol TCP `
  -LocalPort 445 `
  -RemoteAddress 10.0.0.100,20.0.0.10 `
  -Profile Any
```

Resultado: conexión autorizada desde `DC-LIM-01` y bloqueo confirmado desde `PC-LIM-01`.

Los puertos definitivos de Active Directory se configurarán en la fase 4.

## 3. Idempotencia

Se ejecutó nuevamente el despliegue, reutilizando la contraseña existente del Key Vault.

```bash
bash scripts/deploy.sh
```

| Medición | Valor |
|---|---|
| Primer despliegue | 14 min 16.536 s |
| Segundo despliegue | 1 min 32.950 s |
| Reducción de tiempo | 89.1 % |

Antes y después del segundo despliegue se guardaron los IDs y fechas de creación de las VMs.

```bash
diff -u \
  ~/andina-vms-antes.json \
  ~/andina-vms-despues.json
```

Resultado:

```text
IDEMPOTENCIA OK: las 4 VMs conservan sus IDs y fechas
```

No se recrearon las VMs. Key Vault, Bastion y NAT conservaron sus nombres y la IP pública del NAT se mantuvo.

La vista previa del segundo despliegue mostró diferencias principalmente en propiedades de red administradas por Azure.

**Idempotencia de las cuatro VMs validada.**

## 4. Destruir

Al terminar el laboratorio:

```bash
bash scripts/destroy.sh
```

El script elimina el grupo de recursos y purga el Key Vault para permitir un despliegue posterior con el mismo nombre.

La purga es irreversible. No se ejecutó durante esta fase.

## Decisiones de esta fase

| # | Decisión | Motivo |
|---|---|---|
| 13 | Contraseña generada por script y almacenada en Key Vault | Evitar secretos en GitHub |
| 14 | Key Vault con políticas de acceso | Compatible con los permisos disponibles |
| 15 | Bastion Basic | Administrar VMs sin IP pública |
| 16 | `deployBastion` configurable | Permitir sesiones de prueba sin Bastion |
| 17 | Discos y NICs con `deleteOption: Delete` | Evitar recursos huérfanos |
| 18 | SMB restringido por IP | Limitar el acceso a los equipos autorizados |
| 19 | Segundo despliegue sin recrear VMs | Comprobar idempotencia |

## Costos medidos

Azure Cost Management, filtrado por `rg-andina-adsites`.

| Servicio | Costo registrado |
|---|---|
| Azure Bastion | USD 0.12 |
| NAT Gateway | USD 0.06 |
| Virtual Network | USD 0.01 |
| **Total mostrado** | **USD 0.20** |

*Valores provisionales al 31/12/2026. Los importes por servicio están redondeados. Los cargos recientes de las VMs todavía no se reflejaban completamente.*

El costo se actualizará cuando Azure complete el registro del consumo.

## Resultado medido

| Métrica | Valor |
|---|---|
| Primer despliegue | 14 min 16.536 s |
| Segundo despliegue | 1 min 32.950 s |
| Máquinas virtuales | 4 Running |
| VMs recreadas | 0 |
| Key Vault | Validado |
| Bastion | Succeeded, acceso comprobado |
| Peering | Connected en ambos sentidos |
| Conectividad SMB | Validada |
| Restricción RDP | Validada |
| Costo registrado | USD 0.20 (provisional) |

**Fase 3 completada y validada — 31/12/2026.**

La infraestructura está lista para continuar con la **fase 4: Active Directory Domain Services, DNS y Sites de Lima y Arequipa**.
