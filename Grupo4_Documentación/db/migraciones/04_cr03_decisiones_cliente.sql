-- =====================================================================
-- Grupo 4 · Migración 04 · 14/12/2026 · CR-03: decisiones de la cliente
-- (Ing. Eleana Jerez Villota, sesión del 14/12/2026)
--  1. PD-01: comisión sobre el neto (monto − tarifa de plataforma − limpieza)
--  2. Vivienda: plazo mínimo 24 meses; si es menor, penalización obligatoria
--  3. Garantía máxima de dos cánones (se mantiene)
--  4. Identificación del arrendatario: cédula (10), RUC (13) o pasaporte
--  5. Recibos de pago del canon (propietario → inquilino) dentro del alcance
--  6. PD-05: reapertura de un mes cerrado, solo el administrador del sistema
--  7. PD-02: avisos a 60, 30 y 15 días (a 15 días: inquilino, propietario
--     y administrador externo)
--  8. PD-07: el rol es CONTADOR (no asistente); lo asigna el propietario y
--     registra ingresos, egresos y pagos (recibos) de sus propiedades
-- =====================================================================
BEGIN;
SET LOCAL search_path TO inmo, public;

-- ---------- 8. Rol CONTADOR asignado por el propietario ----------
DROP POLICY IF EXISTS mov_insert ON movimientos;
DROP POLICY IF EXISTS mov_update ON movimientos;
DROP POLICY IF EXISTS mov_delete ON movimientos;
DROP FUNCTION IF EXISTS es_asistente_de(integer, modulo_sistema);
DROP TABLE IF EXISTS usuario_modulo;
DROP FUNCTION IF EXISTS tiene_modulo(modulo_sistema);
DROP FUNCTION IF EXISTS fn_valida_modulo_asistente();
DROP TYPE IF EXISTS modulo_sistema;

ALTER TYPE rol_usuario RENAME VALUE 'ASISTENTE' TO 'CONTADOR';
ALTER TABLE propiedades RENAME COLUMN id_asistente TO id_contador;
ALTER INDEX IF EXISTS ix_prop_asistente RENAME TO ix_prop_contador;
ALTER POLICY usr_select_asistentes ON usuarios RENAME TO usr_select_contadores;
UPDATE usuarios SET usuario = replace(usuario, 'asistente', 'contador') WHERE usuario LIKE 'asistente%';

CREATE OR REPLACE FUNCTION es_contador_de(p integer) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'inmo' AS $$
  SELECT app_rol() = 'CONTADOR' AND EXISTS (SELECT 1 FROM propiedades WHERE id_propiedad = p AND id_contador = app_usuario())
$$;
CREATE OR REPLACE FUNCTION puede_ver_propiedad(p integer) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'inmo' AS $$
  SELECT es_admin() OR EXISTS (
    SELECT 1 FROM propiedades x WHERE x.id_propiedad = p
      AND ((app_rol() = 'PROPIETARIO' AND x.id_propietario = app_usuario())
        OR (app_rol() = 'CONTADOR'    AND x.id_contador    = app_usuario())))
$$;
CREATE OR REPLACE FUNCTION fn_valida_roles_propiedad() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT rol FROM inmo.usuarios WHERE id_usuario = NEW.id_propietario) <> 'PROPIETARIO' THEN
    RAISE EXCEPTION 'El usuario % no tiene rol PROPIETARIO', NEW.id_propietario;
  END IF;
  IF NEW.id_contador IS NOT NULL AND (SELECT rol FROM inmo.usuarios WHERE id_usuario = NEW.id_contador) <> 'CONTADOR' THEN
    RAISE EXCEPTION 'El usuario % no tiene rol CONTADOR', NEW.id_contador;
  END IF;
  RETURN NEW;
END $$;
CREATE POLICY mov_insert ON movimientos FOR INSERT
  WITH CHECK ((es_admin() OR es_contador_de(id_propiedad)) AND registrado_por = app_usuario());
CREATE POLICY mov_update ON movimientos FOR UPDATE
  USING (es_admin() OR es_contador_de(id_propiedad)) WITH CHECK (es_admin() OR es_contador_de(id_propiedad));
CREATE POLICY mov_delete ON movimientos FOR DELETE
  USING (es_admin() OR es_contador_de(id_propiedad));

