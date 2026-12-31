# Despliegue de la fase 2 (red)

Despliega: 2 VNets, 4 subnets, 3 NSGs, NAT Gateway, peering en ambos
sentidos y Bastion. **Todavia no hay VMs** (fase 3).

## Requisitos

- Azure Cloud Shell (Bash) o Azure CLI con Bicep (`az bicep version`).
- Una suscripcion con permisos de Contributor sobre el grupo de recursos.

## 1. Grupo de recursos

```bash
RG=rg-andina-adsites
az group create -n $RG -l brazilsouth
```

## 2. Vista previa (sin crear nada)

```bash
cd infra
az deployment group what-if -g $RG -f main.bicep -p main.bicepparam
```

Debe listar solo recursos nuevos (`+ Create`).

## 3. Desplegar

```bash
az deployment group create -g $RG -f main.bicep -p main.bicepparam \
  --query "properties.outputs" -o json
```

El Bastion tarda varios minutos en aprovisionarse; es normal.

## 4. Verificar

```bash
# Peering en AMBOS sentidos (los dos deben decir Connected)
az network vnet peering list -g $RG --vnet-name vnet-lim-prod --query "[].{Nombre:name, Estado:peeringState}" -o table
az network vnet peering list -g $RG --vnet-name vnet-aqp-prod --query "[].{Nombre:name, Estado:peeringState}" -o table

# NAT solo en la subnet de clientes (las otras deben mostrar vacio)
az network vnet subnet list -g $RG --vnet-name vnet-lim-prod \
  --query "[].{Subnet:name, NAT:natGateway.id, NSG:networkSecurityGroup.id}" -o table

# Bastion
az network bastion show -g $RG -n bastion-lim-prod --query "{Estado:provisioningState, SKU:sku.name}" -o table
```

Resultado esperado:

| Comprobacion | Esperado |
|---|---|
| Peering lim-to-aqp y aqp-to-lim | Connected |
| NAT | solo en `snet-lim-clients` |
| NSG | en `snet-lim-servers`, `snet-lim-clients` y `snet-aqp` |
| Bastion | Succeeded, Basic |

## 5. Idempotencia

Volver a ejecutar el despliegue no duplica ni rompe nada: Azure Resource
Manager (modo incremental) compara la plantilla con lo existente y solo aplica
diferencias. Es la prueba de que la infraestructura esta descrita como codigo.

| Medicion | Valor |
|---|---|
| Primer despliegue (con Bastion) | 13 min 20 s |
| Redespliegue sin cambios | 1 min 30 s |

El Bastion es el 95 % del primer despliegue (12 min 37 s). Que el segundo
despliegue no lo recree es la evidencia de que no hubo cambios reales.

### Nota sobre what-if

`what-if` reporta `Modify` en varios recursos de red por propiedades que
Azure calcula (estado del peering, `sku.tier`, ajustes DDoS). El estado real
coincide con el codigo y el redespliegue no recrea el Bastion. La salida a
internet por subnet se valida con pruebas desde las VMs (bloque B3).

## 6. Cambio de DNS (mas adelante, fase 4)

Despues de crear el bosque de AD, el DNS se cambia **en el codigo**, no a
mano, para que el repositorio siga siendo la fuente de verdad. En
`infra/main.bicepparam`:

```
param dnsServersLim = ['10.0.0.100', '20.0.0.100']
param dnsServersAqp = ['20.0.0.100', '10.0.0.100']
```

Se vuelve a ejecutar el despliegue y se reinician las VMs para que
tomen el nuevo DNS. Si se dejara el DNS a mano en el portal, el siguiente
despliegue con `[]` lo revertiria.

## 7. Limpieza

```bash
az group delete -n $RG --yes --no-wait
```

El Bastion y el NAT Gateway se cobran por hora mientras existan.

## Resultado medido

| Metrica | Valor |
|---|---|
| Despliegue completo (11 recursos) | 13 min 20 s segun Azure |
| De ese tiempo, solo el Bastion | 12 min 37 s |
| Peering `lim-to-aqp` y `aqp-to-lim` | Connected |
| NAT Gateway | solo en `snet-lim-clients` |

El Bastion es ~95 % del tiempo: por eso A3 agrega el parametro `deployBastion`.
