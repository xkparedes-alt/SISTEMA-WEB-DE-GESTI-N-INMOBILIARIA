# CV-03 · MER-01 frente al esquema real y al SRS v1.1 §5.4
Catálogo leído el 13/12/2026 23:41 con catalogo_esquema.sql (PostgreSQL 18.7, esquema inmo).

| Entidad / atributo (MER-01 o SRS §5.4) | Esquema real | Resultado |
|---|---|---|
| usuario / usuario_modulo | usuarios (rol ADMINISTRADOR, PROPIETARIO, CONTADOR); sin usuario_modulo | Difiere (RN-15, RF-09) |
| propiedad (costo y año de adquisición) | propiedades: fecha_adquisicion, avaluo_catastral; sin costo | Falta costo (RF-01, RN-10) |
| arrendatario / contrato_arrendamiento | arrendatarios / contratos_arriendo; sin fecha ni motivo de terminación | Falta (RF-14) |
| contrato_administracion N:M propiedades | una propiedad por contrato (id_propiedad) | Difiere (RF-16) |
| periodo_mensual (por mes y propietario) | cierres_mes (PK periodo, global) | Difiere (§5.4.1, RF-34) |
| ingreso / egreso_operativo | movimientos (INGRESO, EGRESO, INVERSION); categoría libre | Difiere (RF-23) |
| informe_mensual (origen) | informes_mensuales sin origen | Falta (RF-25) |
| factura_admin | no existe | Falta (RF-27, RN-16) |
| documento (metadatos PDF) | solo columnas ruta_pdf / ruta_archivo | Falta (RNF-07, RN-12) |
| adecuacion | no existe (posible uso de movimientos INVERSION) | Falta (RF-36 a RF-38) |
| bitacora_auditoria / historial_cierre_periodo | no existen | Falta (RNF-04, RN-17, RF-39) |
| NUMERIC(14,2) | NUMERIC(10,2) y (12,2) | Difiere (precisión) |
| — | recibos (sin RLS, sin permisos app) | Sin requisito de origen |
| — | ck_plazo_vivienda, ck_garantia_max, cédula/RUC CHECK | Sin requisito de origen |
| — | v_contratos_por_vencer con 90 días fijos | Difiere (RF-15 configurable) |
| — | ux_arriendo_vigente / ux_adm_vigente (un contrato vigente por propiedad) | Coherente con RN-14 |

Resultado: No conforme · Incidencias: INC-01, INC-02, INC-05, INC-14

---

## Re-inspección · 14/12/2026 (después de las migraciones 02 y 03)
Fuente: `db/inmo_esquema.sql` (pg_dump del 14/12/2026) y `docs/diseno/diagramas/MER-01_v2_esquema_inmo.drawio`.

| Entidad / atributo (SRS §5.4) | Esquema actual | Resultado |
|---|---|---|
| Usuario: rol y módulos asignados | usuarios.rol (ADMINISTRADOR, PROPIETARIO, ASISTENTE) + usuario_modulo | Coherente |
| Propiedad: costo y año de adquisición | costo_adquisicion, fecha_adquisicion | Coherente |
| Contrato de arrendamiento: terminación | fecha_terminacion, motivo_terminacion (obligatorios si TERMINADO) | Coherente |
| Contrato de administración: una o varias propiedades | contrato_admin_propiedad (N:M) | Coherente |
| Factura del administrador externo | facturas_admin | Coherente |
| Informe mensual: origen; comisión solo con contrato vigente | informes_mensuales.origen, id_contrato_adm; fn_registrar_informe | Coherente |
| Adecuación | adecuaciones | Coherente |
| Periodo mensual por mes y propietario | cierres_mes (PK periodo + id_propietario) | Coherente |
| Documento (metadatos, ≤ 10 MB, hash) | documentos | Coherente |
| Bitácora e historial de cierres (solo inserción) | bitacora_auditoria, historial_cierre_periodo + disparadores | Coherente |
| Importes NUMERIC | NUMERIC(14,2) en todas las columnas de dinero | Coherente |
| — | recibos (con RLS) | Hallazgo: sin RF; decide la cliente |
| — | ck_garantia_max, CHECK de cédula y RUC | Hallazgo: sin respaldo en el SRS; decide la cliente |

Totales: 19 tablas, 5 vistas, 41 políticas RLS, 24 disparadores. Resultado: **Conforme, con 3 hallazgos pendientes de la cliente** · Incidencias INC-14 e INC-18 cerradas.

---

## Inspección 3 · 14/12/2026 (después de la migración 04 · CR-03)
19 tablas, 5 vistas, 41 políticas RLS y 25 disparadores. Cambios: rol CONTADOR asignado por el propietario (`id_contador`), `arrendatarios.tipo_identificacion` e `identificacion`, `contratos_arriendo.penalizacion`, tarifas y comisión sobre el neto en `informes_mensuales`, `avisos_vencimiento`, `fn_reabrir_mes`, validación y auditoría de `recibos`. Los tres hallazgos anteriores (recibos, garantía, identificación) quedan dentro del alcance por el CR-03. MER-01 v2 regenerado desde `db/inmo_esquema.sql` (versión 04). Resultado: **Conforme**.
