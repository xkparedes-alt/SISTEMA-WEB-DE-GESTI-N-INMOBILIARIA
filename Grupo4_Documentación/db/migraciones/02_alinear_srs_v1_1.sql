-- =====================================================================
-- Grupo 4 · Sistema Web de Gestión Inmobiliaria
-- Migración 02 · 14/12/2026 · Alinea el esquema inmo con el SRS v1.1
-- Corrige: INC-01, INC-02, INC-05 (plazo), INC-06, INC-07, INC-08,
--          INC-09, INC-10, INC-11, INC-12, INC-14, INC-17 del RV v0.1
-- Requisito previo: 01_respaldo_y_precheck.sql (copia en inmo_respaldo_20261214)
-- Ejecutar completa; si algo falla, se revierte todo (una transacción).
-- =====================================================================
BEGIN;
SET LOCAL search_path TO inmo, public;

-- ---------------------------------------------------------------------
-- 1. INC-12 · RNF-10: textos con doble codificación (ComisiÃ³n → Comisión)
-- ---------------------------------------------------------------------
ALTER TABLE movimientos DISABLE TRIGGER tg_mes_cerrado;
DO $$
DECLARE r record; n bigint;
BEGIN
  FOR r IN SELECT c.table_name, c.column_name FROM information_schema.columns c
           JOIN information_schema.tables t USING (table_schema, table_name)
           WHERE c.table_schema = 'inmo' AND t.table_type = 'BASE TABLE'
             AND c.data_type IN ('text', 'character varying', 'character')
             AND c.is_generated = 'NEVER' LOOP
    BEGIN
      EXECUTE format($f$UPDATE inmo.%I SET %I = convert_from(convert_to(%I, 'WIN1252'), 'UTF8') WHERE %I ~ '[ÃÂ][\u0080-¿]'$f$,
                     r.table_name, r.column_name, r.column_name, r.column_name);
      GET DIAGNOSTICS n = ROW_COUNT;
      IF n > 0 THEN RAISE NOTICE 'Codificación corregida: %.% (% filas)', r.table_name, r.column_name, n; END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Sin cambio en %.%: %', r.table_name, r.column_name, SQLERRM;
    END;
  END LOOP;
END $$;
ALTER TABLE movimientos ENABLE TRIGGER tg_mes_cerrado;

-- ---------------------------------------------------------------------
-- 2. INC-01 · RN-15, RF-07, RF-09: rol ASISTENTE y módulos asignados
-- ---------------------------------------------------------------------
DROP POLICY IF EXISTS mov_delete ON movimientos;
DROP POLICY IF EXISTS mov_insert ON movimientos;
DROP POLICY IF EXISTS mov_update ON movimientos;
DROP FUNCTION IF EXISTS es_contador_de(integer);

ALTER TYPE rol_usuario RENAME VALUE 'CONTADOR' TO 'ASISTENTE';
ALTER TABLE propiedades RENAME COLUMN id_contador TO id_asistente;
ALTER INDEX IF EXISTS ix_prop_contador RENAME TO ix_prop_asistente;
ALTER POLICY usr_select_contadores ON usuarios RENAME TO usr_select_asistentes;
UPDATE usuarios SET usuario = replace(usuario, 'contador', 'asistente') WHERE usuario LIKE 'contador%';

CREATE TYPE modulo_sistema AS ENUM ('PORTAFOLIO', 'CONTRATOS', 'COMISIONES', 'INVENTARIO', 'MOVIMIENTOS', 'REPORTES', 'VALOR_AGREGADO');
CREATE TABLE usuario_modulo (
  id_usuario  integer NOT NULL REFERENCES usuarios(id_usuario) ON DELETE CASCADE,
  modulo      modulo_sistema NOT NULL,
  asignado_por integer REFERENCES usuarios(id_usuario),
  fecha_asignacion timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (id_usuario, modulo));
-- Los asistentes existentes conservan el acceso que tenían como contadores (movimientos y reportes)
INSERT INTO usuario_modulo (id_usuario, modulo)
SELECT id_usuario, m FROM usuarios, unnest(ARRAY['MOVIMIENTOS', 'REPORTES']::modulo_sistema[]) m WHERE rol = 'ASISTENTE';

CREATE OR REPLACE FUNCTION fn_valida_modulo_asistente() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT rol FROM inmo.usuarios WHERE id_usuario = NEW.id_usuario) <> 'ASISTENTE' THEN
    RAISE EXCEPTION 'Solo se asignan módulos al rol asistente (RF-09)';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_modulo_asistente BEFORE INSERT OR UPDATE ON usuario_modulo FOR EACH ROW EXECUTE FUNCTION fn_valida_modulo_asistente();

CREATE OR REPLACE FUNCTION tiene_modulo(p_modulo modulo_sistema) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'inmo' AS $$
  SELECT EXISTS (SELECT 1 FROM usuario_modulo WHERE id_usuario = app_usuario() AND modulo = p_modulo)