-- ---------- 5. Recibos: el contador también registra pagos ----------
DROP POLICY IF EXISTS rec_write ON recibos;
CREATE POLICY rec_write ON recibos FOR ALL
  USING (es_admin() OR es_dueno(id_propiedad) OR es_contador_de(id_propiedad))
  WITH CHECK (es_admin() OR es_dueno(id_propiedad) OR es_contador_de(id_propiedad));
CREATE OR REPLACE FUNCTION fn_valida_recibo() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM contratos_arriendo WHERE id_contrato = NEW.id_contrato
                 AND id_propiedad = NEW.id_propiedad AND id_arrendatario = NEW.id_arrendatario) THEN
    RAISE EXCEPTION 'El recibo no corresponde al contrato, la propiedad y el arrendatario indicados';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_valida_recibo BEFORE INSERT OR UPDATE ON recibos FOR EACH ROW EXECUTE FUNCTION fn_valida_recibo();
CREATE TRIGGER tg_aud_recibos AFTER INSERT OR UPDATE OR DELETE ON recibos FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_recibo');

-- ---------- 4. Identificación del arrendatario ----------
ALTER TABLE arrendatarios DROP CONSTRAINT IF EXISTS arrendatarios_cedula_check;
ALTER TABLE arrendatarios RENAME COLUMN cedula TO identificacion;
ALTER TABLE arrendatarios ALTER COLUMN identificacion TYPE varchar(20) USING trim(identificacion);
ALTER TABLE arrendatarios RENAME CONSTRAINT arrendatarios_cedula_key TO arrendatarios_identificacion_key;
ALTER TABLE arrendatarios ADD COLUMN tipo_identificacion varchar(10) NOT NULL DEFAULT 'CEDULA'
  CHECK (tipo_identificacion IN ('CEDULA', 'RUC', 'PASAPORTE'));
ALTER TABLE arrendatarios ADD CONSTRAINT ck_identificacion CHECK (
     (tipo_identificacion = 'CEDULA'    AND identificacion ~ '^[0-9]{10}$')
  OR (tipo_identificacion = 'RUC'       AND identificacion ~ '^[0-9]{13}$')
  OR (tipo_identificacion = 'PASAPORTE' AND identificacion ~ '^[A-Z0-9]{5,20}$'));

-- ---------- 2. Plazo mínimo de vivienda y penalización ----------
ALTER TABLE contratos_arriendo ADD COLUMN penalizacion numeric(14,2) CHECK (penalizacion >= 0);
ALTER TABLE contratos_arriendo ADD CONSTRAINT ck_plazo_vivienda_penalizacion
  CHECK (destino <> 'VIVIENDA' OR plazo_meses >= 24 OR COALESCE(penalizacion, 0) > 0) NOT VALID;

-- ---------- 1. PD-01: comisión sobre el neto ----------
ALTER TABLE informes_mensuales DROP COLUMN comision;
ALTER TABLE informes_mensuales
  ADD COLUMN tarifa_plataforma numeric(14,2) NOT NULL DEFAULT 0 CHECK (tarifa_plataforma >= 0),
  ADD COLUMN tarifa_limpieza   numeric(14,2) NOT NULL DEFAULT 0 CHECK (tarifa_limpieza >= 0);
ALTER TABLE informes_mensuales ADD CONSTRAINT ck_tarifas_menores_monto CHECK (tarifa_plataforma + tarifa_limpieza <= monto_generado);
ALTER TABLE informes_mensuales
  ADD COLUMN base_comision numeric(14,2) GENERATED ALWAYS AS (monto_generado - tarifa_plataforma - tarifa_limpieza) STORED,
  ADD COLUMN comision numeric(14,2) GENERATED ALWAYS AS (round((monto_generado - tarifa_plataforma - tarifa_limpieza) * porcentaje / 100, 2)) STORED;

DROP FUNCTION IF EXISTS fn_registrar_informe(integer, plataforma_renta, date, integer, integer, numeric, text, text);
CREATE FUNCTION fn_registrar_informe(p_propiedad integer, p_plataforma plataforma_renta, p_periodo date,
       p_reservas integer, p_noches integer, p_monto numeric, p_ruta text,
       p_origen text DEFAULT 'ADMINISTRADOR_EXTERNO', p_tarifa_plataforma numeric DEFAULT 0, p_tarifa_limpieza numeric DEFAULT 0)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
