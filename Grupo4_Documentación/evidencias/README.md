# Evidencias de verificación y validación · Grupo 4

## Verificación (Grupo4_RV)
- `Grupo4_Documentación/evidencias/verificacion/scripts/`: scripts SQL reproducibles. Orden: `00_preparar.sql` y luego `CV-05_calculos.sql`, `CV-06_cierre_mes.sql`, `CV-07_reglas_contratos_informes.sql`, `CV-08_roles_aislamiento.sql`; o todo junto con `99_ejecutar_todo.sql`.
- Cómo ejecutar: pgAdmin 4 → base `inmobiliaria` → Query Tool → pegar el script → F5. El resultado aparece en la grilla; copiarlo (Ctrl+A, Ctrl+C) a un `.tsv` y guardar una captura.
- Los scripts usan datos sintéticos (id 990001 en adelante, códigos VV-xx, periodos 2031–2033) y revierten todo al terminar. Solo avanzan las secuencias de id_informe e id_movimiento.
- Ejecutar solo en el equipo local o en la VM Ubuntu 22.04. **Nunca en el servidor de producción.**
- `CV-0X/CV-0X_resultado.tsv`: grilla real del 13/12/2026 (23:49–23:50, UTC−5), PostgreSQL 18.7, equipo de Tnte. Paredes Ximena. Ejecutado con apoyo del asistente de IA Claude por control remoto autorizado.
- `comun/`: capturas de pgAdmin de la ejecución y de la comprobación sin residuos.
- `CV-01` a `CV-04`: listas de inspección documental. `CV-09`: pendiente.

## Validación (Grupo4_RVAL)
- `Grupo4_Documentación/evidencias/validacion/Guion_y_hoja_de_registro_EV.md`: guion de la sesión y hoja para anotar lo observado.
- `Grupo4_Documentación/evidencias/validacion/EV-0X/README.md`: ficha de preparación de cada escenario (trazabilidad, material, datos ficticios, criterio propuesto) y hoja de registro específica.
- `EV-0X_resultados_base_de_datos.tsv`: resultados reales de la base que se muestran en la sesión.
- Estado actual: los tres escenarios están **sin ejecutar**. Después de la sesión, guardar en cada carpeta la hoja llena, notas y capturas, y actualizar el RVAL.