$$;
CREATE OR REPLACE FUNCTION es_asistente_de(p integer, p_modulo modulo_sistema) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'inmo' AS $$
  SELECT app_rol() = 'ASISTENTE' AND tiene_modulo(p_modulo)
     AND EXISTS (SELECT 1 FROM propiedades WHERE id_propiedad = p AND id_asistente = app_usuario())
$$;
CREATE OR REPLACE FUNCTION puede_ver_propiedad(p integer) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'inmo' AS $$
  SELECT es_admin() OR EXISTS (
    SELECT 1 FROM propiedades x WHERE x.id_propiedad = p
      AND ((app_rol() = 'PROPIETARIO' AND x.id_propietario = app_usuario())
        OR (app_rol() = 'ASISTENTE'   AND x.id_asistente   = app_usuario())))
$$;
CREATE OR REPLACE FUNCTION fn_valida_roles_propiedad() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF (SELECT rol FROM inmo.usuarios WHERE id_usuario = NEW.id_propietario) <> 'PROPIETARIO' THEN
    RAISE EXCEPTION 'El usuario % no tiene rol PROPIETARIO', NEW.id_propietario;
  END IF;
  IF NEW.id_asistente IS NOT NULL AND (SELECT rol FROM inmo.usuarios WHERE id_usuario = NEW.id_asistente) <> 'ASISTENTE' THEN
    RAISE EXCEPTION 'El usuario % no tiene rol ASISTENTE', NEW.id_asistente;
  END IF;
  RETURN NEW;
END $$;

CREATE POLICY mov_insert ON movimientos FOR INSERT
  WITH CHECK ((es_admin() OR es_asistente_de(id_propiedad, 'MOVIMIENTOS')) AND registrado_por = app_usuario());
CREATE POLICY mov_update ON movimientos FOR UPDATE
  USING (es_admin() OR es_asistente_de(id_propiedad, 'MOVIMIENTOS'))
  WITH CHECK (es_admin() OR es_asistente_de(id_propiedad, 'MOVIMIENTOS'));
CREATE POLICY mov_delete ON movimientos FOR DELETE
  USING (es_admin() OR es_asistente_de(id_propiedad, 'MOVIMIENTOS'));

ALTER TABLE usuario_modulo ENABLE ROW LEVEL SECURITY;
CREATE POLICY um_select ON usuario_modulo FOR SELECT USING (es_admin() OR id_usuario = app_usuario());
CREATE POLICY um_write  ON usuario_modulo FOR ALL USING (es_admin()) WITH CHECK (es_admin());

-- ---------------------------------------------------------------------
-- 3. INC-14 · RNF-02 / MER-01: importes en NUMERIC(14,2)
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS v_finanzas_mensuales, v_inventario_valorizado, v_contratos_por_vencer;
ALTER TABLE informes_mensuales DROP COLUMN comision;
ALTER TABLE movimientos          ALTER COLUMN monto          TYPE numeric(14,2);
ALTER TABLE informes_mensuales   ALTER COLUMN monto_generado TYPE numeric(14,2);
ALTER TABLE inventario_bienes    ALTER COLUMN valor          TYPE numeric(14,2);
ALTER TABLE contratos_arriendo   ALTER COLUMN canon          TYPE numeric(14,2),
                                 ALTER COLUMN garantia       TYPE numeric(14,2);
ALTER TABLE propiedades          ALTER COLUMN valor_mensual  TYPE numeric(14,2),
                                 ALTER COLUMN alicuota       TYPE numeric(14,2),
                                 ALTER COLUMN avaluo_catastral TYPE numeric(14,2);
ALTER TABLE recibos              ALTER COLUMN monto_pago     TYPE numeric(14,2);
ALTER TABLE informes_mensuales ADD COLUMN comision numeric(14,2)
  GENERATED ALWAYS AS (round(monto_generado * porcentaje / 100, 2)) STORED;

-- ---------------------------------------------------------------------
-- 4. RF-01 / RN-10: costo de adquisición; RF-03: modalidad no editable
-- ---------------------------------------------------------------------
ALTER TABLE propiedades ADD COLUMN costo_adquisicion numeric(14,2) CHECK (costo_adquisicion >= 0);
CREATE OR REPLACE FUNCTION fn_modalidad_inmutable() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.modalidad IS DISTINCT FROM OLD.modalidad THEN
    RAISE EXCEPTION 'La modalidad de renta no se puede modificar una vez registrada la propiedad (RF-03)';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_modalidad_inmutable BEFORE UPDATE OF modalidad ON propiedades FOR EACH ROW EXECUTE FUNCTION fn_modalidad_inmutable();

-- ---------------------------------------------------------------------
-- 5. INC-10 · RF-13, RF-14, RF-15: vencimiento, terminación y alertas
-- ---------------------------------------------------------------------
ALTER TABLE contratos_arriendo       ADD COLUMN fecha_terminacion date, ADD COLUMN motivo_terminacion varchar(200);
ALTER TABLE contratos_administracion ADD COLUMN fecha_terminacion date, ADD COLUMN motivo_terminacion varchar(200),
                                     ADD COLUMN renovacion boolean NOT NULL DEFAULT false;
