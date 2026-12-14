# Base de datos · esquema `inmo`

| Archivo | Qué es |
|---|---|
| `inmo_esquema.sql` | **Esquema vigente y probado** (pg_dump solo estructura, PostgreSQL 18.7, 14/12/2026): 19 tablas, 5 vistas, 41 políticas RLS, 24 disparadores. Es la línea base del RV v0.2. |
| `migraciones/01_respaldo_y_precheck.sql` | Copia los datos al esquema `inmo_respaldo_20261214` y muestra un diagnóstico. |
| `migraciones/02_alinear_srs_v1_1.sql` | Alinea el esquema con el SRS v1.1 (INC-01, 02, 05, 06 a 12, 14 y 17 del RV). |
| `migraciones/03_correccion_vencimiento.sql` | Corrige el vencimiento automático de contratos (RF-13). |
| `schema.sql` | Propuesta inicial v0.1 del 02/12/2026 (no ejecutada). Se conserva como antecedente; la referencia es `inmo_esquema.sql`. |

Cambios de la migración 02 que afectan el uso: el rol CONTADOR pasa a ser ASISTENTE (usuarios de demostración `asistente` y `asistente2`, con las mismas contraseñas), y la columna `id_contador` pasa a `id_asistente`.
Proceso diario pendiente en el backend: `SELECT inmo.fn_vencer_contratos();` (RF-13).