DECLARE v_ini date := date_trunc('month', p_periodo::timestamp)::date;
        v_fin date := (date_trunc('month', p_periodo::timestamp) + interval '1 month - 1 day')::date;
        v_pct numeric := 0; v_contrato int; v_id int; v_com numeric;
BEGIN
  IF NOT (es_admin() OR es_dueno(p_propiedad)) THEN
    RAISE EXCEPTION 'Solo el propietario o el administrador del sistema registran el informe mensual (RN-07)';
  END IF;
  IF (SELECT modalidad FROM propiedades WHERE id_propiedad = p_propiedad) IS DISTINCT FROM 'TEMPORAL' THEN
    RAISE EXCEPTION 'El informe mensual solo se registra para propiedades en renta temporal (RF-24)';
  END IF;
  SELECT c.id_contrato_adm, c.porcentaje_comision INTO v_contrato, v_pct
    FROM contratos_administracion c JOIN contrato_admin_propiedad cp USING (id_contrato_adm)
   WHERE cp.id_propiedad = p_propiedad AND c.fecha_inicio <= v_fin AND COALESCE(c.fecha_terminacion, c.fecha_fin) >= v_ini
   ORDER BY c.fecha_inicio DESC LIMIT 1;
  v_pct := COALESCE(v_pct, 0);
  INSERT INTO informes_mensuales (id_propiedad, plataforma, periodo, reservas, noches, monto_generado, porcentaje, ruta_archivo,
                                  cargado_por, origen, id_contrato_adm, tarifa_plataforma, tarifa_limpieza)
  VALUES (p_propiedad, p_plataforma, v_ini, p_reservas, p_noches, p_monto, v_pct, p_ruta, app_usuario(), p_origen, v_contrato,
          COALESCE(p_tarifa_plataforma, 0), COALESCE(p_tarifa_limpieza, 0))
  RETURNING id_informe, comision INTO v_id, v_com;
  INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, descripcion, id_informe, registrado_por)
  VALUES (p_propiedad, v_fin, 'INGRESO', 'Renta temporal', p_monto, 'Informe ' || p_plataforma, v_id, app_usuario());
  IF COALESCE(p_tarifa_plataforma, 0) > 0 THEN
    INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, descripcion, id_informe, registrado_por)
    VALUES (p_propiedad, v_fin, 'EGRESO', 'Tarifa de plataforma', p_tarifa_plataforma, 'Informe ' || p_plataforma, v_id, app_usuario());
  END IF;
  IF COALESCE(p_tarifa_limpieza, 0) > 0 THEN
    INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, descripcion, id_informe, registrado_por)
    VALUES (p_propiedad, v_fin, 'EGRESO', 'Limpieza', p_tarifa_limpieza, 'Informe ' || p_plataforma, v_id, app_usuario());
  END IF;
  IF v_com > 0 THEN
    INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, descripcion, id_informe, registrado_por)
    VALUES (p_propiedad, v_fin, 'EGRESO', 'Comisión administrador', v_com, v_pct || ' % sobre el neto', v_id, app_usuario());
  END IF;
  RETURN v_id;
END $$;

-- ---------- 6. PD-05: reapertura por el administrador del sistema ----------
CREATE OR REPLACE FUNCTION fn_reabrir_mes(p_periodo date, p_propietario integer, p_motivo text) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
BEGIN
  IF NOT es_admin() THEN
    RAISE EXCEPTION 'Solo el administrador del sistema autoriza la reapertura de un mes (PD-05)';
  END IF;
  IF COALESCE(trim(p_motivo), '') = '' THEN
    RAISE EXCEPTION 'La reapertura exige un motivo';
  END IF;
  DELETE FROM cierres_mes WHERE periodo = date_trunc('month', p_periodo::timestamp)::date AND id_propietario = p_propietario;
  IF NOT FOUND THEN RAISE EXCEPTION 'El mes no está cerrado para ese propietario'; END IF;
  INSERT INTO historial_cierre_periodo (periodo, propietario_id, usuario_id, accion, motivo)
  VALUES (date_trunc('month', p_periodo::timestamp)::date, p_propietario, app_usuario(), 'REAPERTURA', p_motivo);
