# EV-01 · Liquidación mensual y comisión del administrador externo

**Estado: NO EJECUTADO.** La sesión con la participante todavía no se ha realizado. Este archivo contiene la preparación real del escenario; los campos con líneas se llenan durante la sesión y no deben completarse con supuestos.

| Campo | Contenido |
|---|---|
| Módulo | 2 · Informes y comisiones |
| Trazabilidad | ST-01, ST-04 · HU-10, HU-11 · UC-06, UC-07 · DA-02 · DS-01 · RF-24 a RF-27 · RN-04, RN-05, RN-07 |
| Participante prevista | Ing. Eleana Jerez Villota (docente como cliente simulada) |
| Observador / registro | Tnte. Paredes Ximena / Subt. Cabezas Kevin |
| Objeto validado | Prototipo(s) de baja fidelidad, no aprobados, y resultados reales de la base de datos (RV v0.1, caso CV-05) |
| Datos ficticios | Propiedad temporal ficticia VV-T01; contrato de administración al 30 %; informe Airbnb de marzo: 5 reservas, 12 noches, $1 000,00; egreso de mantenimiento $150,00. |
| Lo que muestra la base hoy | Resultado real de la base (RV, 13/12/2026): comisión $300,00; utilidad neta $550,00. El administrador del sistema no puede registrar el informe (CV-07 T10); una propiedad temporal sin contrato no puede registrarlo (T11); un contrato vencido sigue generando comisión (T17). |
| Criterio de éxito propuesto | La participante identifica la comisión de $300,00 y la utilidad de $550,00 sin ayuda, reconoce el flujo de PANT-05 como útil y responde PD-01 y PD-13. |
| Incidencias relacionadas | INC-06, INC-07 (RV); cierre de PD-01 y PD-13 |

**Limitación:** se valida un prototipo y reglas de la base de datos, no un sistema funcional. Un resultado favorable no equivale a validar el producto completo.

## Material para la sesión
- `Grupo4_Documentación/docs/diseno/ui/PANT-05_Comisiones.drawio`
- Resultados reales de la base: `EV-01_resultados_base_de_datos.tsv` (copiados del RV, ejecución del 13/12/2026).
- Para mostrarlos en vivo: `Grupo4_Documentación/evidencias/verificacion/scripts/00_preparar.sql` y `CV-05_calculos.sql` en pgAdmin (datos ficticios, se revierten al terminar).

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
5. Si una propiedad temporal no tiene administrador externo, ¿cómo debe tratarse? (PD-13, RN-04)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
6. ¿Quién debe poder registrar el informe mensual: usted, el administrador del sistema, ambos? (RN-07)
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
