# Arquitectura

## 1. Diagrama de red (capa Azure)

```mermaid
flowchart TB
  subgraph LIM["vnet-lim 10.0.0.0/16 - Brazil South"]
    direction TB
    subgraph S1["snet-lim-servers 10.0.0.0/24 (sin NAT)"]
      DC1["DC1 10.0.0.100"]
    end
    subgraph S2["snet-lim-clients 10.0.2.0/24 (con NAT)"]
      PC1["PC1 10.0.2.10"]
    end
    subgraph S3["AzureBastionSubnet 10.0.1.0/26"]
      BAS["Bastion"]
    end
    NAT["NAT Gateway + IP publica"]
  end
  subgraph AQP["vnet-aqp 20.0.0.0/16 - Chile Central"]
    subgraph S4["snet-aqp 20.0.0.0/24 (sin NAT)"]
      DC2["DC2 20.0.0.100"]
      PC2["PC2 20.0.0.10"]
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

Dominio unico: `contoso13.corp`. Los Sites **no** son VNets: son una
construccion de AD que decide a que DC se conecta cada equipo y cuando
replica.

```mermaid
flowchart LR
  subgraph DOM["Dominio contoso13.corp"]
    subgraph SL["Site S_LIM"]
      SN1["Subnets 10.0.0.0/24 y 10.0.2.0/24"]
      D1["DC1"]
      C1["PC1"]
    end
    subgraph SA["Site S_AQP"]
      SN2["Subnet 20.0.0.0/24"]
      D2["DC2"]
      C2["PC2"]
    end
    SL <-->|"Site Link LIM-AQP (costo 100, cada 15 min)"| SA
  end
```

## 3. Plan de direccionamiento

| Recurso | Direccion | Notas |
|---|---|---|
| vnet-lim | 10.0.0.0/16 | Brazil South |
| snet-lim-servers | 10.0.0.0/24 | DC1, sin NAT |
| AzureBastionSubnet | 10.0.1.0/26 | nombre obligatorio, minimo /26 |
| snet-lim-clients | 10.0.2.0/24 | PC1, con NAT Gateway |
| vnet-aqp | 20.0.0.0/16 | Chile Central |
| snet-aqp | 20.0.0.0/24 | DC2 y PC2, sin NAT |
| DC1 / DC2 | .100 | IP privada estatica |
| PC1 / PC2 | PC1 10.0.2.10, PC2 20.0.0.10 | IP privada estatica |

## 4. Decisiones de diseno (y por que)

| # | Decision | Motivo | Compromiso aceptado |
|---|---|---|---|
| 1 | Dos VNets con peering en ambos sentidos | Simula dos sedes unidas por un enlace | El peering global entre regiones tiene costo por trafico |
| 2 | Acceso administrativo solo por Bastion | Ninguna VM tiene IP publica ni RDP expuesto | Costo fijo por hora del Bastion |
| 3 | NAT Gateway solo en `snet-lim-clients` | Solo PC1 necesita internet; los DCs no | DC1 no tiene internet (sin Windows Update directo) |
| 4 | DNS de las VNets apunta a los DCs | AD necesita su propio DNS para localizar servicios | Hay que cambiarlo despues de crear el bosque |
| 5 | Forwarder en los DCs hacia 168.63.129.16 | Resuelve internet sin depender de salida publica | Solo funciona dentro de Azure |
| 6 | Un Site de AD por sede | El trafico de autenticacion se queda local; la replicacion se programa | Hay latencia de replicacion (hasta 15 min) |
| 7 | Infra en Bicep, config de AD en PowerShell | Bicep describe recursos de Azure, no configura Windows por dentro | Dos herramientas que coordinar |
| 8 | Contrasenas en Key Vault, nunca en el repo | Evita filtrar secretos | Paso extra de configuracion |

## 5. Orden de despliegue

El orden importa porque AD depende de la red y el DNS depende de AD.

1. Desplegar red, peering, NAT y Bastion (Bicep), con DNS por defecto de Azure.
2. Desplegar las VMs (Bicep), con la contrasena tomada de Key Vault.
3. Instalar AD DS y crear el bosque en DC1 (PowerShell).
4. Cambiar el DNS de las VNets a las IPs de los DCs y reiniciar las VMs.
5. Unir DC2 al dominio y promoverlo a controlador (PowerShell).
6. Crear Sites, subnets y Site Link; mover DC1 y DC2 a su Site.
7. Unir PC1 y PC2 al dominio.
8. Ejecutar las pruebas de validacion.

## 6. Pruebas de validacion previstas

| Prueba | Comando | Resultado esperado |
|---|---|---|
| Peering | `az network vnet peering list` | `Connected` en ambos sentidos |
| Replicacion | `repadmin /replsummary` | 0 fallos |
| DCs en su Site | `Get-ADDomainController` | DC1 en S_LIM, DC2 en S_AQP |
| Site de cada PC | `nltest /dsgetsite` | PC1 S_LIM, PC2 S_AQP |
| Salida de PC1 | abrir api.ipify.org | IP del NAT Gateway |
| PC2 sin salida | abrir api.ipify.org | no carga |
| Caida de DC1 | apagar DC1 | PC2 sigue autenticando contra DC2 |
