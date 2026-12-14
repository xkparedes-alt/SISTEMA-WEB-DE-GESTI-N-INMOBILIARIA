# Evidencias de verificación y validación · Grupo 4

Documentos que se entregan: `Grupo4_Documentación/docs/verificacion_validacion/Grupo4_RV.pdf` y `Grupo4_RVAL.pdf` (v0.4, 14/12/2026).

## Verificación (RV)
| Carpeta | Contenido |
|---|---|
| `verificacion/scripts/v1_2026-12-13/` | Scripts de la primera ejecución (esquema original de 11 tablas). |
| `verificacion/scripts/v2_2026-12-14/` | Scripts de la segunda ejecución (migraciones 02 y 03). |
| `verificacion/scripts/v3_2026-12-14/` | Scripts de la tercera ejecución, después del CR-03 y la migración 04. |
| `verificacion/scripts/v4_2026-12-14/` | Scripts de la cuarta ejecución, después de la migración 05 (plazo menor a dos años permitido). **Son los vigentes.** |
| `verificacion/CV-01` a `CV-04` | Listas de inspección documental (CV-03 incluye la re-inspección del 14/12/2026). |
| `verificacion/CV-05` a `CV-08` | `ejecucion_1_2026-12-13/`, `ejecucion_2_2026-12-14/`, `ejecucion_3_2026-12-14/` y `ejecucion_4_2026-12-14/`: grilla real de cada ejecución (.tsv). |
| `verificacion/CV-09` | Requisitos no ejecutados (dependen de backend, frontend o despliegue). |
| `verificacion/comun/` | Capturas de pgAdmin por ejecución: respaldo, migración, re-prueba, comprobación sin residuos y exportación del esquema. |

Resultados: ejecución 1 (13/12/2026) 51 pruebas → 35 conformes, 14 no conformes, 2 hallazgos. Ejecución 2 (14/12/2026) 68 pruebas → 66 conformes, 0 no conformes, 2 hallazgos. Ejecución 3 (14/12/2026, tras el CR-03) 74 pruebas → 74 conformes. Ejecución 4 (14/12/2026 10:21, tras la migración 05) 74 pruebas → 74 conformes; comprobación sin residuos: 0.

### Cómo reproducir
1. Restaurar `Grupo4_Documentación/db/inmo_esquema.sql` o aplicar `db/migraciones/` sobre la base existente.
2. pgAdmin 4 → base `inmobiliaria` → Query Tool → abrir `scripts/v4_2026-12-14/99_ejecutar_todo.sql` → F5.
3. Copiar la grilla (Ctrl+A, Ctrl+C) a un `.tsv` y guardar una captura.

Los scripts usan datos sintéticos (id 990001 en adelante, códigos VV-xx, periodos 2031–2033) y revierten todo al terminar. Ejecutar solo en el equipo local o en la VM Ubuntu 22.04, nunca en el servidor de producción.

## Validación (RVAL)
- `validacion/Guion_y_hoja_de_registro_EV.md`: guion general de la sesión.
- `validacion/EV-01` a `EV-03`: ficha de preparación y hoja de registro de cada escenario, con los resultados actuales de la base que se muestran a la participante.
- Estado: **sesión realizada el 14/12/2026 (08:00, ≈ 1 h); los tres escenarios resultaron Parciales**. Las decisiones de la cliente están en `docs/requisitos/CR-03_decisiones_cliente_2026-12-14.md`. No hay foto de la hoja ni acta; usar la hoja de cada carpeta en la re-validación.
