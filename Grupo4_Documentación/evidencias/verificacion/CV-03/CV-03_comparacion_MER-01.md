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
