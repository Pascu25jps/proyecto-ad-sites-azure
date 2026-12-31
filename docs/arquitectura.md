# Arquitectura

## 1. Diagrama de red (capa Azure)

```mermaid
flowchart TB
  subgraph LIM["vnet-lim-prod 10.0.0.0/16 - Brazil South"]
    direction TB
    subgraph S1["snet-lim-servers 10.0.0.0/24 (sin NAT)"]
      DC1["DC-LIM-01 10.0.0.100"]
    end
    subgraph S2["snet-lim-clients 10.0.2.0/24 (con NAT)"]
      PC1["PC-LIM-01 10.0.2.10"]
    end
    subgraph S3["AzureBastionSubnet 10.0.1.0/26"]
      BAS["Bastion"]
    end
    NAT["NAT Gateway + IP publica"]
  end
  subgraph AQP["vnet-aqp-prod 20.0.0.0/16 - Chile Central"]
    subgraph S4["snet-aqp 20.0.0.0/24 (sin NAT)"]
      DC2["DC-AQP-01 20.0.0.100"]
      PC2["PC-AQP-01 20.0.0.10"]
    end
  end
  USER["Administrador (portal Azure)"] -->|HTTPS| BAS
  BAS -->|RDP| DC1
  BAS -->|RDP| PC1
  BAS -.->|RDP via peering| DC2
  BAS -.->|RDP via peering| PC2
  PC1 --> NAT --> INET(("Internet"))
  LIM <-->|"Peering global (ambos sentidos)"| AQP
```

## 2. Diagrama logico (capa Active Directory)

Dominio unico: `corp.andina.example`. Los Sites **no** son VNets: son una
construccion de AD que decide a que DC se conecta cada equipo y cuando
replica.

```mermaid
flowchart LR
  subgraph DOM["Dominio corp.andina.example"]
    subgraph SL["Site LIM-HQ"]
      SN1["Subnets 10.0.0.0/24 y 10.0.2.0/24"]
      D1["DC-LIM-01"]
      C1["PC-LIM-01"]
    end
    subgraph SA["Site AQP-BRANCH"]
      SN2["Subnet 20.0.0.0/24"]
      D2["DC-AQP-01"]
      C2["PC-AQP-01"]
    end
    SL <-->|"Site Link LIM-HQ-to-AQP-BRANCH (costo 100, cada 15 min)"| SA
  end
```

## 3. Plan de direccionamiento

| Recurso | Direccion | Notas |
|---|---|---|
| vnet-lim-prod | 10.0.0.0/16 | Brazil South |
| snet-lim-servers | 10.0.0.0/24 | DC-LIM-01, sin NAT |
| AzureBastionSubnet | 10.0.1.0/26 | nombre obligatorio, minimo /26 |
| snet-lim-clients | 10.0.2.0/24 | PC-LIM-01, con NAT Gateway |
| vnet-aqp-prod | 20.0.0.0/16 | Chile Central |
| snet-aqp | 20.0.0.0/24 | DC-AQP-01 y PC-AQP-01, sin NAT |
| DC-LIM-01 / DC-AQP-01 | .100 | IP privada estatica |
| PC-LIM-01 / PC-AQP-01 | PC-LIM-01 10.0.2.10, PC-AQP-01 20.0.0.10 | IP privada estatica |

## 4. Decisiones de diseno (y por que)

