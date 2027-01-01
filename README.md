# AD multi-sitio en Azure: Lima y Arequipa

Caso de **Andina Logistica** (empresa ficticia, dominio `corp.andina.example`).
Infraestructura de una empresa con dos sedes: red en Azure en dos regiones,
Active Directory con un Site por sede y salida a internet controlada.

> Estado: **en construccion** (ver tabla de fases).

## Problema que resuelve

Una empresa con sedes en Lima y Arequipa necesita:

- Una identidad centralizada (un solo dominio).
- Que cada sede autentique contra su propio controlador de dominio.
- Que la caida de una sede no deje sin servicio a la otra.
- Acceso administrativo sin exponer RDP a internet.
- Salida a internet solo para los equipos que la necesitan.

## Arquitectura

Diagramas, plan de direccionamiento y decisiones de diseno en
[docs/arquitectura.md](docs/arquitectura.md).

## Tecnologias

Azure (VNets, peering, Bastion, NAT Gateway, Key Vault), Bicep,
PowerShell, Active Directory Domain Services, DNS.

Seguimiento detallado en [docs/plan-de-avance.md](docs/plan-de-avance.md).

## Fases

| Fase | Contenido | Estado |
|---|---|---|
| 1 | Repositorio y diagrama de arquitectura | Hecho |
| 2 | Bicep de red: VNets, subnets, NSGs, peering, NAT, Bastion | Hecho (validado en Azure) |
| 3 | Bicep de VMs y Key Vault | Hecho (desplegado y validado en Azure) |
| 4 | Scripts de AD: bosque, segundo DC, Sites, Site Link | Pendiente |
| 5 | Prueba de caida de DC-LIM-01 con tiempos medidos | Pendiente |
| 6 | Video de la demo y resultados | Pendiente |

Evidencia de despliegue: [fase 2 (red)](docs/despliegue-fase2.md) y
[fase 3 (VMs y Key Vault)](docs/despliegue-fase3.md).

## Resultados medidos

| Metrica | Valor |
|---|---|
| Tiempo de despliegue de la red (con Bastion) | 13 min 21.69 s (Bastion: 12 min 34.82 s) |
| Despliegue de infraestructura con 4 VMs y Key Vault (fase 3) | 14 min 16.536 s |
| Segundo despliegue de fase 3 | 1 min 32.950 s; 4 VMs sin recrear |
| Estado de la infraestructura | 4 VMs Running, Key Vault y Bastion validados; peering Connected |
| Costo inicial registrado | USD 0.20, provisional al 31/12/2026 |
| Tiempo de despliegue completo (red, VMs y AD) | _por medir (fase 4)_ |
| Costo por hora del entorno | _por medir_ |
| Tiempo de recuperacion tras apagar DC-LIM-01 | _por medir_ |

## Estructura

```
.
├── README.md
├── docs/
│   ├── arquitectura.md
│   ├── despliegue-fase2.md
│   ├── despliegue-fase3.md
│   └── plan-de-avance.md
├── infra/            Bicep (red, VMs, Key Vault)
│   ├── main.bicep
│   ├── main.bicepparam
│   └── modules/      red, NSG, peering, Bastion, Key Vault y VMs
└── scripts/          Despliegue, limpieza y configuracion de AD
```

## Seguridad

- No hay contrasenas ni IDs de suscripcion en este repositorio.
- Las VMs no tienen IP publica; el acceso administrativo probado fue por Bastion.
- Los archivos de parametros locales estan excluidos por `.gitignore`.
