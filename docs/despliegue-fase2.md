# Despliegue de la fase 2 (red)

**Proyecto:** Andina Logística  
**Fecha:** 31/12/2026  
**Suscripción:** Azure for Students  
**Commit:** `eb74c663`  
**Estado:** infraestructura de red desplegada y validada.

Esta fase implementa la red de Lima y Arequipa: **2 VNets, 4 subredes, 3 NSG, 2 peerings, NAT Gateway, Azure Bastion y 2 IP públicas**. Las máquinas virtuales y Active Directory corresponden a las siguientes fases.

## Requisitos

- Azure Cloud Shell (Bash) y permisos sobre la suscripción.
- Azure CLI con Bicep.
- Crédito disponible: Bastion, NAT Gateway e IP públicas pueden generar cargos.

Se trabajó con el código de red del commit `eb74c663`:

```bash
git clone https://github.com/Pascu25jps/proyecto-ad-sites-azure.git
cd proyecto-ad-sites-azure
git checkout eb74c663
az bicep build --file infra/main.bicep
az bicep lint --file infra/main.bicep
```

La plantilla compiló y el linter no mostró advertencias.

## 1. Grupo de recursos

```bash
RG=rg-andina-adsites
az group create -n "$RG" -l brazilsouth
```

Se creó `rg-andina-adsites` en **Brazil South**.

## 2. Vista previa (sin crear nada)

```bash
az deployment group what-if -g "$RG" \
  -f infra/main.bicep -p infra/main.bicepparam
```

**Resultado obtenido:** Azure indicó `Resource changes: 11 to create`, todos con la acción `+ Create`:

| Recurso | Cantidad |
|---|---:|
| Redes virtuales (Lima y Arequipa) | 2 |
| NSG | 3 |
| Peering entre sedes (ambos sentidos) | 2 |
| NAT Gateway | 1 |
| Azure Bastion (Basic) | 1 |
| IP públicas (NAT y Bastion) | 2 |
| **Total** | **11** |

También confirmó las **4 subredes** dentro de las VNets: `snet-lim-servers`, `snet-lim-clients`, `AzureBastionSubnet` y `snet-aqp`. El NAT apareció solo en `snet-lim-clients`. **No se detectaron VMs ni Key Vault** y el comando no creó recursos.

## 3. Desplegar

```bash
az deployment group create -g "$RG" \
  -f infra/main.bicep -p infra/main.bicepparam \
  --query 'properties.outputs' -o json
```

El despliegue terminó correctamente. Se obtuvo:

- **Bastion:** `bastion-lim-prod`.
- **IP pública del NAT:** `20.226.10.31` (asignada en esta ejecución).

## 4. Verificar

```bash
# Peering en ambos sentidos
az network vnet peering list -g "$RG" --vnet-name vnet-lim-prod \
  --query '[].{Nombre:name,Estado:peeringState}' -o table
az network vnet peering list -g "$RG" --vnet-name vnet-aqp-prod \
  --query '[].{Nombre:name,Estado:peeringState}' -o table

# Subredes, NSG y NAT
az network vnet subnet list -g "$RG" --vnet-name vnet-lim-prod \
  --query '[].{Subnet:name,NSG:networkSecurityGroup.id,NAT:natGateway.id}' -o table
az network vnet subnet list -g "$RG" --vnet-name vnet-aqp-prod \
  --query '[].{Subnet:name,NSG:networkSecurityGroup.id,NAT:natGateway.id}' -o table

# Bastion y NAT Gateway
az network bastion show -g "$RG" -n bastion-lim-prod \
  --query '{Estado:provisioningState,SKU:sku.name}' -o table
az network nat gateway show -g "$RG" -n natgw-lim-prod \
  --query '{Estado:provisioningState}' -o table
```

| Comprobación | Resultado |
|---|---|
| Peering Lima ↔ Arequipa | `Connected` en ambos sentidos |
| NSG | Asociados a `snet-lim-servers`, `snet-lim-clients` y `snet-aqp` |
| NAT Gateway | Asociado solo a `snet-lim-clients` |
| Azure Bastion | `Succeeded` · Basic |
| NAT Gateway | `Succeeded` |

El tráfico real por RDP y la salida a internet se probarán al crear las VMs.

## 5. Idempotencia

Se ejecutó la misma plantilla una segunda vez, sin modificaciones:

```bash
time az deployment group create -g "$RG" \
  -f infra/main.bicep -p infra/main.bicepparam \
  --query 'properties.provisioningState' -o tsv
```

El resultado fue **`Succeeded` en 1 min 32.03 s**. La revisión posterior mostró 9 recursos principales y ambos peerings en `Connected`, sin duplicados observados.

### Nota sobre what-if

El comando utilizado fue `az deployment group what-if -g "$RG" -f infra/main.bicep -p infra/main.bicepparam`. En esta ejecución mostró **11 recursos por crear**, sin cambios inesperados. En futuros despliegues puede mostrar `Modify` por propiedades calculadas por Azure; conviene revisar el detalle antes de aplicar cambios.

## 6. Cambio de DNS (más adelante, fase 4)

Una vez configurados los controladores de dominio, actualizar `infra/main.bicepparam`:

```bicep
param dnsServersLim = ['10.0.0.100', '20.0.0.100']
param dnsServersAqp = ['20.0.0.100', '10.0.0.100']
```

Luego se volverá a desplegar la configuración y se renovará el DNS de las VMs. **Todavía no corresponde hacerlo.**

## 7. Limpieza

Para detener los cargos al terminar el laboratorio:

```bash
az group delete -n "$RG" --yes --no-wait
az group exists -n "$RG"
```

La eliminación termina cuando `az group exists` devuelve `false`. **No quedó registrada aquí la confirmación final de borrado.**

## Resultado medido

Se consultaron los tiempos que Azure registró para cada despliegue:

```bash
az deployment group list -g "$RG" \
  --query "[].{Nombre:name,Estado:properties.provisioningState,Inicio:properties.timestamp,Duracion:properties.duration}" \
  -o table
```

Para medir el segundo despliegue también se utilizó `time` antes del comando de la sección 5.

| Métrica | Tiempo |
|---|---:|
| Despliegue completo | **13 min 21.69 s** |
| Aprovisionamiento de Bastion | **12 min 34.82 s** |
| Segunda ejecución sin cambios | **1 min 32.03 s** |

**Conclusión:** la infraestructura de red se desplegó y las verificaciones de configuración fueron correctas. Bastion concentró la mayor parte del tiempo de aprovisionamiento. La siguiente etapa será crear las VMs y configurar Active Directory.
