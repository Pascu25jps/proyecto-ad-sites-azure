# Plan de avance

Documento vivo: se actualiza al terminar cada punto. Un punto solo se
marca como hecho cuando cumple su criterio de terminado.

**Leyenda:** `[x]` hecho · `[ ]` pendiente · `[~]` en curso

## Resumen

| Bloque | Objetivo | Puntos | Horas est. | Estado |
|---|---|---|---|---|
| A | Base como codigo | A1 a A4 | 9 a 16 | En curso (A1-A3 hechos) |
| B | Prevenir (NIST: Proteger) | B1 a B3 | 3 a 5 | Pendiente |
| C | Detectar (NIST: Detectar) | C1 a C3 | 6 a 10 | Pendiente |
| D | Responder y recuperar | D1 a D4 | 12 a 17 | Pendiente |
| E | Documentar | E1 a E4 | 6 a 10 | Pendiente |
| F | Automatizar y presentar | F1 a F4 | 12 a 19 | Pendiente |
| | **Total** | | **48 a 77** | |

Las horas son estimaciones y pueden ajustarse con las mediciones reales.

## Sesiones

| Sesion | Puntos | Costo en Azure | Estado |
|---|---|---|---|
| 1 | A1 y bloque E (edicion) | Ninguno | [x] A1 hecho; E pendiente |
| 2 | A2 | Bajo | [x] |
| 3 | A3, A4 y bloque B | Medio | [~] A3 hecho; A4 y B pendientes |
| 4 | Bloque C | Medio | [ ] |
| 5 | Bloque D y F1 | Medio | [ ] |
| 6 | F2 a F4 | Bajo | [ ] |

**Nota:** el entorno permanece desplegado para continuar con la fase 4. El costo total aun esta pendiente de actualizacion en Azure.

## Bloque A: Base

- [x] **A1** Renombrar con la empresa ficticia. *Terminado cuando:* no queda ningun nombre viejo y el Bicep compila.
- [x] **A2** Desplegar y validar la red. *Terminado cuando:* peering `Connected` en ambos sentidos y un segundo despliegue sin cambios.
- [x] **A3** VMs y Key Vault. *Terminado cuando:* 4 VMs sin IP publica y con la contrasena tomada de Key Vault.
- [ ] **A4** AD por script. *Terminado cuando:* un comando deja dominio, Sites y las 4 VMs unidas.

## Bloque B: Prevenir

- [ ] **B1** Azure Policy: sin IP publica en VMs y NSG obligatorio. *Terminado cuando:* crear una VM con IP publica es rechazado.
- [ ] **B2** Key Vault con identidad administrada. *Terminado cuando:* una VM lee el secreto sin contrasenas escritas.
- [ ] **B3** NSGs y NAT selectivo comprobados. *Terminado cuando:* una prueba demuestra que solo PC-LIM-01 sale a internet.

## Bloque C: Detectar

- [ ] **C1** Log Analytics con los DCs conectados. *Terminado cuando:* aparecen eventos de seguridad de ambos DCs.
- [ ] **C2** Auditoria de AD y una alerta. *Terminado cuando:* la alerta se dispara ante inicios de sesion fallidos repetidos o fallo de replicacion.
- [ ] **C3** Defender for Cloud. *Terminado cuando:* hay puntaje de postura antes y despues de corregir.

## Bloque D: Responder y recuperar

- [ ] **D1** Prueba de caida de DC-LIM-01. *Terminado cuando:* hay tres mediciones del tiempo de recuperacion.
- [ ] **D2** Azure Backup de un DC. *Terminado cuando:* hay una restauracion probada.
- [ ] **D3** Ejercicio forense. *Terminado cuando:* se aislo PC-AQP-01 con un NSG, se tomo un snapshot y se hallo la evidencia en Log Analytics.
- [ ] **D4** Runbook de respuesta. *Terminado cuando:* el documento coincide con lo hecho en D3.

## Bloque E: Documentar

- [ ] **E1** Mapeo NIST CSF. *Terminado cuando:* cada control esta ubicado en una funcion.
- [ ] **E2** Modelo de amenazas STRIDE. *Terminado cuando:* cada amenaza tiene mitigacion y control asociado.
- [ ] **E3** Matriz de responsabilidad compartida. *Terminado cuando:* esta claro que gestiona Microsoft y que gestiono yo.
- [ ] **E4** Clasificacion de controles. *Terminado cuando:* todos estan marcados como tecnicos, administrativos o fisicos.

## Bloque F: Automatizar y presentar

- [ ] **F1** Pruebas con Pester. *Terminado cuando:* el reporte sale en verde.
- [ ] **F2** GitHub Actions. *Terminado cuando:* la insignia del README esta en verde.
- [ ] **F3** README con resultados reales. *Terminado cuando:* todas las cifras estan medidas.
- [ ] **F4** Video de 3 a 5 minutos. *Terminado cuando:* cubre problema, arquitectura, despliegue, pruebas, caida y forense.

## Dependencias

```mermaid
flowchart LR
  A1 --> A2 --> A3 --> A4
  A4 --> B1 & C1
  C1 --> C2 --> D3
  A4 --> D1
  A4 --> F1
  D1 & D3 & F1 --> F3 --> F4
  A2 --> F2
  E1 & E2 --> F3
```

## Datos medidos

Se completan con valores reales. Si no se midio, se deja en blanco.

| Dato | Valor | Fecha | Punto |
|---|---|---|---|
| Tiempo de despliegue de la red | 13 min 21.69 s | 31/12/2026 | A2 |
| Tiempo de despliegue de infraestructura con VMs y Key Vault | 14 min 16.536 s | 31/12/2026 | A3 |
| Segundo despliegue de fase 3 | 1 min 32.950 s; 4 VMs sin recrear | 31/12/2026 | A3 |
| Tiempo de despliegue completo (incluido AD) | | | A4 |
| Costo inicial registrado (no es costo por hora) | USD 0.20 provisional | 31/12/2026 | A3 |
| Costo por hora del entorno | | | A4 |
| Recuperacion tras apagar DC (3 mediciones) | | | D1 |
| Puntaje de postura antes / despues | | | C3 |
| Pruebas Pester pasadas / totales | | | F1 |

## Si el tiempo se acaba

Recortar en este orden: D2, C3, F2, B1.
**No recortar:** A, C1, C2, D1, D3, E1 y E2.

## Bitacora

| Fecha | Punto | Nota |
|---|---|---|
| 31/12/2026 | A1 | Renombrado aplicado; Bicep compila y pasa el linter |
| 31/12/2026 | A2 | Red desplegada, peering Connected en ambos sentidos y segundo despliegue correcto |
| 31/12/2026 | A3 | 4 VMs sin IP publica, Key Vault y Bastion validados; segundo despliegue sin recrear VMs |
