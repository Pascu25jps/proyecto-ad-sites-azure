
# Azure Security Lab — Active Directory y seguridad de infraestructura

Laboratorio de ciberseguridad en Microsoft Azure basado en **Andina Logística**, una empresa ficticia con sedes en Lima y Arequipa.

El proyecto busca implementar una infraestructura de identidad centralizada y evaluar controles de seguridad de red, acceso administrativo, gestión de credenciales y disponibilidad de servicios.

**Enfoque:** Cloud Security · Identity & Access Management (IAM) · Network Security · Infrastructure as Code

## Objetivo

Diseñar, desplegar y validar una infraestructura empresarial de dos sedes aplicando controles de seguridad para reducir la exposición de los servidores y proteger los servicios de identidad.

El laboratorio contempla un dominio Active Directory con dos controladores, segmentación de red, administración mediante Azure Bastion y pruebas de conectividad, replicación y continuidad operativa.

## Arquitectura

| Sede | Región Azure | Equipos | Red |
|---|---|---|---|
| Lima | Brazil South | DC-LIM-01, PC-LIM-01 | 10.0.0.0/16 |
| Arequipa | Chile Central | DC-AQP-01, PC-AQP-01 | 20.0.0.0/16 |

Dominio previsto: `corp.andina.example`

Documentación y diagramas: [Arquitectura](docs/arquitectura.md).

## Controles de seguridad

| Control | Implementación |
|---|---|
| Aislamiento de servidores | Máquinas virtuales sin IP pública |
| Acceso administrativo | Azure Bastion Basic |
| Control de tráfico | Network Security Groups (NSG) |
| Gestión de secretos | Azure Key Vault |
| Salida controlada a internet | NAT Gateway en la subred de clientes de Lima |
| Restricción de servicios | Pruebas de bloqueo RDP y filtrado SMB |
| Infraestructura reproducible | Bicep y scripts PowerShell |

## Tecnologías

Microsoft Azure · Windows Server 2022 · Active Directory Domain Services · DNS · Azure Bastion · Azure Key Vault · Azure Networking · Bicep · PowerShell · Azure CLI · GitHub

## Fases del proyecto

| Fase | Implementación | Estado |
|---|---|---|
| 1 | Diseño y arquitectura | Completada |
| 2 | Redes, NSG, peering y Bastion | Validada en Azure |
| 3 | Máquinas virtuales y Key Vault | Validada en Azure |
| 4 | AD DS, DNS, Sites y unión al dominio | Scripts preparados; pruebas pendientes |
| 5 | Pruebas de resiliencia y caída del DC principal | Pendiente |
| 6 | Demostración y documentación final | Pendiente |

*La infraestructura utilizada para las fases 2 y 3 fue eliminada tras las pruebas para controlar los costos del laboratorio.*

## Evidencias y resultados

| Prueba | Resultado |
|---|---|
| Despliegue de infraestructura con 4 VMs | 14 min 16.536 s |
| Segundo despliegue | 1 min 32.950 s |
| Idempotencia | 4 VMs sin recreación |
| Comunicación entre VNets | Peering Connected |
| Acceso administrativo por Bastion | Exitoso en DC-LIM-01 |
| RDP directo entre sedes | Bloqueado |
| SMB desde origen autorizado | Permitido |
| SMB desde origen no autorizado | Bloqueado |
| Credencial administrativa | Almacenada en Key Vault |
| Consumo inicial registrado | USD 0.20, provisional |

Los resultados corresponden a pruebas realizadas durante la fase 3. Las validaciones de AD DS y resiliencia se documentarán cuando se ejecuten.

## Documentación técnica

- [Arquitectura y direccionamiento](docs/arquitectura.md)
- [Despliegue de redes — Fase 2](docs/despliegue-fase2.md)
- [Despliegue de VMs y Key Vault — Fase 3](docs/despliegue-fase3.md)
- [Plan de avance](docs/plan-de-avance.md)

## Aprendizajes técnicos

Este proyecto permite practicar diseño de redes privadas en Azure, gestión de accesos administrativos, protección de credenciales, automatización de infraestructura y validación de controles de seguridad.

Las siguientes etapas permitirán ampliar las pruebas hacia administración de identidades, replicación de Active Directory y continuidad de servicios ante fallos.

## Seguridad del repositorio

No se publican contraseñas ni credenciales de acceso. Los valores sensibles se gestionan fuera del código fuente y los parámetros locales se excluyen del control de versiones.
