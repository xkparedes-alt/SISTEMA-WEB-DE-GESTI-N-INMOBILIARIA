-- =====================================================================
-- Grupo 4 · Migración 2026-12-14 · Paso 1: respaldo y diagnóstico
-- Crea una copia de los datos actuales en el esquema inmo_respaldo_20261214
-- (solo datos, para poder comparar o restaurar) y muestra el diagnóstico.
-- Ejecutar SOLO en la base local de desarrollo «inmobiliaria».
-- =====================================================================
CREATE SCHEMA IF NOT EXISTS inmo_respaldo_20261214;
DO $$
DECLARE t text;
BEGIN
  FOR t IN SELECT relname FROM pg_class WHERE relnamespace = 'inmo'::regnamespace AND relkind = 'r' LOOP
    EXECUTE format('DROP TABLE IF EXISTS inmo_respaldo_20261214.%I', t);
    EXECUTE format('CREATE TABLE inmo_respaldo_20261214.%I AS TABLE inmo.%I', t, t);
  END LOOP;
END $$;

SELECT 'tabla ' || table_name AS elemento,
       (xpath('/row/c/text()', query_to_xml(format('SELECT count(*) AS c FROM inmo_respaldo_20261214.%I', table_name), false, true, '')))[1]::text AS filas
FROM information_schema.tables WHERE table_schema = 'inmo_respaldo_20261214'
UNION ALL SELECT 'rol ' || rol, count(*)::text FROM inmo.usuarios GROUP BY rol
UNION ALL SELECT 'usuario ' || usuario, rol::text FROM inmo.usuarios
UNION ALL SELECT 'egreso categoria ' || categoria, count(*)::text FROM inmo.movimientos WHERE tipo = 'EGRESO' GROUP BY categoria
UNION ALL SELECT 'cierre ' || periodo, cerrado_por::text FROM inmo.cierres_mes
UNION ALL SELECT 'contrato arriendo estado ' || estado, count(*)::text FROM inmo.contratos_arriendo GROUP BY estado
UNION ALL SELECT 'contrato adm estado ' || estado, count(*)::text FROM inmo.contratos_administracion GROUP BY estado
UNION ALL SELECT 'textos con doble codificación', (SELECT count(*) FROM inmo.movimientos WHERE categoria ~ 'Ã' OR descripcion ~ 'Ã')::text
ORDER BY 1;
