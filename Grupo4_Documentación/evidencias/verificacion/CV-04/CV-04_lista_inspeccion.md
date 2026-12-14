# CV-04 · DCOMP-01 v2 y DD-01 v4 frente a RNF y ADR
Fecha: 13/12/2026 · Tipo: inspección de diseño (no demuestra el comportamiento desplegado)

| Requisito / decisión | Elemento en DD-01 v4 / DCOMP-01 v2 | Resultado |
|---|---|---|
| RNF-05 / ADR-01 Docker Compose, 3 servicios | Docker Compose con tres contenedores | Presente |
| RNF-06 PostgreSQL 17 con volumen | PostgreSQL 17, 5432 interno, volumen persistente | Presente (desarrollo en 18.7) |
| RNF-07 / ADR-02 PDF ≤ 10 MB fuera de la BD | Volumen privado de PDF ≤ 10 MB | Presente |
| RNF-08 1 vCPU / 1 GB / 25 GB | Nodo DigitalOcean 1 vCPU, 1 GB, 25 GB | Presente (sin medición) |
| RNF-09 / ADR-04 puerto 8080 sin tocar Apache2 | Nginx :8080; Apache2 80/443 sin modificar | Presente |
| RNF-13 respaldo diario y restauración | No aparece | Brecha |
| ADR-03 frontend | Vue 3 (DADS) vs React + Vite (DD-01, DCOMP-01) | Inconsistente |
| COMP-01..COMP-11 | Nombres distintos entre DADS, DCOMP-01 v2 y DD-01 v4 | Inconsistente |
| COMP-08 roles | Incluye CONTADOR | Inconsistente con RN-15 |

Resultado: No conforme · Incidencias: INC-03, INC-04, INC-16
