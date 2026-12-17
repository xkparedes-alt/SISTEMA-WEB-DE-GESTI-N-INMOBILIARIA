# Sistema Web de Gestión Inmobiliaria

**Grupo 4** · Ingeniería en Software · ESPE · Modelos de Procesos de Desarrollo de Software

Aplicación web para que uno o varios propietarios controlen sus inmuebles en renta tradicional y temporal: portafolio, contratos en PDF, comisiones de administradores externos, inventario, ingresos y egresos, y reportes de utilidad neta.

Toda la documentación está en la carpeta [`Grupo4_Documentación/`](Grupo4_Documentación/). Los documentos entregados citan sus rutas, por lo que esa carpeta y sus subcarpetas conservan su nombre.

## Entregables vigentes

| Actividad | Documento | Ubicación |
|---|---|---|
| Análisis | `Grupo4_DAS.pdf` (Documento de Análisis del Sistema) | `Grupo4_Documentación/docs/analisis/` |
| Arquitectura y diseño | `Grupo4_DADS.pdf` (Documento de Arquitectura y Diseño) | `Grupo4_Documentación/docs/diseno/` |
| Cambios aprobados por la cliente | `CR-03` (14/12/2026) | `Grupo4_Documentación/docs/requisitos/` |
| Verificación (ISO/IEC/IEEE 12207:2026 §6.4.9) | `Grupo4_RV.pdf` v0.4 | `Grupo4_Documentación/docs/verificacion_validacion/` |
| Validación (ISO/IEC/IEEE 12207:2026 §6.4.11) | `Grupo4_RVAL.pdf` v0.4 | `Grupo4_Documentación/docs/verificacion_validacion/` |

## Estructura del repositorio

```
Grupo4_Documentación/
├── README.txt                 Notas de la Actividad 2 y pendientes por confirmar
├── docs/
│   ├── analisis/              DAS (.docx y .pdf)
│   ├── diseno/                DADS (.docx y .pdf)
│   │   ├── diagramas/         Componentes, despliegue, secuencia y modelo de datos
│   │   └── ui/                Wireframes PANT-01 a PANT-07
│   ├── requisitos/            Decisiones de la cliente (CR-03)
│   └── verificacion_validacion/   RV y RVAL
├── modelos/                   Diagramas de análisis
│   ├── contexto/              Contexto del sistema
│   ├── casos_uso/             Casos de uso global
│   ├── actividades/           Diagramas de actividades
│   └── dominio/               Modelo conceptual
├── db/                        Esquema PostgreSQL y migraciones
└── evidencias/
    ├── diseno/                Boceto manuscrito del MER
    ├── verificacion/          Listas de inspección, scripts y resultados (CV-01 a CV-09)
    └── validacion/            Escenarios de validación con la cliente (EV-01 a EV-03)
```

## Catálogo de diagramas

Todos los `.drawio` se abren y editan en [diagrams.net](https://app.diagrams.net).

| Código | Diagrama | Archivo |
|---|---|---|
| DAS-01 | Contexto operativo del sistema | `modelos/contexto/DAS-01_Contexto.drawio` |
| UC-00 | Casos de uso y actores | `modelos/casos_uso/UC-00_Casos_Uso_Global.drawio` |
| DA-01 | Registrar contrato y documento PDF | `modelos/actividades/DA-01_Contratos.drawio` |
| DA-02 | Registrar informe mensual y liquidar comisión | `modelos/actividades/DA-02_Liquidaciones_Comisiones.drawio` |
| DA-03 | Registrar movimientos y respetar el cierre de período | `modelos/actividades/DA-03_Ingresos_Egresos.drawio` |
| DAS-02 | Modelo conceptual del dominio | `modelos/dominio/DAS-02_Modelo_Conceptual.drawio` |
| DCOMP-01 | Arquitectura lógica por capas y componentes | `docs/diseno/diagramas/DCOMP-01_Componentes.drawio` |
| DD-01 | Despliegue (un servidor, servicios Docker) | `docs/diseno/diagramas/DD-01_Despliegue.pdf` |
| DS-01 | Secuencia de la liquidación mensual | `docs/diseno/diagramas/DS-01_Liquidacion_Secuencia.drawio` |
| MER-01 | Modelo entidad-relación (lógico y físico) | `docs/diseno/diagramas/MER-01_*.drawio`, `G4_entidad-relacion*.drawio` |
| PANT-01 a 07 | Wireframes: portafolio, contratos, inventario, movimientos, comisiones, reportes y rentabilidad | `docs/diseno/ui/` |

## Base de datos

El esquema vigente y probado es `db/inmo_esquema.sql` (versión 05, 14/12/2026). Los cambios aplicados están en `db/migraciones/`. Detalle en [`Grupo4_Documentación/db/README.md`](Grupo4_Documentación/db/README.md).

## Evidencias

Cómo reproducir las pruebas de verificación y qué contiene cada carpeta: [`Grupo4_Documentación/evidencias/README.md`](Grupo4_Documentación/evidencias/README.md).

## Estado

Los asuntos pendientes de confirmar con la docente y lo que no debe declararse como aprobado están en [`Grupo4_Documentación/README.txt`](Grupo4_Documentación/README.txt).