ALTER TABLE contratos_arriendo ADD CONSTRAINT ck_terminacion_arriendo
  CHECK (estado <> 'TERMINADO' OR (fecha_terminacion IS NOT NULL AND motivo_terminacion IS NOT NULL)) NOT VALID;
ALTER TABLE contratos_administracion ADD CONSTRAINT ck_terminacion_adm
  CHECK (estado <> 'TERMINADO' OR (fecha_terminacion IS NOT NULL AND motivo_terminacion IS NOT NULL)) NOT VALID;

CREATE OR REPLACE FUNCTION fn_estado_contrato() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.estado = 'VIGENTE' AND NEW.fecha_fin < current_date AND NOT NEW.renovacion AND NEW.fecha_terminacion IS NULL THEN
    NEW.estado := 'VENCIDO';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_estado_arriendo BEFORE INSERT OR UPDATE ON contratos_arriendo       FOR EACH ROW EXECUTE FUNCTION fn_estado_contrato();
CREATE TRIGGER tg_estado_adm      BEFORE INSERT OR UPDATE ON contratos_administracion FOR EACH ROW EXECUTE FUNCTION fn_estado_contrato();

-- Proceso diario (RF-13): el backend o un cron lo invoca una vez al día
CREATE OR REPLACE FUNCTION fn_vencer_contratos() RETURNS integer
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
DECLARE n1 int; n2 int;
BEGIN
  UPDATE contratos_arriendo SET estado = 'VENCIDO'
   WHERE estado = 'VIGENTE' AND fecha_fin < current_date AND NOT renovacion AND fecha_terminacion IS NULL;
  GET DIAGNOSTICS n1 = ROW_COUNT;
  UPDATE contratos_administracion SET estado = 'VENCIDO'
   WHERE estado = 'VIGENTE' AND fecha_fin < current_date AND NOT renovacion AND fecha_terminacion IS NULL;
  GET DIAGNOSTICS n2 = ROW_COUNT;
  RETURN n1 + n2;
END $$;

CREATE TABLE parametros (
  clave varchar(60) PRIMARY KEY,
  valor varchar(200) NOT NULL,
  descripcion varchar(200),
  actualizado_por integer REFERENCES usuarios(id_usuario),
  fecha_actualizacion timestamptz NOT NULL DEFAULT now());
INSERT INTO parametros (clave, valor, descripcion) VALUES
  ('dias_alerta_vencimiento', '90', 'Días de anticipación para listar contratos por vencer (RF-15; PD-02 por confirmar)');
ALTER TABLE parametros ENABLE ROW LEVEL SECURITY;
CREATE POLICY par_select ON parametros FOR SELECT USING (app_usuario() IS NOT NULL);
CREATE POLICY par_write  ON parametros FOR UPDATE USING (es_admin()) WITH CHECK (es_admin());

-- ---------------------------------------------------------------------
-- 6. INC-05 · RN-02 / P-09: el plazo lo pactan las partes
--    Se elimina el bloqueo de 24 meses y se deja una alerta no bloqueante,
--    porque la Ley de Inquilinato reconoce al inquilino de vivienda una
--    permanencia mínima de dos años (pendiente de confirmar con la cliente).
-- ---------------------------------------------------------------------
ALTER TABLE contratos_arriendo DROP CONSTRAINT IF EXISTS ck_plazo_vivienda;

-- ---------------------------------------------------------------------
-- 7. INC-14 · RF-16 / RF-17: contrato de administración con varias propiedades
-- ---------------------------------------------------------------------
CREATE TABLE contrato_admin_propiedad (
  id_contrato_adm integer NOT NULL REFERENCES contratos_administracion(id_contrato_adm) ON DELETE CASCADE,
  id_propiedad    integer NOT NULL REFERENCES propiedades(id_propiedad),
  PRIMARY KEY (id_contrato_adm, id_propiedad));
INSERT INTO contrato_admin_propiedad SELECT id_contrato_adm, id_propiedad FROM contratos_administracion;

CREATE OR REPLACE FUNCTION fn_valida_contrato_admin_propiedad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
BEGIN
  IF (SELECT modalidad FROM propiedades WHERE id_propiedad = NEW.id_propiedad) <> 'TEMPORAL' THEN
    RAISE EXCEPTION 'El contrato de administración solo aplica a renta TEMPORAL';
  END IF;
  IF EXISTS (SELECT 1 FROM contrato_admin_propiedad cp JOIN contratos_administracion c USING (id_contrato_adm)
             WHERE cp.id_propiedad = NEW.id_propiedad AND c.estado = 'VIGENTE' AND cp.id_contrato_adm <> NEW.id_contrato_adm) THEN
    RAISE EXCEPTION 'La propiedad % ya tiene otro contrato de administración vigente', NEW.id_propiedad;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_contrato_admin_propiedad BEFORE INSERT OR UPDATE ON contrato_admin_propiedad
  FOR EACH ROW EXECUTE FUNCTION fn_valida_contrato_admin_propiedad();

