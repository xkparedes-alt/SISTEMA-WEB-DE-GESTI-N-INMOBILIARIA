# EV-03 · Reporte mensual, cierre de mes y rentabilidad de la inversión

**Estado: NO EJECUTADO.** La sesión con la participante todavía no se ha realizado. Este archivo contiene la preparación real del escenario; los campos con líneas se llenan durante la sesión y no deben completarse con supuestos.

| Campo | Contenido |
|---|---|
| Módulo | 6 · Reportes y cierre; 7 · Valor agregado |
| Trazabilidad | ST-01 · HU-12, HU-15, HU-16 · UC-08, UC-09 · DA-03 · RF-28, RF-34, RF-35, RF-36 a RF-38 · RN-09, RN-11 |
| Participante prevista | Ing. Eleana Jerez Villota (docente como cliente simulada) |
| Observador / registro | Tnte. Paredes Ximena / Subt. Cabezas Kevin |
| Objeto validado | Prototipo(s) de baja fidelidad, no aprobados, y resultados reales de la base de datos (RV v0.2, caso CV-06) |
| Datos ficticios | Ingresos $1 000,00, comisión $300,00, egresos $150,00 (utilidad $550,00); ejemplo del SRS para rentabilidad: inversión 80 000 + 5 000 + 3 000 = $88 000 y utilidad anual $8 800 (10,00 %). |
| Lo que muestra la base hoy | Resultado real de la base (RV v0.2, 14/12/2026): utilidad neta $550,00; inversión total $88 000,00 y rentabilidad 10,00 %; el propietario o el administrador cierran el mes de cada propietario; el mes cerrado bloquea crear, modificar, eliminar y mover movimientos; cada cierre queda en el historial y la bitácora. |
| Criterio de éxito propuesto | La participante interpreta correctamente la utilidad y la rentabilidad, confirma que el cierre protege sus datos y decide quién cierra el mes y cómo se corrige un error después del cierre. |
| Incidencias relacionadas | Cierre de PD-05 (reapertura); INC-08 e INC-09 ya corregidas en la base |

**Limitación:** se valida un prototipo y reglas de la base de datos, no un sistema funcional. Un resultado favorable no equivale a validar el producto completo.

## Material para la sesión
- `Grupo4_Documentación/docs/diseno/ui/PANT-06_Reportes.drawio`
- `Grupo4_Documentación/docs/diseno/ui/PANT-07_Rentabilidad.drawio`
- Resultados reales de la base: `EV-03_resultados_base_de_datos.tsv` (copiados del RV v0.2, ejecución del 14/12/2026).
- Para mostrarlos en vivo: `Grupo4_Documentación/evidencias/verificacion/scripts/v2_2026-12-14/00_preparar.sql` y `CV-06_cierre_mes.sql` en pgAdmin (datos ficticios, se revierten al terminar).

## Hoja de registro (llenar durante la sesión)
Fecha y hora: ______________ Duración: ______ Lugar o medio: ______________

1. Leer el objetivo y el criterio de éxito propuesto.
   - ¿La participante lo confirma? Sí / No. Ajuste acordado: ________________________________
2. Lea en PANT-06 la utilidad del mes y explique de dónde sale.
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
3. Hoy cierran el mes usted o el administrador del sistema, y el cierre es por propietario. ¿Está de acuerdo? (HU-15)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
4. Si descubre un error en un mes ya cerrado, ¿cómo quiere corregirlo? (PD-05)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
5. Interprete en PANT-07 la rentabilidad del 10,00 % (8 800 / 88 000). ¿Le sirve para decidir?
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________

**Opinión de la participante (cita breve o síntesis fiel):**
_____________________________________________________________________

**Resultado:** Satisface / Parcial / No satisface   (marcar uno)

**Mejoras o solicitudes (con INC o CR que asigne el equipo):**
_____________________________________________________________________

Firma o confirmación de la participante (opcional): ______________

## Después de la sesión
Guardar en esta carpeta: la hoja llena (foto o escaneo) como `EV-03_hoja_registro.pdf` o `.jpg`, las notas y, si las hay, capturas o grabación con permiso de la participante. Luego actualizar la ficha EV-03 del RVAL.
