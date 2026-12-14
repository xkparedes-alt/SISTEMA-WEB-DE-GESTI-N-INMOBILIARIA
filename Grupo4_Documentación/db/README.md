# Base de datos · esquema `inmo`

| Archivo | Qué es |
|---|---|
| `inmo_esquema.sql` | **Esquema vigente y probado** (pg_dump solo estructura, PostgreSQL 18.7, 14/12/2026, versión 05): 19 tablas, 5 vistas, 41 políticas RLS, 25 disparadores. Es la línea base del RV v0.4. |
| `migraciones/01_respaldo_y_precheck.sql` | Copia los datos al esquema `inmo_respaldo_20261214` y muestra un diagnóstico. |
| `migraciones/02_alinear_srs_v1_1.sql` | Alinea el esquema con el SRS v1.1 (INC-01, 02, 05, 06 a 12, 14 y 17 del RV). |
| `migraciones/03_correccion_vencimiento.sql` | Corrige el vencimiento automático de contratos (RF-13). |
| `migraciones/04_cr03_decisiones_cliente.sql` | Decisiones de la cliente del 14/12/2026 (CR-03): comisión sobre el neto, plazo y penalización, identificación, recibos, reapertura, avisos 60/30/15 y rol CONTADOR. |
| `migraciones/05_cr03_plazo_flexible.sql` | Ajuste del CR-03 (14/12/2026, 10:20): el alquiler tradicional de vivienda se permite con plazo menor a dos años; la penalización pasa a ser opcional y la columna `plazo_menor_24_meses` marca esos contratos. |
| `schema.sql` | Propuesta inicial v0.1 del 02/12/2026 (no ejecutada). Se conserva como antecedente; la referencia es `inmo_esquema.sql`. |

Roles vigentes (CR-03): ADMINISTRADOR, PROPIETARIO y CONTADOR; el propietario asigna el contador en `propiedades.id_contador`. Usuarios de demostración: `admin`, `propietario`, `propietario2`, `contador`, `contador2`.
Procesos diarios pendientes en el backend: `SELECT inmo.fn_vencer_contratos();` (RF-13) y `SELECT inmo.fn_generar_avisos();` (avisos 60/30/15, CR-03).