-- La propiedad principal del contrato se agrega sola a la relación
CREATE OR REPLACE FUNCTION fn_sync_contrato_admin() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
BEGIN
  INSERT INTO contrato_admin_propiedad VALUES (NEW.id_contrato_adm, NEW.id_propiedad) ON CONFLICT DO NOTHING;
  RETURN NEW;
END $$;
CREATE TRIGGER tg_sync_contrato_admin AFTER INSERT ON contratos_administracion FOR EACH ROW EXECUTE FUNCTION fn_sync_contrato_admin();

-- RF-17: 30 % por una propiedad, 25 % por dos, 20 % por tres o más
CREATE OR REPLACE FUNCTION fn_porcentaje_propuesto(p_admin_externo integer, p_propiedades_nuevas integer DEFAULT 1)
RETURNS numeric LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'inmo' AS $$
  SELECT CASE WHEN total >= 3 THEN 20.00 WHEN total = 2 THEN 25.00 ELSE 30.00 END
  FROM (SELECT p_propiedades_nuevas + count(DISTINCT cp.id_propiedad) AS total
          FROM contratos_administracion c JOIN contrato_admin_propiedad cp USING (id_contrato_adm)
         WHERE c.id_admin_externo = p_admin_externo AND c.estado = 'VIGENTE') s
$$;

ALTER TABLE contrato_admin_propiedad ENABLE ROW LEVEL SECURITY;
CREATE POLICY cap_select ON contrato_admin_propiedad FOR SELECT USING (puede_ver_propiedad(id_propiedad));
CREATE POLICY cap_write  ON contrato_admin_propiedad FOR ALL
  USING (es_admin() OR es_dueno(id_propiedad)) WITH CHECK (es_admin() OR es_dueno(id_propiedad));

-- ---------------------------------------------------------------------
-- 8. INC-06, INC-07 · RF-24, RF-25, RF-26, RN-04, RN-07, PD-13: informe mensual
-- ---------------------------------------------------------------------
ALTER TABLE informes_mensuales
  ADD COLUMN origen varchar(30) NOT NULL DEFAULT 'ADMINISTRADOR_EXTERNO'
      CHECK (origen IN ('ADMINISTRADOR_EXTERNO', 'PLATAFORMA')),
  ADD COLUMN id_contrato_adm integer REFERENCES contratos_administracion(id_contrato_adm);

DROP FUNCTION IF EXISTS fn_registrar_informe(integer, plataforma_renta, date, integer, integer, numeric, text);
CREATE FUNCTION fn_registrar_informe(p_propiedad integer, p_plataforma plataforma_renta, p_periodo date,
       p_reservas integer, p_noches integer, p_monto numeric, p_ruta text,
       p_origen text DEFAULT 'ADMINISTRADOR_EXTERNO')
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
  -- Contrato de administración vigente durante el periodo (RF-26)
  SELECT c.id_contrato_adm, c.porcentaje_comision INTO v_contrato, v_pct
    FROM contratos_administracion c JOIN contrato_admin_propiedad cp USING (id_contrato_adm)
   WHERE cp.id_propiedad = p_propiedad
     AND c.fecha_inicio <= v_fin
     AND COALESCE(c.fecha_terminacion, c.fecha_fin) >= v_ini
   ORDER BY c.fecha_inicio DESC LIMIT 1;
  v_pct := COALESCE(v_pct, 0);   -- sin contrato vigente en el periodo: sin comisión (RN-04, PD-13)
  INSERT INTO informes_mensuales (id_propiedad, plataforma, periodo, reservas, noches, monto_generado, porcentaje,
                                  ruta_archivo, cargado_por, origen, id_contrato_adm)
  VALUES (p_propiedad, p_plataforma, v_ini, p_reservas, p_noches, p_monto, v_pct, p_ruta, app_usuario(), p_origen, v_contrato)
  RETURNING id_informe, comision INTO v_id, v_com;
  INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, descripcion, id_informe, registrado_por)
  VALUES (p_propiedad, v_fin, 'INGRESO', 'Renta temporal', p_monto, 'Informe ' || p_plataforma, v_id, app_usuario());
  IF v_com > 0 THEN
    INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, descripcion, id_informe, registrado_por)
    VALUES (p_propiedad, v_fin, 'EGRESO', 'Comisión administrador', v_com, v_pct || ' % sobre lo generado', v_id, app_usuario());
  END IF;
  RETURN v_id;
END $$;

DROP POLICY IF EXISTS inf_insert ON informes_mensuales;
CREATE POLICY inf_insert ON informes_mensuales FOR INSERT
  WITH CHECK ((es_admin() OR es_dueno(id_propiedad)) AND cargado_por = app_usuario());