END $$;
REVOKE ALL ON FUNCTION fn_reabrir_mes(date, integer, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_reabrir_mes(date, integer, text) TO app_inmobiliaria;

-- ---------- 7. PD-02: avisos de vencimiento a 60, 30 y 15 días ----------
UPDATE parametros SET valor = '60,30,15',
       descripcion = 'Días de anticipación de los avisos de vencimiento (CR-03, PD-02)', fecha_actualizacion = now()
 WHERE clave = 'dias_alerta_vencimiento';

DROP VIEW IF EXISTS v_contratos_por_vencer;
CREATE VIEW v_contratos_por_vencer WITH (security_invoker = true) AS
WITH par AS (SELECT array_agg(x::int ORDER BY x::int DESC) AS dias
             FROM parametros, unnest(string_to_array(valor, ',')) x WHERE clave = 'dias_alerta_vencimiento'),
c AS (
  SELECT 'ARRENDAMIENTO'::text AS tipo, c.id_contrato AS id_contrato, c.numero, p.id_propiedad, p.codigo, p.nombre,
         a.nombres_completos AS contraparte, c.fecha_fin, (c.fecha_fin - current_date) AS dias
  FROM contratos_arriendo c JOIN propiedades p USING (id_propiedad) JOIN arrendatarios a USING (id_arrendatario)
  WHERE c.estado = 'VIGENTE'
  UNION ALL
  SELECT 'ADMINISTRACION', c.id_contrato_adm, c.numero, p.id_propiedad, p.codigo, p.nombre, x.razon_social,
         c.fecha_fin, (c.fecha_fin - current_date)
  FROM contratos_administracion c JOIN contrato_admin_propiedad cp USING (id_contrato_adm)
  JOIN propiedades p ON p.id_propiedad = cp.id_propiedad JOIN administradores_externos x USING (id_admin_externo)
  WHERE c.estado = 'VIGENTE')
SELECT c.*,
       (SELECT min(d) FROM unnest(par.dias) d WHERE c.dias <= d) AS nivel_aviso,
       CASE WHEN c.dias <= (SELECT min(d) FROM unnest(par.dias) d)
            THEN CASE c.tipo WHEN 'ARRENDAMIENTO' THEN 'INQUILINO, PROPIETARIO' ELSE 'PROPIETARIO, ADMINISTRADOR EXTERNO' END
            ELSE 'PROPIETARIO' END AS destinatarios
FROM c, par
WHERE c.dias <= par.dias[1];

CREATE TABLE avisos_vencimiento (
  id_aviso integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tipo_contrato varchar(15) NOT NULL CHECK (tipo_contrato IN ('ARRENDAMIENTO', 'ADMINISTRACION')),
  id_contrato integer NOT NULL,
  id_propiedad integer NOT NULL REFERENCES propiedades(id_propiedad),
  nivel_dias integer NOT NULL,
  destinatario varchar(25) NOT NULL CHECK (destinatario IN ('INQUILINO', 'PROPIETARIO', 'ADMINISTRADOR EXTERNO')),
  fecha_generacion timestamptz NOT NULL DEFAULT now(),
  enviado boolean NOT NULL DEFAULT false,
  UNIQUE (tipo_contrato, id_contrato, nivel_dias, destinatario));
ALTER TABLE avisos_vencimiento ENABLE ROW LEVEL SECURITY;
CREATE POLICY avi_select ON avisos_vencimiento FOR SELECT USING (puede_ver_propiedad(id_propiedad));
CREATE POLICY avi_update ON avisos_vencimiento FOR UPDATE USING (es_admin()) WITH CHECK (es_admin());
GRANT SELECT, UPDATE ON avisos_vencimiento TO app_inmobiliaria;

-- Proceso diario (backend o cron): genera los avisos pendientes; el envío lo hace el backend
CREATE OR REPLACE FUNCTION fn_generar_avisos() RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
DECLARE n int;
BEGIN
  INSERT INTO avisos_vencimiento (tipo_contrato, id_contrato, id_propiedad, nivel_dias, destinatario)
  SELECT v.tipo, v.id_contrato, v.id_propiedad, v.nivel_aviso, trim(d)
  FROM v_contratos_por_vencer v, unnest(string_to_array(v.destinatarios, ',')) d
  ON CONFLICT DO NOTHING;
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;

GRANT SELECT ON v_contratos_por_vencer TO app_inmobiliaria;
UPDATE parametros SET valor = '04 · 14/12/2026', fecha_actualizacion = now() WHERE clave = 'version_esquema';
COMMIT;
