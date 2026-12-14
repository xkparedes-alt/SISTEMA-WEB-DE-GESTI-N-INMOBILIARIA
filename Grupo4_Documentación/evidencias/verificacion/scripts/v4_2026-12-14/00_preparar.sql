-- =====================================================================
-- Grupo 4 · Sistema Web de Gestión Inmobiliaria · Verificación (RV)
-- 00_preparar.sql  — utilidades temporales de la sesión de prueba
-- No crea objetos permanentes: todo vive en pg_temp y desaparece al
-- cerrar la sesión. Cada script CV deja la base como estaba (ROLLBACK
-- interno); solo pueden quedar huecos en secuencias de id.
-- Ejecutar en la base "inmobiliaria" de desarrollo (PostgreSQL local)
-- o en la VM Ubuntu 22.04. NUNCA en el servidor de producción.
-- =====================================================================
SET search_path TO inmo, public;

CREATE TEMP TABLE IF NOT EXISTS resultado_cv (
  caso text, prueba text, requisito text, esperado text,
  obtenido text, veredicto text, ejecutado timestamptz DEFAULT clock_timestamp());

-- vv(sql, id_usuario, usar_rol_app): ejecuta una sentencia y devuelve
-- su resultado como texto, o "ERROR <sqlstate>: <mensaje>" si falla.
-- Con usar_rol_app = true se ejecuta como app_inmobiliaria, para que
-- se apliquen las políticas RLS igual que en la aplicación.
CREATE OR REPLACE FUNCTION pg_temp.vv(p_sql text, p_uid int DEFAULT NULL, p_app boolean DEFAULT false)
RETURNS text LANGUAGE plpgsql AS $f$
DECLARE v text; n bigint;
BEGIN
  PERFORM set_config('app.id_usuario', COALESCE(p_uid::text, ''), true);
  IF p_app THEN EXECUTE 'SET LOCAL ROLE app_inmobiliaria'; END IF;
  IF p_sql ~* '^\s*(select|with)' THEN
    EXECUTE p_sql INTO v;
  ELSE
    EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := 'OK filas=' || n;
  END IF;
  IF p_app THEN EXECUTE 'RESET ROLE'; END IF;
  RETURN COALESCE(v, '(nulo)');
EXCEPTION WHEN OTHERS THEN
  RETURN 'ERROR ' || SQLSTATE || ': ' || SQLERRM;
END $f$;