-- ---------------------------------------------------------------------
-- 9. INC-08 · RF-34, HU-15, §5.4.1: cierre por mes y propietario
-- ---------------------------------------------------------------------
ALTER TABLE cierres_mes DROP CONSTRAINT cierres_mes_pkey;
ALTER TABLE cierres_mes ADD COLUMN id_propietario integer REFERENCES usuarios(id_usuario);
INSERT INTO cierres_mes (periodo, cerrado_por, fecha_cierre, id_propietario)
SELECT c.periodo, c.cerrado_por, c.fecha_cierre, u.id_usuario
  FROM cierres_mes c CROSS JOIN usuarios u WHERE c.id_propietario IS NULL AND u.rol = 'PROPIETARIO';
DELETE FROM cierres_mes WHERE id_propietario IS NULL;
ALTER TABLE cierres_mes ALTER COLUMN id_propietario SET NOT NULL;
ALTER TABLE cierres_mes ADD PRIMARY KEY (periodo, id_propietario);

DROP POLICY IF EXISTS cierre_insert ON cierres_mes;
DROP POLICY IF EXISTS cierre_select ON cierres_mes;
CREATE POLICY cierre_insert ON cierres_mes FOR INSERT
  WITH CHECK (cerrado_por = app_usuario()
              AND (es_admin() OR (app_rol() = 'PROPIETARIO' AND id_propietario = app_usuario())));
CREATE POLICY cierre_select ON cierres_mes FOR SELECT
  USING (es_admin() OR id_propietario = app_usuario()
         OR (app_rol() = 'ASISTENTE' AND EXISTS (SELECT 1 FROM propiedades p WHERE p.id_propietario = cierres_mes.id_propietario AND p.id_asistente = app_usuario())));

CREATE OR REPLACE FUNCTION fn_bloquea_mes_cerrado() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
DECLARE v_mes date;
BEGIN
  IF TG_OP IN ('UPDATE', 'DELETE') THEN
    v_mes := date_trunc('month', OLD.fecha)::date;
    IF EXISTS (SELECT 1 FROM cierres_mes c JOIN propiedades p ON p.id_propietario = c.id_propietario
               WHERE p.id_propiedad = OLD.id_propiedad AND c.periodo = v_mes) THEN
      RAISE EXCEPTION 'El mes % está cerrado: no se pueden registrar, modificar ni anular sus movimientos (RF-35)', to_char(v_mes, 'MM/YYYY');
    END IF;
  END IF;
  IF TG_OP IN ('INSERT', 'UPDATE') THEN
    v_mes := date_trunc('month', NEW.fecha)::date;
    IF EXISTS (SELECT 1 FROM cierres_mes c JOIN propiedades p ON p.id_propietario = c.id_propietario
               WHERE p.id_propiedad = NEW.id_propiedad AND c.periodo = v_mes) THEN
      RAISE EXCEPTION 'El mes % está cerrado: no se pueden registrar, modificar ni anular sus movimientos (RF-35)', to_char(v_mes, 'MM/YYYY');
    END IF;
  END IF;
  RETURN COALESCE(NEW, OLD);
END $$;

-- ---------------------------------------------------------------------
-- 10. INC-09 · RNF-04, RN-17, RF-39, §5.4.3: bitácora e historial de cierres
-- ---------------------------------------------------------------------
CREATE TABLE bitacora_auditoria (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  usuario_id integer,
  fecha_hora timestamptz NOT NULL DEFAULT clock_timestamp(),
  accion varchar(20) NOT NULL CHECK (accion IN ('CREAR', 'MODIFICAR', 'ANULAR', 'CARGAR_DOCUMENTO', 'CERRAR_MES')),
  entidad varchar(60) NOT NULL,
  registro_id varchar(60),
  valores_anteriores jsonb,
  valores_nuevos jsonb,
  ip_origen varchar(45));
CREATE INDEX ix_bitacora_filtros ON bitacora_auditoria (usuario_id, entidad, fecha_hora);

CREATE TABLE historial_cierre_periodo (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  periodo date NOT NULL,
  propietario_id integer NOT NULL REFERENCES usuarios(id_usuario),
  usuario_id integer NOT NULL REFERENCES usuarios(id_usuario),
  fecha_hora timestamptz NOT NULL DEFAULT clock_timestamp(),
  accion varchar(12) NOT NULL CHECK (accion IN ('CIERRE', 'REAPERTURA')),
  motivo varchar(200));
INSERT INTO historial_cierre_periodo (periodo, propietario_id, usuario_id, fecha_hora, accion, motivo)
SELECT periodo, id_propietario, cerrado_por, fecha_cierre, 'CIERRE', 'Cierre previo a la migración 02' FROM cierres_mes;