| # | Decision | Motivo | Compromiso aceptado |
|---|---|---|---|
| 1 | Dos VNets con peering en ambos sentidos | Simula dos sedes unidas por un enlace | El peering global entre regiones tiene costo por trafico |
| 2 | Acceso administrativo solo por Bastion | Ninguna VM tiene IP publica ni RDP expuesto | Costo fijo por hora del Bastion |
| 3 | NAT Gateway solo en `snet-lim-clients` | Solo PC-LIM-01 necesita internet; los DCs no | DC-LIM-01 no tiene internet (sin Windows Update directo) |
| 4 | DNS de las VNets apunta a los DCs | AD necesita su propio DNS para localizar servicios | Hay que cambiarlo despues de crear el bosque |
| 5 | Forwarder en los DCs hacia 168.63.129.16 | Resuelve internet sin depender de salida publica | Solo funciona dentro de Azure |
| 6 | Un Site de AD por sede | El trafico de autenticacion se queda local; la replicacion se programa | Hay latencia de replicacion (hasta 15 min) |
| 7 | Infra en Bicep, config de AD en PowerShell | Bicep describe recursos de Azure, no configura Windows por dentro | Dos herramientas que coordinar |
| 8 | Contrasenas en Key Vault, nunca en el repo | Evita filtrar secretos | Paso extra de configuracion |
| 9 | NSG en cada subnet de VMs: RDP solo desde la subnet del Bastion | Un unico punto de entrada administrativo y sin movimiento lateral por RDP | No se puede hacer RDP directo entre VMs (se usa Bastion) |
| 10 | `defaultOutboundAccess: false` en las subnets de VMs | La salida a internet es explicita: solo PC-LIM-01, por el NAT | Las VMs sin NAT no activan Windows contra KMS publico ni usan Windows Update directo |
| 11 | Sin NSG en `AzureBastionSubnet` | Esa subnet exige un conjunto fijo de reglas; un error la deja inoperante | Menos aislamiento en la subnet del Bastion; mejora posible |
| 12 | El DNS de las VNets es un parametro del Bicep | El repositorio sigue siendo la fuente de verdad tras crear el bosque | Hay que redesplegar y reiniciar las VMs al cambiarlo |
| 13 | Dominio `corp.andina.example` (sufijo `.example`) | `.example` es un TLD reservado y nunca chocara con un dominio real; `.corp` no esta reservado | Nombre mas largo de escribir |
| 14 | Nombres derivados de un parametro `env` y etiquetas en todos los recursos | Se puede desplegar otro entorno (dev) sin editar modulos; las etiquetas permiten filtrar costos | Hay que pasar `env` a cada modulo |

## 5. Orden de despliegue

El orden importa porque AD depende de la red y el DNS depende de AD.

1. Desplegar red, peering, NAT y Bastion (Bicep), con DNS por defecto de Azure.
2. Desplegar las VMs (Bicep), con la contrasena tomada de Key Vault.
3. Instalar AD DS y crear el bosque en DC-LIM-01 (PowerShell).
4. Cambiar el DNS de las VNets a las IPs de los DCs y reiniciar las VMs.
5. Unir DC-AQP-01 al dominio y promoverlo a controlador (PowerShell).
6. Crear Sites, subnets y Site Link; mover DC-LIM-01 y DC-AQP-01 a su Site.
7. Unir PC-LIM-01 y PC-AQP-01 al dominio.
8. Ejecutar las pruebas de validacion.

## 6. Pruebas de validacion previstas

| Prueba | Comando | Resultado esperado |
|---|---|---|
| Peering | `az network vnet peering list` | `Connected` en ambos sentidos |
| Replicacion | `repadmin /replsummary` | 0 fallos |
| DCs en su Site | `Get-ADDomainController` | DC-LIM-01 en LIM-HQ, DC-AQP-01 en AQP-BRANCH |
| Site de cada PC | `nltest /dsgetsite` | PC-LIM-01 LIM-HQ, PC-AQP-01 AQP-BRANCH |
| Salida de PC-LIM-01 | abrir api.ipify.org | IP del NAT Gateway |
| PC-AQP-01 sin salida | abrir api.ipify.org | no carga |
| Caida de DC-LIM-01 | apagar DC-LIM-01 | PC-AQP-01 sigue autenticando contra DC-AQP-01 |

## 7. Convencion de nombres

Empresa ficticia: **Andina Logistica**, con sede principal en Lima y una
sucursal en Arequipa.

| Elemento | Nombre | Regla |
|---|---|---|
| Dominio | `corp.andina.example` | TLD reservado `.example` |
| NetBIOS | `ANDINA` | maximo 15 caracteres |
| Grupo de recursos | `rg-andina-adsites` | `rg-<empresa>-<proyecto>` |
| Recursos Azure | `vnet-lim-prod`, `natgw-lim-prod`, `bastion-lim-prod` | `<tipo>-<sede>-<entorno>` |
| IPs publicas | `pip-natgw-lim-prod`, `pip-bastion-lim-prod` | prefijo `pip-` |
| Sites de AD | `LIM-HQ`, `AQP-BRANCH` | `<sede>-<rol>` |
| Site Link | `LIM-HQ-to-AQP-BRANCH` | `<siteA>-to-<siteB>` |
| VMs | `DC-LIM-01`, `DC-AQP-01`, `PC-LIM-01`, `PC-AQP-01` | `<rol>-<sede>-<n>`, maximo 15 caracteres |
| Cuenta administradora | `adm.andina` | cuenta de administracion, no la de uso diario |

Etiquetas en todos los recursos: `workload`, `environment`, `owner`.
