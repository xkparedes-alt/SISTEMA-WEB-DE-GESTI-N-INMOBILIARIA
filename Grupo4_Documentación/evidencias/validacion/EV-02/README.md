# EV-02 · Registro, vencimiento y terminación de contratos de arrendamiento

**Estado: EJECUTADO · resultado PARCIAL.** Sesión del lunes 14/12/2026, 08:00, ≈ 1 h, con la Ing. Eleana Jerez Villota (cliente simulada) y los cuatro integrantes del grupo; revisión y ejecución del escenario.

**Lo que se registró:** La cliente decidió: plazo mínimo de 2 años en vivienda o penalización; garantía máxima de 2 cánones; cédula (10), RUC (13) o pasaporte; avisos a 60, 30 y 15 días (a 15 días: inquilino, propietario y administrador externo); incluir los recibos del propietario al inquilino. Sin respuesta sobre PD-08.

**Seguimiento:** CR-03 puntos 2–5 y 7 → migración 04 → CV-07 T12–T14, T20–T22; CV-08 T19. Pendiente: re-validar con la cliente la versión corregida.

**Evidencia:** no se tomó foto de la hoja ni se levantó acta. Las decisiones están en `Grupo4_Documentación/docs/requisitos/CR-03_decisiones_cliente_2026-12-14.md`. Para la re-validación, usar la hoja de abajo y guardar su foto en esta carpeta.

*La sección siguiente es la preparación original del escenario y la hoja en blanco para la próxima sesión.*

| Campo | Contenido |
|---|---|
| Módulo | 3 · Contratos |
| Trazabilidad | ST-01, ST-02 · HU-04, HU-05 · UC-03 · DA-01 · RF-10 a RF-15 · RN-02, RN-14 · P-09 |
| Participante prevista | Ing. Eleana Jerez Villota (docente como cliente simulada) |
| Observador / registro | Tnte. Paredes Ximena / Subt. Cabezas Kevin |
| Objeto validado | Prototipo(s) de baja fidelidad, no aprobados, y resultados reales de la base de datos (RV v0.2, caso CV-07) |
| Datos ficticios | Arrendatario ficticio (cédula 9999999901); contrato de vivienda por 12 meses, canon $500,00, garantía de un canon; segundo contrato con garantía de tres cánones; aviso de vencimiento a 90 días (vista v_contratos_por_vencer). |
| Lo que muestra la base hoy | Resultado real de la base (RV v0.2, 14/12/2026): acepta un contrato de vivienda de 12 meses y lo marca con una alerta de plazo menor a 24 meses; rechaza una garantía de tres cánones y una cédula inválida (reglas pendientes de confirmar); marca como vencido un contrato con fecha pasada; exige fecha y motivo para terminar; la lista de contratos por vencer usa los días configurados (90 por defecto). |
| Criterio de éxito propuesto | La participante completa el recorrido de PANT-02, entiende el aviso de vencimiento y decide si se mantienen o se eliminan las reglas de plazo mínimo y garantía máxima. |
| Incidencias relacionadas | INC-05 (RV, garantía y cédula); cierre de PD-02 y PD-08 |

**Limitación:** se valida un prototipo y reglas de la base de datos, no un sistema funcional. Un resultado favorable no equivale a validar el producto completo.

## Material para la sesión
- `Grupo4_Documentación/docs/diseno/ui/PANT-02_Contratos.drawio`
- Resultados reales de la base: `EV-02_resultados_base_de_datos.tsv` (RV v0.3, tercera ejecución del 14/12/2026, después del CR-03).
- Para mostrarlos en vivo: `Grupo4_Documentación/evidencias/verificacion/scripts/v2_2026-12-14/00_preparar.sql` y `CV-07_reglas_contratos_informes.sql` en pgAdmin (datos ficticios, se revierten al terminar).

## Hoja de registro (llenar durante la sesión)
Fecha y hora: ______________ Duración: ______ Lugar o medio: ______________

1. Leer el objetivo y el criterio de éxito propuesto.
   - ¿La participante lo confirma? Sí / No. Ajuste acordado: ________________________________
2. Recorra PANT-02 como si registrara un contrato de vivienda de 12 meses y adjuntara el PDF firmado.
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
3. La base acepta contratos de vivienda de 12 meses con una alerta, porque la Ley de Inquilinato reconoce al inquilino una permanencia mínima de dos años. ¿Basta la alerta o el sistema debe impedir plazos menores a 24 meses? (P-09: «uno o dos años»)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
4. La base limita la garantía a dos cánones (tope previsto en la reforma a la Ley de Inquilinato). ¿Se mantiene esa regla?
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
5. ¿Con cuántos días de anticipación quiere el aviso de vencimiento y quién lo recibe? (PD-02)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________
6. Cuando un contrato termina antes de tiempo, ¿qué datos debe registrar? ¿Cómo se devuelve la garantía? (RF-14, PD-08)
   - Respuesta: ______________________________________________
   - Dudas, errores o tiempo: _________________________________

**Opinión de la participante (cita breve o síntesis fiel):**
_____________________________________________________________________

**Resultado:** Satisface / Parcial / No satisface   (marcar uno)

**Mejoras o solicitudes (con INC o CR que asigne el equipo):**
_____________________________________________________________________

Firma o confirmación de la participante (opcional): ______________

## Después de la sesión
Guardar en esta carpeta: la hoja llena (foto o escaneo) como `EV-02_hoja_registro.pdf` o `.jpg`, las notas y, si las hay, capturas o grabación con permiso de la participante. Luego actualizar la ficha EV-02 del RVAL.