CREATE OR REPLACE FUNCTION fn_solo_insercion() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'La tabla % es de solo inserción: no se permite % (RNF-04)', TG_TABLE_NAME, TG_OP;
END $$;
CREATE TRIGGER tg_bitacora_inmutable  BEFORE UPDATE OR DELETE ON bitacora_auditoria       FOR EACH ROW EXECUTE FUNCTION fn_solo_insercion();
CREATE TRIGGER tg_historial_inmutable BEFORE UPDATE OR DELETE ON historial_cierre_periodo FOR EACH ROW EXECUTE FUNCTION fn_solo_insercion();
CREATE TRIGGER tg_bitacora_truncate   BEFORE TRUNCATE ON bitacora_auditoria       FOR EACH STATEMENT EXECUTE FUNCTION fn_solo_insercion();
CREATE TRIGGER tg_historial_truncate  BEFORE TRUNCATE ON historial_cierre_periodo FOR EACH STATEMENT EXECUTE FUNCTION fn_solo_insercion();

CREATE OR REPLACE FUNCTION fn_auditar() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'inmo' AS $$
DECLARE v_old jsonb; v_new jsonb; v_accion text; v_id text;
BEGIN
  IF TG_OP <> 'INSERT' THEN v_old := to_jsonb(OLD) - 'clave_hash'; END IF;
  IF TG_OP <> 'DELETE' THEN v_new := to_jsonb(NEW) - 'clave_hash'; END IF;
  v_accion := CASE TG_OP WHEN 'INSERT' THEN 'CREAR' WHEN 'UPDATE' THEN 'MODIFICAR' ELSE 'ANULAR' END;
  IF TG_TABLE_NAME = 'cierres_mes' AND TG_OP = 'INSERT' THEN v_accion := 'CERRAR_MES'; END IF;
  IF TG_TABLE_NAME = 'documentos'  AND TG_OP = 'INSERT' THEN v_accion := 'CARGAR_DOCUMENTO'; END IF;
  v_id := COALESCE(v_new, v_old) ->> TG_ARGV[0];
  IF TG_TABLE_NAME = 'cierres_mes' THEN v_id := (COALESCE(v_new, v_old) ->> 'periodo') || '/' || (COALESCE(v_new, v_old) ->> 'id_propietario'); END IF;
  INSERT INTO bitacora_auditoria (usuario_id, accion, entidad, registro_id, valores_anteriores, valores_nuevos, ip_origen)
  VALUES (app_usuario(), v_accion, TG_TABLE_NAME, v_id, v_old, v_new, nullif(current_setting('app.ip_origen', true), ''));
  IF TG_TABLE_NAME = 'cierres_mes' AND TG_OP = 'INSERT' THEN
    INSERT INTO historial_cierre_periodo (periodo, propietario_id, usuario_id, accion)
    VALUES (NEW.periodo, NEW.id_propietario, NEW.cerrado_por, 'CIERRE');
  END IF;
  RETURN COALESCE(NEW, OLD);
END $$;

-- ---------------------------------------------------------------------
-- 11. INC-02 · RF-27, RN-16: facturas del administrador externo
--     RNF-07, RN-12, §5.4.4: metadatos de documentos PDF
--     RF-36 a RF-38: adecuaciones
-- ---------------------------------------------------------------------
CREATE TABLE documentos (
  id_documento integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tipo_documento varchar(30) NOT NULL CHECK (tipo_documento IN ('CONTRATO_ARRENDAMIENTO', 'CONTRATO_ADMINISTRACION', 'FACTURA', 'ACTA_INVENTARIO', 'INFORME_MENSUAL')),
  id_propiedad integer NOT NULL REFERENCES propiedades(id_propiedad),
  entidad varchar(40) NOT NULL,
  registro_id varchar(40) NOT NULL,
  nombre_archivo varchar(200) NOT NULL,
  ruta varchar(255) NOT NULL,
  tamano_bytes bigint NOT NULL CHECK (tamano_bytes > 0 AND tamano_bytes <= 10485760),
  hash_sha256 char(64) NOT NULL CHECK (hash_sha256 ~ '^[0-9a-f]{64}$'),
  fecha_carga timestamptz NOT NULL DEFAULT now(),
  usuario_carga integer NOT NULL REFERENCES usuarios(id_usuario),
  fecha_firma date, fecha_inicio date, fecha_vencimiento date, fecha_entrega_garantia date);

CREATE TABLE facturas_admin (
  id_factura integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  id_contrato_adm integer NOT NULL REFERENCES contratos_administracion(id_contrato_adm),
  numero varchar(30) NOT NULL,
  fecha date NOT NULL,
  periodo date NOT NULL CHECK (EXTRACT(day FROM periodo) = 1),
  monto numeric(14,2) NOT NULL CHECK (monto > 0),
  id_documento integer REFERENCES documentos(id_documento),
  registrado_por integer NOT NULL REFERENCES usuarios(id_usuario),
  fecha_registro timestamptz NOT NULL DEFAULT now(),
  UNIQUE (id_contrato_adm, numero));

CREATE TABLE adecuaciones (
  id_adecuacion integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  id_propiedad integer NOT NULL REFERENCES propiedades(id_propiedad),
  descripcion varchar(200) NOT NULL,
  fecha date NOT NULL,
  monto numeric(14,2) NOT NULL CHECK (monto > 0),
  registrado_por integer NOT NULL REFERENCES usuarios(id_usuario),
  fecha_registro timestamptz NOT NULL DEFAULT now());

