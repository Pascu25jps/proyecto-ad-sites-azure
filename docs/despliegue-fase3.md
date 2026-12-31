# Despliegue de la fase 3 (Key Vault y VMs)

Se suma a la red de la fase 2: Key Vault con la contrasena de administrador y
4 VMs Windows Server 2022 sin IP publica. La configuracion de AD llega en la fase 4.

## Estado de validacion

El codigo compila y pasa el linter sin advertencias. **Todavia no se ha
desplegado en Azure**: actualizar esta seccion cuando se haya validado.

## Requisitos

- Cloud Shell (Bash) con el repositorio clonado y actualizado (`git pull`).
- Cuota y disponibilidad de los tamanos de VM en cada region. Comprobar antes:

```bash
az vm list-skus -l brazilsouth  --size Standard_D2s_v4  --query "[].{Tamano:name, Restriccion:restrictions[0].reasonCode}" -o table
az vm list-skus -l chilecentral --size Standard_B2s_v2  --query "[].{Tamano:name, Restriccion:restrictions[0].reasonCode}" -o table
```

Si aparece una restriccion, cambiar `vmSizeLim` o `vmSizeAqp` en `infra/main.bicep`.

## 1. Desplegar

```bash
cd ~/proyecto-ad-sites-azure
./scripts/deploy.sh
```

El script obtiene tu Object ID, genera la contrasena (o reutiliza la del Key Vault
si ya existe), despliega y muestra el tiempo total.

Sesiones de prueba sin Bastion (ahorra ~12 minutos y su costo):

```bash
DEPLOY_BASTION=false ./scripts/deploy.sh
```

## 2. Verificar

```bash
RG=rg-andina-adsites

# 4 VMs, en su region, con IP privada y SIN IP publica (columna vacia)
az vm list -g $RG -d --query "[].{VM:name, Estado:powerState, Region:location, IPprivada:privateIps, IPpublica:publicIps}" -o table

# Key Vault y secreto (sin mostrar el valor)
KV=$(az keyvault list -g $RG --query "[0].name" -o tsv); echo $KV
az keyvault secret show --vault-name $KV -n adminPassword --query "{Nombre:name, Creado:attributes.created}" -o table
```

Esperado:

| Comprobacion | Esperado |
|---|---|
| VMs | DC-LIM-01 10.0.0.100, PC-LIM-01 10.0.2.10, DC-AQP-01 20.0.0.100, PC-AQP-01 20.0.0.10, todas `VM running` |
| IP publica | vacia en las 4 |
| Key Vault | existe y contiene `adminPassword` |

Para obtener la contrasena al entrar por Bastion (no mostrarla si compartes pantalla):

```bash
az keyvault secret show --vault-name $KV -n adminPassword --query value -o tsv
```

Usuario: `adm.andina`.

## 3. Idempotencia

Volver a ejecutar `./scripts/deploy.sh` debe terminar sin recrear VMs ni Bastion.
Anotar el tiempo.

## 4. Destruir

```bash
./scripts/destroy.sh
```

Ademas de borrar el grupo, purga el Key Vault eliminado. Sin ese paso el vault queda
en *soft-delete* 7 dias y bloquea el siguiente despliegue, porque su nombre se deriva
del grupo de recursos.

## Decisiones de esta fase

| # | Decision | Motivo | Compromiso aceptado |
|---|---|---|---|
| 13 | La contrasena llega como variable de entorno y se guarda en Key Vault | Nunca esta en el repositorio ni en archivos de parametros | Las VMs la reciben como parametro, no la leen del vault en el despliegue |
| 14 | Politicas de acceso en el Key Vault, no RBAC | No requieren permiso para asignar roles, que una cuenta de estudiante puede no tener | RBAC es el modelo recomendado; pendiente como mejora |
| 15 | `deployBastion` como parametro | Las pruebas por `run-command` no necesitan Bastion; ahorra ~12 min | Quitar el Bastion de un entorno ya desplegado requiere borrarlo aparte |
| 16 | `destroy.sh` purga el Key Vault | Evita el bloqueo por soft-delete | La purga es irreversible |
| 17 | VMs y NICs con `deleteOption: Delete` | Al borrar la VM no quedan discos ni NICs sueltos que sigan cobrando | Ninguno relevante |

## Pendiente de comprobar en la practica

- Que los tamanos `Standard_D2s_v4` y `Standard_B2s_v2` esten disponibles en tu suscripcion.
- Que el segundo despliegue reutilice la contrasena y no intente cambiarla en las VMs.
- Que `adm.andina` conserve permisos de administrador de dominio al promover DC-LIM-01
  (en el laboratorio previo funciono con otro nombre; se confirma en la fase 4).
