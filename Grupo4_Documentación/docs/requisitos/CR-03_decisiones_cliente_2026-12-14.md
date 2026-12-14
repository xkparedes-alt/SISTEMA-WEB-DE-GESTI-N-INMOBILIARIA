# CR-03 · Decisiones de la cliente del 14/12/2026

| Campo | Dato |
|---|---|
| Solicitante / autoridad | Ing. Eleana Jerez Villota (docente / cliente simulada) |
| Origen | Sesión de validación EV-01 a EV-03, lunes 14/12/2026, 08:00 (≈ 1 h), con los cuatro integrantes del Grupo 4 |
| Registro | Tnte. Paredes Ximena (enlace con el cliente). Sin acta firmada ni foto de la hoja de registro |
| Línea base afectada | SRS v1.1 (24/11/2026); DAS v0.1; DADS v0.1 (CR-01) |
| Estado | Aprobado por la cliente en la sesión; implementado en la base (migración 04); pendiente de incorporar en SRS v1.2 y DADS v0.2 |

| # | Decisión de la cliente | Requisitos y PD afectados | Implementación | Verificación |
|---|---|---|---|---|
| 1 | La comisión se calcula **descontando las tarifas de limpieza y de la plataforma** | PD-01; RF-25, RF-26 | `informes_mensuales.tarifa_plataforma`, `tarifa_limpieza`, `base_comision`; comisión sobre el neto | CV-05 T15 |
| 2 | Vivienda: **plazo mínimo de dos años**; si es menor, debe existir una **penalización** | RN-02, P-09; RF-10 | `contratos_arriendo.penalizacion` y restricción `ck_plazo_vivienda_penalizacion` | CV-07 T12, T21 |
| 3 | **Garantía máxima de dos cánones** | RN-02; RF-10 | Restricción `ck_garantia_max` | CV-07 T13 |
| 4 | Identificación del arrendatario: **cédula (10)**, **RUC (13)** o **pasaporte** de extranjeros | RF-10; §5.4.2 | `arrendatarios.tipo_identificacion`, `identificacion`, `ck_identificacion` | CV-07 T14, T22 |
| 5 | Incluir los **recibos** que el propietario entrega al inquilino | Nuevo alcance (§5.4.1) | Tabla `recibos` con RLS, validación contra el contrato y auditoría | CV-08 T08, T19 |
| 6 | Un mes cerrado **se puede reabrir y corregir**; lo autoriza el **administrador del sistema** | PD-05; RN-11; HU-15 | `fn_reabrir_mes(periodo, propietario, motivo)` con historial REAPERTURA | CV-06 T17, T18 |
| 7 | Avisos de vencimiento con **2 meses**, **1 mes** y **15 días**; a los 15 días se notifica al **inquilino, al propietario y al administrador externo** | PD-02; RF-15 | Parámetro `60,30,15`; vista `v_contratos_por_vencer` con nivel y destinatarios; tabla `avisos_vencimiento`; `fn_generar_avisos()` | CV-07 T20 |
| 8 | No existe el asistente: el rol es **CONTADOR**, **asignado por el propietario**, y registra ingresos, egresos y pagos de sus propiedades | PD-07; RN-15; RF-07, RF-09; CR-01 | Rol `CONTADOR`, `propiedades.id_contador`, políticas de movimientos y recibos | CV-08 T13, T16–T19 |

Interpretación del punto 7 aplicada por el equipo: a 60 y 30 días se avisa al propietario; a 15 días, en contratos de arrendamiento, al inquilino y al propietario, y en contratos de administración, al propietario y al administrador externo. Confirmar con la cliente.

Pendientes que la sesión no resolvió: PD-03, PD-04, PD-08, PD-09, PD-10, PD-11, PD-12 y PD-13; monto o fórmula de la penalización (punto 2).