CREATE OR REPLACE FUNCTION es_dueno_contrato_adm(p_contrato integer) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'inmo' AS $$
  SELECT EXISTS (SELECT 1 FROM contrato_admin_propiedad WHERE id_contrato_adm = p_contrato AND es_dueno(id_propiedad))
$$;

ALTER TABLE documentos     ENABLE ROW LEVEL SECURITY;
ALTER TABLE facturas_admin ENABLE ROW LEVEL SECURITY;
ALTER TABLE adecuaciones   ENABLE ROW LEVEL SECURITY;
CREATE POLICY doc_select ON documentos FOR SELECT USING (puede_ver_propiedad(id_propiedad));
CREATE POLICY doc_insert ON documentos FOR INSERT WITH CHECK ((es_admin() OR es_dueno(id_propiedad)) AND usuario_carga = app_usuario());
CREATE POLICY fac_select ON facturas_admin FOR SELECT USING (es_admin() OR es_dueno_contrato_adm(id_contrato_adm));
CREATE POLICY fac_write  ON facturas_admin FOR ALL USING (es_admin() OR es_dueno_contrato_adm(id_contrato_adm))
  WITH CHECK ((es_admin() OR es_dueno_contrato_adm(id_contrato_adm)) AND registrado_por = app_usuario());
CREATE POLICY ade_select ON adecuaciones FOR SELECT USING (puede_ver_propiedad(id_propiedad));
CREATE POLICY ade_write  ON adecuaciones FOR ALL USING (es_admin() OR es_dueno(id_propiedad))
  WITH CHECK ((es_admin() OR es_dueno(id_propiedad)) AND registrado_por = app_usuario());

-- recibos (tabla existente sin requisito en el SRS): se protege igual que el resto
ALTER TABLE recibos ENABLE ROW LEVEL SECURITY;
CREATE POLICY rec_select ON recibos FOR SELECT USING (puede_ver_propiedad(id_propiedad));
CREATE POLICY rec_write  ON recibos FOR ALL USING (es_admin() OR es_dueno(id_propiedad))
  WITH CHECK (es_admin() OR es_dueno(id_propiedad));

-- Bitácora: solo el administrador del sistema la consulta (RF-39)
ALTER TABLE bitacora_auditoria       ENABLE ROW LEVEL SECURITY;
ALTER TABLE historial_cierre_periodo ENABLE ROW LEVEL SECURITY;
CREATE POLICY bit_select ON bitacora_auditoria FOR SELECT USING (es_admin());
CREATE POLICY his_select ON historial_cierre_periodo FOR SELECT USING (es_admin() OR propietario_id = app_usuario());

-- Disparadores de auditoría (§5.4.3)
CREATE TRIGGER tg_aud_propiedades   AFTER INSERT OR UPDATE OR DELETE ON propiedades              FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_propiedad');
CREATE TRIGGER tg_aud_arriendo      AFTER INSERT OR UPDATE OR DELETE ON contratos_arriendo       FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_contrato');
CREATE TRIGGER tg_aud_administracion AFTER INSERT OR UPDATE OR DELETE ON contratos_administracion FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_contrato_adm');
CREATE TRIGGER tg_aud_inventario    AFTER INSERT OR UPDATE OR DELETE ON inventario_bienes        FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_bien');
CREATE TRIGGER tg_aud_movimientos   AFTER INSERT OR UPDATE OR DELETE ON movimientos              FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_movimiento');
CREATE TRIGGER tg_aud_informes      AFTER INSERT OR UPDATE OR DELETE ON informes_mensuales       FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_informe');
CREATE TRIGGER tg_aud_facturas      AFTER INSERT OR UPDATE OR DELETE ON facturas_admin           FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_factura');
CREATE TRIGGER tg_aud_adecuaciones  AFTER INSERT OR UPDATE OR DELETE ON adecuaciones             FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_adecuacion');
CREATE TRIGGER tg_aud_documentos    AFTER INSERT OR UPDATE OR DELETE ON documentos               FOR EACH ROW EXECUTE FUNCTION fn_auditar('id_documento');
CREATE TRIGGER tg_aud_cierres       AFTER INSERT OR UPDATE OR DELETE ON cierres_mes              FOR EACH ROW EXECUTE FUNCTION fn_auditar('periodo');

-- ---------------------------------------------------------------------
-- 12. Vistas con seguridad del invocador (respetan RLS, RF-05)
-- ---------------------------------------------------------------------
CREATE VIEW v_finanzas_mensuales WITH (security_invoker = true) AS
SELECT p.id_propiedad, p.codigo, p.nombre, p.id_propietario, m.periodo,
       sum(m.monto) FILTER (WHERE m.tipo = 'INGRESO') AS ingresos,
       sum(m.monto) FILTER (WHERE m.tipo = 'EGRESO' AND m.categoria = 'Comisión administrador') AS comision,
       sum(m.monto) FILTER (WHERE m.tipo = 'EGRESO' AND m.categoria <> 'Comisión administrador') AS egresos,
       sum(m.monto) FILTER (WHERE m.tipo = 'INVERSION') AS inversiones,
       COALESCE(sum(m.monto) FILTER (WHERE m.tipo = 'INGRESO'), 0)
     - COALESCE(sum(m.monto) FILTER (WHERE m.tipo = 'EGRESO'), 0) AS utilidad_neta
