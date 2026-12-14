# EV-01 · Liquidación mensual y comisión del administrador externo

**Estado: EJECUTADO · resultado PARCIAL.** Sesión del lunes 14/12/2026, 08:00, ≈ 1 h, con la Ing. Eleana Jerez Villota (cliente simulada) y los cuatro integrantes del grupo; revisión y ejecución del escenario.

**Lo que se registró:** La cliente decidió que la comisión se calcula descontando las tarifas de limpieza y de la plataforma (PD-01). No se registraron respuestas sobre PD-13 ni RN-07.

**Seguimiento:** CR-03 punto 1 → migración 04 → CV-05 T15 (base 850,00; comisión 255,00). Pendiente: re-validar con la cliente la versión corregida.

**Evidencia:** no se tomó foto de la hoja ni se levantó acta. Las decisiones están en `Grupo4_Documentación/docs/requisitos/CR-03_decisiones_cliente_2026-12-14.md`. Para la re-validación, usar la hoja de abajo y guardar su foto en esta carpeta.

*La sección siguiente es la preparación original del escenario y la hoja en blanco para la próxima sesión.*

| Campo | Contenido |
|---|---|
| Módulo | 2 · Informes y comisiones |
| Trazabilidad | ST-01, ST-04 · HU-10, HU-11 · UC-06, UC-07 · DA-02 · DS-01 · RF-24 a RF-27 · RN-04, RN-05, RN-07 |
| Participante prevista | Ing. Eleana Jerez Villota (docente como cliente simulada) |
| Observador / registro | Tnte. Paredes Ximena / Subt. Cabezas Kevin |
| Objeto validado | Prototipo(s) de baja fidelidad, no aprobados, y resultados reales de la base de datos (RV v0.2, caso CV-05) |
| Datos ficticios | Propiedad temporal ficticia VV-T01; contrato de administración al 30 %; informe Airbnb de marzo: 5 reservas, 12 noches, $1 000,00; egreso de mantenimiento $150,00. |
| Lo que muestra la base hoy | Resultado real de la base (RV v0.2, 14/12/2026): comisión $300,00 y utilidad neta $550,00; el propietario o el administrador registran el informe y el asistente no; sin contrato de administración vigente en el periodo, el informe se registra con comisión $0,00 y sin egreso; el informe guarda su origen. |
| Criterio de éxito propuesto | La participante identifica la comisión de $300,00 y la utilidad de $550,00 sin ayuda, reconoce el flujo de PANT-05 como útil y responde PD-01 y PD-13. |
| Incidencias relacionadas | Cierre de PD-01 y PD-13 (INC-06 e INC-07 ya corregidas en la base) |

**Limitación:** se valida un prototipo y reglas de la base de datos, no un sistema funcional. Un resultado favorable no equivale a validar el producto completo.

## Material para la sesión
- `Grupo4_Documentación/docs/diseno/ui/PANT-05_Comisiones.drawio`
- Resultados reales de la base: `EV-01_resultados_base_de_datos.tsv` (RV v0.3, tercera ejecución del 14/12/2026, después del CR-03).
- Para mostrarlos en vivo: `Grupo4_Documentación/evidencias/verificacion/scripts/v2_2026-12-14/00_preparar.sql` y `CV-05_calculos.sql` en pgAdmin (datos ficticios, se revierten al terminar).

## Hoja de registro (llenar durante la sesión)
Fecha y hora: ______________ Duración: ______ Lugar o medio: ______________

1. Leer el objetivo y el criterio de éxito propuesto.
   - ¿La participante lo confirma? Sí / No. Ajuste acordado: ________________________________
2. ¿Dónde registraría el informe del mes en PANT-05? ¿Qué datos le pedirían?
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
3. Sin ayuda: ¿cuánto cobra el administrador externo y cuánto le queda a usted?
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
4. ¿La comisión se calcula sobre el total de reservas o sobre el neto de tarifas de plataforma y limpieza? (PD-01)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
5. Si una propiedad temporal no tiene administrador externo, hoy se registra el informe sin comisión. ¿Es correcto? (PD-13, RN-04)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
6. Hoy registran el informe usted o el administrador del sistema, y el asistente no. ¿Está de acuerdo? (RN-07)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________

**Opinión de la participante (cita breve o síntesis fiel):**
_____________________________________________________________________

**Resultado:** Satisface / Parcial / No satisface   (marcar uno)

**Mejoras o solicitudes (con INC o CR que asigne el equipo):**
_____________________________________________________________________

Firma o confirmación de la participante (opcional): ______________

## Después de la sesión
Guardar en esta carpeta: la hoja llena (foto o escaneo) como `EV-01_hoja_registro.pdf` o `.jpg`, las notas y, si las hay, capturas o grabación con permiso de la participante. Luego actualizar la ficha EV-01 del RVAL.