FROM propiedades p JOIN movimientos m USING (id_propiedad)
GROUP BY p.id_propiedad, p.codigo, p.nombre, p.id_propietario, m.periodo;

CREATE VIEW v_inventario_valorizado WITH (security_invoker = true) AS
SELECT id_propiedad, area, count(*) AS items, sum(cantidad) AS unidades, sum(cantidad::numeric * valor) AS valor_total
FROM inventario_bienes GROUP BY id_propiedad, area;

CREATE VIEW v_contratos_por_vencer WITH (security_invoker = true) AS
SELECT 'ARRENDAMIENTO'::text AS tipo, c.numero, p.codigo, p.nombre, a.nombres_completos AS contraparte,
       c.fecha_fin, (c.fecha_fin - current_date) AS dias,
       (c.destino = 'VIVIENDA' AND c.plazo_meses < 24) AS alerta_plazo_menor_24_meses
FROM contratos_arriendo c JOIN propiedades p USING (id_propiedad) JOIN arrendatarios a USING (id_arrendatario)
WHERE c.estado = 'VIGENTE'
  AND (c.fecha_fin - current_date) <= (SELECT valor::int FROM parametros WHERE clave = 'dias_alerta_vencimiento')
UNION ALL
SELECT 'ADMINISTRACION', c.numero, p.codigo, p.nombre, x.razon_social, c.fecha_fin, (c.fecha_fin - current_date), false
FROM contratos_administracion c JOIN contrato_admin_propiedad cp USING (id_contrato_adm)
JOIN propiedades p ON p.id_propiedad = cp.id_propiedad JOIN administradores_externos x USING (id_admin_externo)
WHERE c.estado = 'VIGENTE'
  AND (c.fecha_fin - current_date) <= (SELECT valor::int FROM parametros WHERE clave = 'dias_alerta_vencimiento');

-- RF-37 y RF-38: inversión total y rentabilidad
CREATE VIEW v_rentabilidad WITH (security_invoker = true) AS
SELECT p.id_propiedad, p.codigo, p.nombre, p.id_propietario,
       COALESCE(p.costo_adquisicion, 0) AS costo_adquisicion,
       COALESCE((SELECT sum(monto) FROM adecuaciones a WHERE a.id_propiedad = p.id_propiedad), 0) AS adecuaciones,
       COALESCE((SELECT sum(cantidad * valor) FROM inventario_bienes b WHERE b.id_propiedad = p.id_propiedad), 0) AS inventario,
       COALESCE(p.costo_adquisicion, 0)
         + COALESCE((SELECT sum(monto) FROM adecuaciones a WHERE a.id_propiedad = p.id_propiedad), 0)
         + COALESCE((SELECT sum(cantidad * valor) FROM inventario_bienes b WHERE b.id_propiedad = p.id_propiedad), 0) AS inversion_total,
       COALESCE((SELECT sum(utilidad_neta) FROM v_finanzas_mensuales f WHERE f.id_propiedad = p.id_propiedad), 0) AS utilidad_acumulada
FROM propiedades p;
CREATE VIEW v_rentabilidad_porcentaje WITH (security_invoker = true) AS
SELECT *, CASE WHEN inversion_total > 0 THEN round(utilidad_acumulada / inversion_total * 100, 2) END AS porcentaje_recuperacion
FROM v_rentabilidad;

-- ---------------------------------------------------------------------
-- 13. Permisos para el rol de aplicación
-- ---------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE, DELETE ON usuario_modulo, contrato_admin_propiedad, documentos, facturas_admin, adecuaciones, recibos TO app_inmobiliaria;
GRANT SELECT, UPDATE ON parametros TO app_inmobiliaria;
GRANT SELECT ON bitacora_auditoria, historial_cierre_periodo TO app_inmobiliaria;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON bitacora_auditoria, historial_cierre_periodo FROM app_inmobiliaria, PUBLIC;
GRANT SELECT ON v_finanzas_mensuales, v_inventario_valorizado, v_contratos_por_vencer, v_rentabilidad, v_rentabilidad_porcentaje TO app_inmobiliaria;

-- ---------------------------------------------------------------------
-- 14. Aplicar el vencimiento a los contratos existentes y registrar la versión
-- ---------------------------------------------------------------------
SELECT fn_vencer_contratos() AS contratos_marcados_vencidos;
INSERT INTO parametros (clave, valor, descripcion) VALUES
  ('version_esquema', '02 · 14/12/2026', 'Migración que alinea el esquema con el SRS v1.1');

COMMIT;
