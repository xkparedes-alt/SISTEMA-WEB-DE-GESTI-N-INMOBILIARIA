--
-- PostgreSQL database dump
--

\restrict CYBebdUgTLKdJgxksr7FmCJSxZ3YNt6X5PE9tRfFo88n6KuorLb36MWXZfUEDdc

-- Dumped from database version 18.7
-- Dumped by pg_dump version 18.7

-- Started on 2026-12-14 10:22:27

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 7 (class 2615 OID 16428)
-- Name: inmo; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA inmo;


--
-- TOC entry 992 (class 1247 OID 16478)
-- Name: area_vivienda; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.area_vivienda AS ENUM (
    'SALA',
    'COMEDOR',
    'COCINA',
    'DORMITORIO',
    'BANO',
    'ESTUDIO',
    'LAVANDERIA',
    'EXTERIOR',
    'OTRO'
);


--
-- TOC entry 995 (class 1247 OID 16498)
-- Name: estado_bien; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.estado_bien AS ENUM (
    'NUEVO',
    'BUENO',
    'REGULAR',
    'MALO'
);


--
-- TOC entry 986 (class 1247 OID 16462)
-- Name: estado_contrato; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.estado_contrato AS ENUM (
    'VIGENTE',
    'VENCIDO',
    'TERMINADO'
);


--
-- TOC entry 983 (class 1247 OID 16452)
-- Name: estado_propiedad; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.estado_propiedad AS ENUM (
    'DISPONIBLE',
    'ARRENDADA',
    'ADMINISTRACION_EXTERNA',
    'MANTENIMIENTO'
);


--
-- TOC entry 977 (class 1247 OID 16438)
-- Name: modalidad_renta; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.modalidad_renta AS ENUM (
    'TRADICIONAL',
    'TEMPORAL'
);


--
-- TOC entry 998 (class 1247 OID 16508)
-- Name: plataforma_renta; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.plataforma_renta AS ENUM (
    'AIRBNB',
    'BOOKING'
);


--
-- TOC entry 974 (class 1247 OID 16430)
-- Name: rol_usuario; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.rol_usuario AS ENUM (
    'ADMINISTRADOR',
    'PROPIETARIO',
    'CONTADOR'
);


--
-- TOC entry 980 (class 1247 OID 16444)
-- Name: tipo_inmueble; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.tipo_inmueble AS ENUM (
    'CASA',
    'DEPARTAMENTO',
    'LOCAL_COMERCIAL'
);


--
-- TOC entry 989 (class 1247 OID 16470)
-- Name: tipo_movimiento; Type: TYPE; Schema: inmo; Owner: -
--

CREATE TYPE inmo.tipo_movimiento AS ENUM (
    'INGRESO',
    'EGRESO',
    'INVERSION'
);


--
-- TOC entry 333 (class 1255 OID 16855)
-- Name: app_rol(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.app_rol() RETURNS inmo.rol_usuario
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$ SELECT rol FROM usuarios WHERE id_usuario = app_usuario() AND activo $$;


--
-- TOC entry 326 (class 1255 OID 16854)
-- Name: app_usuario(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.app_usuario() RETURNS integer
    LANGUAGE sql STABLE
    AS $$ SELECT nullif(current_setting('app.id_usuario', true), '')::int $$;


--
-- TOC entry 334 (class 1255 OID 16856)
-- Name: es_admin(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.es_admin() RETURNS boolean
    LANGUAGE sql STABLE
    AS $$ SELECT coalesce(app_rol() = 'ADMINISTRADOR', false) $$;


--
-- TOC entry 321 (class 1255 OID 17321)
-- Name: es_contador_de(integer); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.es_contador_de(p integer) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
  SELECT app_rol() = 'CONTADOR' AND EXISTS (SELECT 1 FROM propiedades WHERE id_propiedad = p AND id_contador = app_usuario())
$$;


--
-- TOC entry 336 (class 1255 OID 16858)
-- Name: es_dueno(integer); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.es_dueno(p integer) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
  SELECT app_rol() = 'PROPIETARIO' AND EXISTS (SELECT 1 FROM propiedades WHERE id_propiedad = p AND id_propietario = app_usuario())
$$;


--
-- TOC entry 345 (class 1255 OID 17264)
-- Name: es_dueno_contrato_adm(integer); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.es_dueno_contrato_adm(p_contrato integer) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
  SELECT EXISTS (SELECT 1 FROM contrato_admin_propiedad WHERE id_contrato_adm = p_contrato AND es_dueno(id_propiedad))
$$;


--
-- TOC entry 344 (class 1255 OID 17171)
-- Name: fn_auditar(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_auditar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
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


--
-- TOC entry 342 (class 1255 OID 16837)
-- Name: fn_bloquea_mes_cerrado(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_bloquea_mes_cerrado() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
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


--
-- TOC entry 346 (class 1255 OID 17063)
-- Name: fn_estado_contrato(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_estado_contrato() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE v_fin date;
BEGIN
  IF TG_TABLE_NAME = 'contratos_arriendo' THEN
    v_fin := (NEW.fecha_inicio + make_interval(months => NEW.plazo_meses::int) - interval '1 day')::date;
  ELSE
    v_fin := NEW.fecha_fin;
  END IF;
  IF NEW.estado = 'VIGENTE' AND v_fin < current_date AND NOT NEW.renovacion AND NEW.fecha_terminacion IS NULL THEN
    NEW.estado := 'VENCIDO';
  END IF;
  RETURN NEW;
END $$;


--
-- TOC entry 352 (class 1255 OID 17391)
-- Name: fn_generar_avisos(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_generar_avisos() RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
DECLARE n int;
BEGIN
  INSERT INTO avisos_vencimiento (tipo_contrato, id_contrato, id_propiedad, nivel_dias, destinatario)
  SELECT v.tipo, v.id_contrato, v.id_propiedad, v.nivel_aviso, trim(d)
  FROM v_contratos_por_vencer v, unnest(string_to_array(v.destinatarios, ',')) d
  ON CONFLICT DO NOTHING;
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $$;


--
-- TOC entry 337 (class 1255 OID 16860)
-- Name: fn_login(text, text); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_login(p_usuario text, p_clave text) RETURNS TABLE(id_usuario integer, usuario character varying, rol inmo.rol_usuario, nombres character varying, apellidos character varying)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'inmo', 'public'
    AS $$
  SELECT u.id_usuario, u.usuario, u.rol, u.nombres, u.apellidos FROM usuarios u
  WHERE u.usuario = lower(p_usuario) AND u.activo AND u.clave_hash = crypt(p_clave, u.clave_hash)
$$;


--
-- TOC entry 319 (class 1255 OID 17055)
-- Name: fn_modalidad_inmutable(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_modalidad_inmutable() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.modalidad IS DISTINCT FROM OLD.modalidad THEN
    RAISE EXCEPTION 'La modalidad de renta no se puede modificar una vez registrada la propiedad (RF-03)';
  END IF;
  RETURN NEW;
END $$;


--
-- TOC entry 341 (class 1255 OID 17104)
-- Name: fn_porcentaje_propuesto(integer, integer); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_porcentaje_propuesto(p_admin_externo integer, p_propiedades_nuevas integer DEFAULT 1) RETURNS numeric
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
  SELECT CASE WHEN total >= 3 THEN 20.00 WHEN total = 2 THEN 25.00 ELSE 30.00 END
  FROM (SELECT p_propiedades_nuevas + count(DISTINCT cp.id_propiedad) AS total
          FROM contratos_administracion c JOIN contrato_admin_propiedad cp USING (id_contrato_adm)
         WHERE c.id_admin_externo = p_admin_externo AND c.estado = 'VIGENTE') s
$$;


--
-- TOC entry 351 (class 1255 OID 17358)
-- Name: fn_reabrir_mes(date, integer, text); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_reabrir_mes(p_periodo date, p_propietario integer, p_motivo text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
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


--
-- TOC entry 349 (class 1255 OID 17357)
-- Name: fn_registrar_informe(integer, inmo.plataforma_renta, date, integer, integer, numeric, text, text, numeric, numeric); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_registrar_informe(p_propiedad integer, p_plataforma inmo.plataforma_renta, p_periodo date, p_reservas integer, p_noches integer, p_monto numeric, p_ruta text, p_origen text DEFAULT 'ADMINISTRADOR_EXTERNO'::text, p_tarifa_plataforma numeric DEFAULT 0, p_tarifa_limpieza numeric DEFAULT 0) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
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


--
-- TOC entry 343 (class 1255 OID 17166)
-- Name: fn_solo_insercion(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_solo_insercion() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'La tabla % es de solo inserción: no se permite % (RNF-04)', TG_TABLE_NAME, TG_OP;
END $$;


--
-- TOC entry 318 (class 1255 OID 17102)
-- Name: fn_sync_contrato_admin(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_sync_contrato_admin() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
BEGIN
  INSERT INTO contrato_admin_propiedad VALUES (NEW.id_contrato_adm, NEW.id_propiedad) ON CONFLICT DO NOTHING;
  RETURN NEW;
END $$;


--
-- TOC entry 340 (class 1255 OID 17100)
-- Name: fn_valida_contrato_admin_propiedad(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_valida_contrato_admin_propiedad() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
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


--
-- TOC entry 320 (class 1255 OID 16834)
-- Name: fn_valida_modalidad_contrato(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_valida_modalidad_contrato() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE m modalidad_renta;
BEGIN
  SELECT modalidad INTO m FROM propiedades WHERE id_propiedad = NEW.id_propiedad;
  IF TG_TABLE_NAME = 'contratos_arriendo' AND m <> 'TRADICIONAL' THEN
    RAISE EXCEPTION 'El contrato de arrendamiento solo aplica a renta TRADICIONAL';
  ELSIF TG_TABLE_NAME = 'contratos_administracion' AND m <> 'TEMPORAL' THEN
    RAISE EXCEPTION 'El contrato de administraciÃ³n solo aplica a renta TEMPORAL';
  END IF;
  RETURN NEW;
END $$;


--
-- TOC entry 348 (class 1255 OID 17326)
-- Name: fn_valida_recibo(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_valida_recibo() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM contratos_arriendo WHERE id_contrato = NEW.id_contrato
                 AND id_propiedad = NEW.id_propiedad AND id_arrendatario = NEW.id_arrendatario) THEN
    RAISE EXCEPTION 'El recibo no corresponde al contrato, la propiedad y el arrendatario indicados';
  END IF;
  RETURN NEW;
END $$;


--
-- TOC entry 347 (class 1255 OID 16832)
-- Name: fn_valida_roles_propiedad(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_valida_roles_propiedad() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF (SELECT rol FROM inmo.usuarios WHERE id_usuario = NEW.id_propietario) <> 'PROPIETARIO' THEN
    RAISE EXCEPTION 'El usuario % no tiene rol PROPIETARIO', NEW.id_propietario;
  END IF;
  IF NEW.id_contador IS NOT NULL AND (SELECT rol FROM inmo.usuarios WHERE id_usuario = NEW.id_contador) <> 'CONTADOR' THEN
    RAISE EXCEPTION 'El usuario % no tiene rol CONTADOR', NEW.id_contador;
  END IF;
  RETURN NEW;
END $$;


--
-- TOC entry 339 (class 1255 OID 17066)
-- Name: fn_vencer_contratos(); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.fn_vencer_contratos() RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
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


--
-- TOC entry 338 (class 1255 OID 16857)
-- Name: puede_ver_propiedad(integer); Type: FUNCTION; Schema: inmo; Owner: -
--

CREATE FUNCTION inmo.puede_ver_propiedad(p integer) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'inmo'
    AS $$
  SELECT es_admin() OR EXISTS (
    SELECT 1 FROM propiedades x WHERE x.id_propiedad = p
      AND ((app_rol() = 'PROPIETARIO' AND x.id_propietario = app_usuario())
        OR (app_rol() = 'CONTADOR'    AND x.id_contador    = app_usuario())))
$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 272 (class 1259 OID 17240)
-- Name: adecuaciones; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.adecuaciones (
    id_adecuacion integer NOT NULL,
    id_propiedad integer NOT NULL,
    descripcion character varying(200) NOT NULL,
    fecha date NOT NULL,
    monto numeric(14,2) NOT NULL,
    registrado_por integer NOT NULL,
    fecha_registro timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT adecuaciones_monto_check CHECK ((monto > (0)::numeric))
);


--
-- TOC entry 271 (class 1259 OID 17239)
-- Name: adecuaciones_id_adecuacion_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.adecuaciones ALTER COLUMN id_adecuacion ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.adecuaciones_id_adecuacion_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 240 (class 1259 OID 16695)
-- Name: administradores_externos; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.administradores_externos (
    id_admin_externo integer NOT NULL,
    razon_social character varying(120) NOT NULL,
    ruc character(13) NOT NULL,
    representante character varying(120) NOT NULL,
    cedula_representante character(10),
    correo character varying(120),
    telefono character varying(20),
    direccion character varying(200),
    CONSTRAINT administradores_externos_cedula_representante_check CHECK ((cedula_representante ~ '^[0-9]{10}$'::text)),
    CONSTRAINT administradores_externos_ruc_check CHECK ((ruc ~ '^[0-9]{13}$'::text))
);


--
-- TOC entry 5552 (class 0 OID 0)
-- Dependencies: 240
-- Name: TABLE administradores_externos; Type: COMMENT; Schema: inmo; Owner: -
--

COMMENT ON TABLE inmo.administradores_externos IS 'Property managers. No son usuarios del sistema.';


--
-- TOC entry 239 (class 1259 OID 16694)
-- Name: administradores_externos_id_admin_externo_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.administradores_externos ALTER COLUMN id_admin_externo ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.administradores_externos_id_admin_externo_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 236 (class 1259 OID 16634)
-- Name: arrendatarios; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.arrendatarios (
    id_arrendatario integer NOT NULL,
    nombres_completos character varying(160) NOT NULL,
    identificacion character varying(20) CONSTRAINT arrendatarios_cedula_not_null NOT NULL,
    correo character varying(120),
    telefono character varying(20),
    estado_civil character varying(20),
    nacionalidad character varying(40) DEFAULT 'ecuatoriana'::character varying NOT NULL,
    registrado_por integer,
    tipo_identificacion character varying(10) DEFAULT 'CEDULA'::character varying NOT NULL,
    CONSTRAINT arrendatarios_tipo_identificacion_check CHECK (((tipo_identificacion)::text = ANY ((ARRAY['CEDULA'::character varying, 'RUC'::character varying, 'PASAPORTE'::character varying])::text[]))),
    CONSTRAINT ck_identificacion CHECK (((((tipo_identificacion)::text = 'CEDULA'::text) AND ((identificacion)::text ~ '^[0-9]{10}$'::text)) OR (((tipo_identificacion)::text = 'RUC'::text) AND ((identificacion)::text ~ '^[0-9]{13}$'::text)) OR (((tipo_identificacion)::text = 'PASAPORTE'::text) AND ((identificacion)::text ~ '^[A-Z0-9]{5,20}$'::text))))
);


--
-- TOC entry 235 (class 1259 OID 16633)
-- Name: arrendatarios_id_arrendatario_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.arrendatarios ALTER COLUMN id_arrendatario ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.arrendatarios_id_arrendatario_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 279 (class 1259 OID 17365)
-- Name: avisos_vencimiento; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.avisos_vencimiento (
    id_aviso integer NOT NULL,
    tipo_contrato character varying(15) NOT NULL,
    id_contrato integer NOT NULL,
    id_propiedad integer NOT NULL,
    nivel_dias integer NOT NULL,
    destinatario character varying(25) NOT NULL,
    fecha_generacion timestamp with time zone DEFAULT now() NOT NULL,
    enviado boolean DEFAULT false NOT NULL,
    CONSTRAINT avisos_vencimiento_destinatario_check CHECK (((destinatario)::text = ANY ((ARRAY['INQUILINO'::character varying, 'PROPIETARIO'::character varying, 'ADMINISTRADOR EXTERNO'::character varying])::text[]))),
    CONSTRAINT avisos_vencimiento_tipo_contrato_check CHECK (((tipo_contrato)::text = ANY ((ARRAY['ARRENDAMIENTO'::character varying, 'ADMINISTRACION'::character varying])::text[])))
);


--
-- TOC entry 278 (class 1259 OID 17364)
-- Name: avisos_vencimiento_id_aviso_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.avisos_vencimiento ALTER COLUMN id_aviso ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.avisos_vencimiento_id_aviso_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 264 (class 1259 OID 17128)
-- Name: bitacora_auditoria; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.bitacora_auditoria (
    id bigint NOT NULL,
    usuario_id integer,
    fecha_hora timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    accion character varying(20) NOT NULL,
    entidad character varying(60) NOT NULL,
    registro_id character varying(60),
    valores_anteriores jsonb,
    valores_nuevos jsonb,
    ip_origen character varying(45),
    CONSTRAINT bitacora_auditoria_accion_check CHECK (((accion)::text = ANY ((ARRAY['CREAR'::character varying, 'MODIFICAR'::character varying, 'ANULAR'::character varying, 'CARGAR_DOCUMENTO'::character varying, 'CERRAR_MES'::character varying])::text[])))
);


--
-- TOC entry 263 (class 1259 OID 17127)
-- Name: bitacora_auditoria_id_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.bitacora_auditoria ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.bitacora_auditoria_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 247 (class 1259 OID 16817)
-- Name: cierres_mes; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.cierres_mes (
    periodo date NOT NULL,
    cerrado_por integer NOT NULL,
    fecha_cierre timestamp with time zone DEFAULT now() NOT NULL,
    id_propietario integer NOT NULL,
    CONSTRAINT cierres_mes_periodo_check CHECK ((EXTRACT(day FROM periodo) = (1)::numeric))
);


--
-- TOC entry 262 (class 1259 OID 17083)
-- Name: contrato_admin_propiedad; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.contrato_admin_propiedad (
    id_contrato_adm integer NOT NULL,
    id_propiedad integer NOT NULL
);


--
-- TOC entry 242 (class 1259 OID 16711)
-- Name: contratos_administracion; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.contratos_administracion (
    id_contrato_adm integer NOT NULL,
    numero character varying(20) NOT NULL,
    id_propiedad integer NOT NULL,
    id_admin_externo integer NOT NULL,
    fecha_inicio date NOT NULL,
    fecha_fin date NOT NULL,
    porcentaje_comision numeric(5,2) NOT NULL,
    plataformas inmo.plataforma_renta[] DEFAULT '{AIRBNB,BOOKING}'::inmo.plataforma_renta[] NOT NULL,
    dia_liquidacion smallint DEFAULT 10 NOT NULL,
    ciudad_firma character varying(60) NOT NULL,
    fecha_firma date DEFAULT CURRENT_DATE NOT NULL,
    ruta_pdf character varying(255),
    estado inmo.estado_contrato DEFAULT 'VIGENTE'::inmo.estado_contrato NOT NULL,
    fecha_emision date,
    fecha_terminacion date,
    motivo_terminacion character varying(200),
    renovacion boolean DEFAULT false NOT NULL,
    CONSTRAINT ck_vigencia_adm CHECK ((fecha_fin > fecha_inicio)),
    CONSTRAINT contratos_administracion_dia_liquidacion_check CHECK (((dia_liquidacion >= 1) AND (dia_liquidacion <= 28))),
    CONSTRAINT contratos_administracion_porcentaje_comision_check CHECK (((porcentaje_comision >= (0)::numeric) AND (porcentaje_comision <= (100)::numeric)))
);


--
-- TOC entry 241 (class 1259 OID 16710)
-- Name: contratos_administracion_id_contrato_adm_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.contratos_administracion ALTER COLUMN id_contrato_adm ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.contratos_administracion_id_contrato_adm_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 238 (class 1259 OID 16653)
-- Name: contratos_arriendo; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.contratos_arriendo (
    id_contrato integer NOT NULL,
    numero character varying(20) NOT NULL,
    id_propiedad integer NOT NULL,
    id_arrendatario integer NOT NULL,
    destino character varying(30) DEFAULT 'VIVIENDA'::character varying NOT NULL,
    fecha_inicio date NOT NULL,
    plazo_meses smallint NOT NULL,
    fecha_fin date GENERATED ALWAYS AS ((((fecha_inicio + make_interval(months => (plazo_meses)::integer)) - '1 day'::interval))::date) STORED,
    canon numeric(14,2) NOT NULL,
    garantia numeric(14,2) NOT NULL,
    dia_pago smallint DEFAULT 5 NOT NULL,
    ciudad_firma character varying(60) NOT NULL,
    fecha_firma date DEFAULT CURRENT_DATE NOT NULL,
    notaria character varying(80),
    ruta_pdf character varying(255),
    estado inmo.estado_contrato DEFAULT 'VIGENTE'::inmo.estado_contrato NOT NULL,
    periodicidad_pago character varying(15) DEFAULT 'MENSUAL'::character varying NOT NULL,
    renovacion boolean DEFAULT false NOT NULL,
    fecha_emision date,
    fecha_terminacion date,
    motivo_terminacion character varying(200),
    penalizacion numeric(14,2),
    plazo_menor_24_meses boolean GENERATED ALWAYS AS ((((destino)::text = 'VIVIENDA'::text) AND (plazo_meses < 24))) STORED,
    CONSTRAINT ck_garantia_max CHECK ((garantia <= (canon * (2)::numeric))),
    CONSTRAINT contratos_arriendo_canon_check CHECK ((canon > (0)::numeric)),
    CONSTRAINT contratos_arriendo_dia_pago_check CHECK (((dia_pago >= 1) AND (dia_pago <= 28))),
    CONSTRAINT contratos_arriendo_garantia_check CHECK ((garantia >= (0)::numeric)),
    CONSTRAINT contratos_arriendo_penalizacion_check CHECK ((penalizacion >= (0)::numeric)),
    CONSTRAINT contratos_arriendo_periodicidad_pago_check CHECK (((periodicidad_pago)::text = ANY ((ARRAY['MENSUAL'::character varying, 'BIMESTRAL'::character varying, 'TRIMESTRAL'::character varying, 'SEMESTRAL'::character varying, 'ANUAL'::character varying])::text[])))
);


--
-- TOC entry 5563 (class 0 OID 0)
-- Dependencies: 238
-- Name: COLUMN contratos_arriendo.penalizacion; Type: COMMENT; Schema: inmo; Owner: -
--

COMMENT ON COLUMN inmo.contratos_arriendo.penalizacion IS 'Penalización pactada (opcional). CR-03 ajustado el 14/12/2026';


--
-- TOC entry 5564 (class 0 OID 0)
-- Dependencies: 238
-- Name: COLUMN contratos_arriendo.plazo_menor_24_meses; Type: COMMENT; Schema: inmo; Owner: -
--

COMMENT ON COLUMN inmo.contratos_arriendo.plazo_menor_24_meses IS 'Aviso: contrato de vivienda menor a 24 meses (Ley de Inquilinato)';


--
-- TOC entry 237 (class 1259 OID 16652)
-- Name: contratos_arriendo_id_contrato_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.contratos_arriendo ALTER COLUMN id_contrato ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.contratos_arriendo_id_contrato_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 268 (class 1259 OID 17173)
-- Name: documentos; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.documentos (
    id_documento integer NOT NULL,
    tipo_documento character varying(30) NOT NULL,
    id_propiedad integer NOT NULL,
    entidad character varying(40) NOT NULL,
    registro_id character varying(40) NOT NULL,
    nombre_archivo character varying(200) NOT NULL,
    ruta character varying(255) NOT NULL,
    tamano_bytes bigint NOT NULL,
    hash_sha256 character(64) NOT NULL,
    fecha_carga timestamp with time zone DEFAULT now() NOT NULL,
    usuario_carga integer NOT NULL,
    fecha_firma date,
    fecha_inicio date,
    fecha_vencimiento date,
    fecha_entrega_garantia date,
    CONSTRAINT documentos_hash_sha256_check CHECK ((hash_sha256 ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT documentos_tamano_bytes_check CHECK (((tamano_bytes > 0) AND (tamano_bytes <= 10485760))),
    CONSTRAINT documentos_tipo_documento_check CHECK (((tipo_documento)::text = ANY ((ARRAY['CONTRATO_ARRENDAMIENTO'::character varying, 'CONTRATO_ADMINISTRACION'::character varying, 'FACTURA'::character varying, 'ACTA_INVENTARIO'::character varying, 'INFORME_MENSUAL'::character varying])::text[])))
);


--
-- TOC entry 267 (class 1259 OID 17172)
-- Name: documentos_id_documento_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.documentos ALTER COLUMN id_documento ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.documentos_id_documento_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 270 (class 1259 OID 17206)
-- Name: facturas_admin; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.facturas_admin (
    id_factura integer NOT NULL,
    id_contrato_adm integer NOT NULL,
    numero character varying(30) NOT NULL,
    fecha date NOT NULL,
    periodo date NOT NULL,
    monto numeric(14,2) NOT NULL,
    id_documento integer,
    registrado_por integer NOT NULL,
    fecha_registro timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT facturas_admin_monto_check CHECK ((monto > (0)::numeric)),
    CONSTRAINT facturas_admin_periodo_check CHECK ((EXTRACT(day FROM periodo) = (1)::numeric))
);


--
-- TOC entry 269 (class 1259 OID 17205)
-- Name: facturas_admin_id_factura_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.facturas_admin ALTER COLUMN id_factura ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.facturas_admin_id_factura_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 266 (class 1259 OID 17143)
-- Name: historial_cierre_periodo; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.historial_cierre_periodo (
    id bigint NOT NULL,
    periodo date NOT NULL,
    propietario_id integer NOT NULL,
    usuario_id integer NOT NULL,
    fecha_hora timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    accion character varying(12) NOT NULL,
    motivo character varying(200),
    CONSTRAINT historial_cierre_periodo_accion_check CHECK (((accion)::text = ANY ((ARRAY['CIERRE'::character varying, 'REAPERTURA'::character varying])::text[])))
);


--
-- TOC entry 265 (class 1259 OID 17142)
-- Name: historial_cierre_periodo_id_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.historial_cierre_periodo ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.historial_cierre_periodo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 244 (class 1259 OID 16751)
-- Name: informes_mensuales; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.informes_mensuales (
    id_informe integer NOT NULL,
    id_propiedad integer NOT NULL,
    plataforma inmo.plataforma_renta NOT NULL,
    periodo date NOT NULL,
    reservas integer NOT NULL,
    noches integer NOT NULL,
    monto_generado numeric(14,2) NOT NULL,
    porcentaje numeric(5,2) NOT NULL,
    ruta_archivo character varying(255),
    cargado_por integer NOT NULL,
    fecha_carga timestamp with time zone DEFAULT now() NOT NULL,
    origen character varying(30) DEFAULT 'ADMINISTRADOR_EXTERNO'::character varying NOT NULL,
    id_contrato_adm integer,
    tarifa_plataforma numeric(14,2) DEFAULT 0 NOT NULL,
    tarifa_limpieza numeric(14,2) DEFAULT 0 NOT NULL,
    base_comision numeric(14,2) GENERATED ALWAYS AS (((monto_generado - tarifa_plataforma) - tarifa_limpieza)) STORED,
    comision numeric(14,2) GENERATED ALWAYS AS (round(((((monto_generado - tarifa_plataforma) - tarifa_limpieza) * porcentaje) / (100)::numeric), 2)) STORED,
    CONSTRAINT ck_tarifas_menores_monto CHECK (((tarifa_plataforma + tarifa_limpieza) <= monto_generado)),
    CONSTRAINT informes_mensuales_monto_generado_check CHECK ((monto_generado >= (0)::numeric)),
    CONSTRAINT informes_mensuales_noches_check CHECK (((noches >= 0) AND (noches <= 31))),
    CONSTRAINT informes_mensuales_origen_check CHECK (((origen)::text = ANY ((ARRAY['ADMINISTRADOR_EXTERNO'::character varying, 'PLATAFORMA'::character varying])::text[]))),
    CONSTRAINT informes_mensuales_periodo_check CHECK ((EXTRACT(day FROM periodo) = (1)::numeric)),
    CONSTRAINT informes_mensuales_reservas_check CHECK ((reservas >= 0)),
    CONSTRAINT informes_mensuales_tarifa_limpieza_check CHECK ((tarifa_limpieza >= (0)::numeric)),
    CONSTRAINT informes_mensuales_tarifa_plataforma_check CHECK ((tarifa_plataforma >= (0)::numeric))
);


--
-- TOC entry 243 (class 1259 OID 16750)
-- Name: informes_mensuales_id_informe_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.informes_mensuales ALTER COLUMN id_informe ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.informes_mensuales_id_informe_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 234 (class 1259 OID 16608)
-- Name: inventario_bienes; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.inventario_bienes (
    id_bien integer NOT NULL,
    id_propiedad integer NOT NULL,
    area inmo.area_vivienda NOT NULL,
    descripcion character varying(150) NOT NULL,
    categoria character varying(40) NOT NULL,
    cantidad integer NOT NULL,
    valor numeric(14,2) NOT NULL,
    estado inmo.estado_bien DEFAULT 'BUENO'::inmo.estado_bien NOT NULL,
    fecha_registro date DEFAULT CURRENT_DATE NOT NULL,
    fecha_compra date,
    nombre_bien character varying(120),
    CONSTRAINT ck_fechas_bien CHECK (((fecha_compra IS NULL) OR (fecha_compra <= fecha_registro))),
    CONSTRAINT inventario_bienes_cantidad_check CHECK ((cantidad > 0)),
    CONSTRAINT inventario_bienes_valor_check CHECK ((valor >= (0)::numeric))
);


--
-- TOC entry 233 (class 1259 OID 16607)
-- Name: inventario_bienes_id_bien_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.inventario_bienes ALTER COLUMN id_bien ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.inventario_bienes_id_bien_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 246 (class 1259 OID 16785)
-- Name: movimientos; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.movimientos (
    id_movimiento integer NOT NULL,
    id_propiedad integer NOT NULL,
    fecha date NOT NULL,
    periodo date GENERATED ALWAYS AS ((date_trunc('month'::text, (fecha)::timestamp without time zone))::date) STORED,
    tipo inmo.tipo_movimiento NOT NULL,
    categoria character varying(40) NOT NULL,
    monto numeric(14,2) NOT NULL,
    descripcion character varying(200),
    id_informe integer,
    registrado_por integer NOT NULL,
    fecha_registro timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT movimientos_monto_check CHECK ((monto > (0)::numeric))
);


--
-- TOC entry 245 (class 1259 OID 16784)
-- Name: movimientos_id_movimiento_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.movimientos ALTER COLUMN id_movimiento ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.movimientos_id_movimiento_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 261 (class 1259 OID 17067)
-- Name: parametros; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.parametros (
    clave character varying(60) NOT NULL,
    valor character varying(200) NOT NULL,
    descripcion character varying(200),
    actualizado_por integer,
    fecha_actualizacion timestamp with time zone DEFAULT now() NOT NULL
);


--
-- TOC entry 230 (class 1259 OID 16544)
-- Name: seq_codigo_propiedad; Type: SEQUENCE; Schema: inmo; Owner: -
--

CREATE SEQUENCE inmo.seq_codigo_propiedad
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- TOC entry 232 (class 1259 OID 16546)
-- Name: propiedades; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.propiedades (
    id_propiedad integer NOT NULL,
    codigo character varying(10) DEFAULT ('P-'::text || lpad((nextval('inmo.seq_codigo_propiedad'::regclass))::text, 2, '0'::text)) NOT NULL,
    id_propietario integer NOT NULL,
    id_contador integer,
    nombre character varying(80) NOT NULL,
    tipo inmo.tipo_inmueble DEFAULT 'CASA'::inmo.tipo_inmueble NOT NULL,
    modalidad inmo.modalidad_renta NOT NULL,
    ciudad character varying(60) NOT NULL,
    sector character varying(80),
    direccion character varying(200),
    metros_cuadrados numeric(8,2) NOT NULL,
    pisos smallint DEFAULT 1 NOT NULL,
    habitaciones smallint DEFAULT 0 NOT NULL,
    banos smallint DEFAULT 0 NOT NULL,
    parqueaderos smallint DEFAULT 0 NOT NULL,
    amoblada boolean NOT NULL,
    valor_mensual numeric(14,2) NOT NULL,
    alicuota numeric(14,2) DEFAULT 0 NOT NULL,
    avaluo_catastral numeric(14,2),
    estado inmo.estado_propiedad DEFAULT 'DISPONIBLE'::inmo.estado_propiedad NOT NULL,
    descripcion text,
    modelo_3d jsonb,
    registrado_por integer NOT NULL,
    fecha_registro timestamp with time zone DEFAULT now() NOT NULL,
    fecha_adquisicion date,
    costo_adquisicion numeric(14,2),
    CONSTRAINT propiedades_alicuota_check CHECK ((alicuota >= (0)::numeric)),
    CONSTRAINT propiedades_avaluo_catastral_check CHECK ((avaluo_catastral > (0)::numeric)),
    CONSTRAINT propiedades_banos_check CHECK ((banos >= 0)),
    CONSTRAINT propiedades_costo_adquisicion_check CHECK ((costo_adquisicion >= (0)::numeric)),
    CONSTRAINT propiedades_habitaciones_check CHECK ((habitaciones >= 0)),
    CONSTRAINT propiedades_metros_cuadrados_check CHECK ((metros_cuadrados > (0)::numeric)),
    CONSTRAINT propiedades_parqueaderos_check CHECK ((parqueaderos >= 0)),
    CONSTRAINT propiedades_pisos_check CHECK (((pisos >= 1) AND (pisos <= 10))),
    CONSTRAINT propiedades_valor_mensual_check CHECK ((valor_mensual > (0)::numeric))
);


--
-- TOC entry 231 (class 1259 OID 16545)
-- Name: propiedades_id_propiedad_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.propiedades ALTER COLUMN id_propiedad ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.propiedades_id_propiedad_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 249 (class 1259 OID 16892)
-- Name: recibos; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.recibos (
    id_recibo integer NOT NULL,
    numero_recibo character varying(30) NOT NULL,
    id_contrato integer NOT NULL,
    id_arrendatario integer NOT NULL,
    id_propiedad integer NOT NULL,
    fecha_emision date DEFAULT CURRENT_DATE NOT NULL,
    hora_emision time without time zone DEFAULT LOCALTIME(0) NOT NULL,
    monto_pago numeric(14,2) NOT NULL,
    emitido_por integer,
    CONSTRAINT recibos_monto_pago_check CHECK ((monto_pago > (0)::numeric))
);


--
-- TOC entry 5580 (class 0 OID 0)
-- Dependencies: 249
-- Name: TABLE recibos; Type: COMMENT; Schema: inmo; Owner: -
--

COMMENT ON TABLE inmo.recibos IS 'RECIBO del diagrama E-R: el propietario genera y el arrendatario obtiene el recibo del canon.';


--
-- TOC entry 248 (class 1259 OID 16891)
-- Name: recibos_id_recibo_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.recibos ALTER COLUMN id_recibo ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME inmo.recibos_id_recibo_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 229 (class 1259 OID 16514)
-- Name: usuarios; Type: TABLE; Schema: inmo; Owner: -
--

CREATE TABLE inmo.usuarios (
    id_usuario integer NOT NULL,
    usuario character varying(40) NOT NULL,
    clave_hash text NOT NULL,
    rol inmo.rol_usuario NOT NULL,
    nombres character varying(80) NOT NULL,
    apellidos character varying(80) NOT NULL,
    cedula character(10),
    correo character varying(120),
    telefono character varying(20),
    direccion character varying(200),
    activo boolean DEFAULT true NOT NULL,
    creado_por integer,
    fecha_creacion timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT usuarios_cedula_check CHECK ((cedula ~ '^[0-9]{10}$'::text)),
    CONSTRAINT usuarios_usuario_check CHECK (((usuario)::text = lower((usuario)::text)))
);


--
-- TOC entry 5582 (class 0 OID 0)
-- Dependencies: 229
-- Name: TABLE usuarios; Type: COMMENT; Schema: inmo; Owner: -
--

COMMENT ON TABLE inmo.usuarios IS 'Cuentas de acceso. Los propietarios los crea el ADMINISTRADOR.';


--
-- TOC entry 228 (class 1259 OID 16513)
-- Name: usuarios_id_usuario_seq; Type: SEQUENCE; Schema: inmo; Owner: -
--

ALTER TABLE inmo.usuarios ALTER COLUMN id_usuario ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME inmo.usuarios_id_usuario_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 277 (class 1259 OID 17359)
-- Name: v_contratos_por_vencer; Type: VIEW; Schema: inmo; Owner: -
--

CREATE VIEW inmo.v_contratos_por_vencer WITH (security_invoker='true') AS
 WITH par AS (
         SELECT array_agg((x.x)::integer ORDER BY (x.x)::integer DESC) AS dias
           FROM inmo.parametros,
            LATERAL unnest(string_to_array((parametros.valor)::text, ','::text)) x(x)
          WHERE ((parametros.clave)::text = 'dias_alerta_vencimiento'::text)
        ), c AS (
         SELECT 'ARRENDAMIENTO'::text AS tipo,
            c_1.id_contrato,
            c_1.numero,
            p.id_propiedad,
            p.codigo,
            p.nombre,
            a.nombres_completos AS contraparte,
            c_1.fecha_fin,
            (c_1.fecha_fin - CURRENT_DATE) AS dias
           FROM ((inmo.contratos_arriendo c_1
             JOIN inmo.propiedades p USING (id_propiedad))
             JOIN inmo.arrendatarios a USING (id_arrendatario))
          WHERE (c_1.estado = 'VIGENTE'::inmo.estado_contrato)
        UNION ALL
         SELECT 'ADMINISTRACION'::text,
            c_1.id_contrato_adm,
            c_1.numero,
            p.id_propiedad,
            p.codigo,
            p.nombre,
            x.razon_social,
            c_1.fecha_fin,
            (c_1.fecha_fin - CURRENT_DATE)
           FROM (((inmo.contratos_administracion c_1
             JOIN inmo.contrato_admin_propiedad cp USING (id_contrato_adm))
             JOIN inmo.propiedades p ON ((p.id_propiedad = cp.id_propiedad)))
             JOIN inmo.administradores_externos x USING (id_admin_externo))
          WHERE (c_1.estado = 'VIGENTE'::inmo.estado_contrato)
        )
 SELECT c.tipo,
    c.id_contrato,
    c.numero,
    c.id_propiedad,
    c.codigo,
    c.nombre,
    c.contraparte,
    c.fecha_fin,
    c.dias,
    ( SELECT min(d.d) AS min
           FROM unnest(par.dias) d(d)
          WHERE (c.dias <= d.d)) AS nivel_aviso,
        CASE
            WHEN (c.dias <= ( SELECT min(d.d) AS min
               FROM unnest(par.dias) d(d))) THEN
            CASE c.tipo
                WHEN 'ARRENDAMIENTO'::text THEN 'INQUILINO, PROPIETARIO'::text
                ELSE 'PROPIETARIO, ADMINISTRADOR EXTERNO'::text
            END
            ELSE 'PROPIETARIO'::text
        END AS destinatarios
   FROM c,
    par
  WHERE (c.dias <= par.dias[1]);


--
-- TOC entry 273 (class 1259 OID 17285)
-- Name: v_finanzas_mensuales; Type: VIEW; Schema: inmo; Owner: -
--

CREATE VIEW inmo.v_finanzas_mensuales WITH (security_invoker='true') AS
 SELECT p.id_propiedad,
    p.codigo,
    p.nombre,
    p.id_propietario,
    m.periodo,
    sum(m.monto) FILTER (WHERE (m.tipo = 'INGRESO'::inmo.tipo_movimiento)) AS ingresos,
    sum(m.monto) FILTER (WHERE ((m.tipo = 'EGRESO'::inmo.tipo_movimiento) AND ((m.categoria)::text = 'Comisión administrador'::text))) AS comision,
    sum(m.monto) FILTER (WHERE ((m.tipo = 'EGRESO'::inmo.tipo_movimiento) AND ((m.categoria)::text <> 'Comisión administrador'::text))) AS egresos,
    sum(m.monto) FILTER (WHERE (m.tipo = 'INVERSION'::inmo.tipo_movimiento)) AS inversiones,
    (COALESCE(sum(m.monto) FILTER (WHERE (m.tipo = 'INGRESO'::inmo.tipo_movimiento)), (0)::numeric) - COALESCE(sum(m.monto) FILTER (WHERE (m.tipo = 'EGRESO'::inmo.tipo_movimiento)), (0)::numeric)) AS utilidad_neta
   FROM (inmo.propiedades p
     JOIN inmo.movimientos m USING (id_propiedad))
  GROUP BY p.id_propiedad, p.codigo, p.nombre, p.id_propietario, m.periodo;


--
-- TOC entry 274 (class 1259 OID 17290)
-- Name: v_inventario_valorizado; Type: VIEW; Schema: inmo; Owner: -
--

CREATE VIEW inmo.v_inventario_valorizado WITH (security_invoker='true') AS
 SELECT id_propiedad,
    area,
    count(*) AS items,
    sum(cantidad) AS unidades,
    sum(((cantidad)::numeric * valor)) AS valor_total
   FROM inmo.inventario_bienes
  GROUP BY id_propiedad, area;


--
-- TOC entry 275 (class 1259 OID 17299)
-- Name: v_rentabilidad; Type: VIEW; Schema: inmo; Owner: -
--

CREATE VIEW inmo.v_rentabilidad WITH (security_invoker='true') AS
 SELECT id_propiedad,
    codigo,
    nombre,
    id_propietario,
    COALESCE(costo_adquisicion, (0)::numeric) AS costo_adquisicion,
    COALESCE(( SELECT sum(a.monto) AS sum
           FROM inmo.adecuaciones a
          WHERE (a.id_propiedad = p.id_propiedad)), (0)::numeric) AS adecuaciones,
    COALESCE(( SELECT sum(((b.cantidad)::numeric * b.valor)) AS sum
           FROM inmo.inventario_bienes b
          WHERE (b.id_propiedad = p.id_propiedad)), (0)::numeric) AS inventario,
    ((COALESCE(costo_adquisicion, (0)::numeric) + COALESCE(( SELECT sum(a.monto) AS sum
           FROM inmo.adecuaciones a
          WHERE (a.id_propiedad = p.id_propiedad)), (0)::numeric)) + COALESCE(( SELECT sum(((b.cantidad)::numeric * b.valor)) AS sum
           FROM inmo.inventario_bienes b
          WHERE (b.id_propiedad = p.id_propiedad)), (0)::numeric)) AS inversion_total,
    COALESCE(( SELECT sum(f.utilidad_neta) AS sum
           FROM inmo.v_finanzas_mensuales f
          WHERE (f.id_propiedad = p.id_propiedad)), (0)::numeric) AS utilidad_acumulada
   FROM inmo.propiedades p;


--
-- TOC entry 276 (class 1259 OID 17304)
-- Name: v_rentabilidad_porcentaje; Type: VIEW; Schema: inmo; Owner: -
--

CREATE VIEW inmo.v_rentabilidad_porcentaje WITH (security_invoker='true') AS
 SELECT id_propiedad,
    codigo,
    nombre,
    id_propietario,
    costo_adquisicion,
    adecuaciones,
    inventario,
    inversion_total,
    utilidad_acumulada,
        CASE
            WHEN (inversion_total > (0)::numeric) THEN round(((utilidad_acumulada / inversion_total) * (100)::numeric), 2)
            ELSE NULL::numeric
        END AS porcentaje_recuperacion
   FROM inmo.v_rentabilidad;


--
-- TOC entry 5258 (class 2606 OID 17253)
-- Name: adecuaciones adecuaciones_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.adecuaciones
    ADD CONSTRAINT adecuaciones_pkey PRIMARY KEY (id_adecuacion);


--
-- TOC entry 5221 (class 2606 OID 16707)
-- Name: administradores_externos administradores_externos_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.administradores_externos
    ADD CONSTRAINT administradores_externos_pkey PRIMARY KEY (id_admin_externo);


--
-- TOC entry 5223 (class 2606 OID 16709)
-- Name: administradores_externos administradores_externos_ruc_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.administradores_externos
    ADD CONSTRAINT administradores_externos_ruc_key UNIQUE (ruc);


--
-- TOC entry 5212 (class 2606 OID 17330)
-- Name: arrendatarios arrendatarios_identificacion_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.arrendatarios
    ADD CONSTRAINT arrendatarios_identificacion_key UNIQUE (identificacion);


--
-- TOC entry 5214 (class 2606 OID 16644)
-- Name: arrendatarios arrendatarios_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.arrendatarios
    ADD CONSTRAINT arrendatarios_pkey PRIMARY KEY (id_arrendatario);


--
-- TOC entry 5260 (class 2606 OID 17381)
-- Name: avisos_vencimiento avisos_vencimiento_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.avisos_vencimiento
    ADD CONSTRAINT avisos_vencimiento_pkey PRIMARY KEY (id_aviso);


--
-- TOC entry 5262 (class 2606 OID 17383)
-- Name: avisos_vencimiento avisos_vencimiento_tipo_contrato_id_contrato_nivel_dias_des_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.avisos_vencimiento
    ADD CONSTRAINT avisos_vencimiento_tipo_contrato_id_contrato_nivel_dias_des_key UNIQUE (tipo_contrato, id_contrato, nivel_dias, destinatario);


--
-- TOC entry 5247 (class 2606 OID 17140)
-- Name: bitacora_auditoria bitacora_auditoria_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.bitacora_auditoria
    ADD CONSTRAINT bitacora_auditoria_pkey PRIMARY KEY (id);


--
-- TOC entry 5237 (class 2606 OID 17124)
-- Name: cierres_mes cierres_mes_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.cierres_mes
    ADD CONSTRAINT cierres_mes_pkey PRIMARY KEY (periodo, id_propietario);


--
-- TOC entry 5169 (class 2606 OID 17062)
-- Name: contratos_administracion ck_terminacion_adm; Type: CHECK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE inmo.contratos_administracion
    ADD CONSTRAINT ck_terminacion_adm CHECK (((estado <> 'TERMINADO'::inmo.estado_contrato) OR ((fecha_terminacion IS NOT NULL) AND (motivo_terminacion IS NOT NULL)))) NOT VALID;


--
-- TOC entry 5161 (class 2606 OID 17061)
-- Name: contratos_arriendo ck_terminacion_arriendo; Type: CHECK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE inmo.contratos_arriendo
    ADD CONSTRAINT ck_terminacion_arriendo CHECK (((estado <> 'TERMINADO'::inmo.estado_contrato) OR ((fecha_terminacion IS NOT NULL) AND (motivo_terminacion IS NOT NULL)))) NOT VALID;


--
-- TOC entry 5245 (class 2606 OID 17089)
-- Name: contrato_admin_propiedad contrato_admin_propiedad_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contrato_admin_propiedad
    ADD CONSTRAINT contrato_admin_propiedad_pkey PRIMARY KEY (id_contrato_adm, id_propiedad);


--
-- TOC entry 5225 (class 2606 OID 16738)
-- Name: contratos_administracion contratos_administracion_numero_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contratos_administracion
    ADD CONSTRAINT contratos_administracion_numero_key UNIQUE (numero);


--
-- TOC entry 5227 (class 2606 OID 16736)
-- Name: contratos_administracion contratos_administracion_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contratos_administracion
    ADD CONSTRAINT contratos_administracion_pkey PRIMARY KEY (id_contrato_adm);


--
-- TOC entry 5216 (class 2606 OID 16682)
-- Name: contratos_arriendo contratos_arriendo_numero_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contratos_arriendo
    ADD CONSTRAINT contratos_arriendo_numero_key UNIQUE (numero);


--
-- TOC entry 5218 (class 2606 OID 16680)
-- Name: contratos_arriendo contratos_arriendo_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contratos_arriendo
    ADD CONSTRAINT contratos_arriendo_pkey PRIMARY KEY (id_contrato);


--
-- TOC entry 5252 (class 2606 OID 17194)
-- Name: documentos documentos_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.documentos
    ADD CONSTRAINT documentos_pkey PRIMARY KEY (id_documento);


--
-- TOC entry 5254 (class 2606 OID 17223)
-- Name: facturas_admin facturas_admin_id_contrato_adm_numero_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.facturas_admin
    ADD CONSTRAINT facturas_admin_id_contrato_adm_numero_key UNIQUE (id_contrato_adm, numero);


--
-- TOC entry 5256 (class 2606 OID 17221)
-- Name: facturas_admin facturas_admin_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.facturas_admin
    ADD CONSTRAINT facturas_admin_pkey PRIMARY KEY (id_factura);


--
-- TOC entry 5250 (class 2606 OID 17155)
-- Name: historial_cierre_periodo historial_cierre_periodo_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.historial_cierre_periodo
    ADD CONSTRAINT historial_cierre_periodo_pkey PRIMARY KEY (id);


--
-- TOC entry 5230 (class 2606 OID 16773)
-- Name: informes_mensuales informes_mensuales_id_propiedad_plataforma_periodo_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.informes_mensuales
    ADD CONSTRAINT informes_mensuales_id_propiedad_plataforma_periodo_key UNIQUE (id_propiedad, plataforma, periodo);


--
-- TOC entry 5232 (class 2606 OID 16771)
-- Name: informes_mensuales informes_mensuales_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.informes_mensuales
    ADD CONSTRAINT informes_mensuales_pkey PRIMARY KEY (id_informe);


--
-- TOC entry 5209 (class 2606 OID 16626)
-- Name: inventario_bienes inventario_bienes_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.inventario_bienes
    ADD CONSTRAINT inventario_bienes_pkey PRIMARY KEY (id_bien);


--
-- TOC entry 5235 (class 2606 OID 16800)
-- Name: movimientos movimientos_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.movimientos
    ADD CONSTRAINT movimientos_pkey PRIMARY KEY (id_movimiento);


--
-- TOC entry 5243 (class 2606 OID 17075)
-- Name: parametros parametros_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.parametros
    ADD CONSTRAINT parametros_pkey PRIMARY KEY (clave);


--
-- TOC entry 5205 (class 2606 OID 16589)
-- Name: propiedades propiedades_codigo_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.propiedades
    ADD CONSTRAINT propiedades_codigo_key UNIQUE (codigo);


--
-- TOC entry 5207 (class 2606 OID 16587)
-- Name: propiedades propiedades_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.propiedades
    ADD CONSTRAINT propiedades_pkey PRIMARY KEY (id_propiedad);


--
-- TOC entry 5239 (class 2606 OID 16909)
-- Name: recibos recibos_numero_recibo_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.recibos
    ADD CONSTRAINT recibos_numero_recibo_key UNIQUE (numero_recibo);


--
-- TOC entry 5241 (class 2606 OID 16907)
-- Name: recibos recibos_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.recibos
    ADD CONSTRAINT recibos_pkey PRIMARY KEY (id_recibo);


--
-- TOC entry 5195 (class 2606 OID 16536)
-- Name: usuarios usuarios_cedula_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.usuarios
    ADD CONSTRAINT usuarios_cedula_key UNIQUE (cedula);


--
-- TOC entry 5197 (class 2606 OID 16538)
-- Name: usuarios usuarios_correo_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.usuarios
    ADD CONSTRAINT usuarios_correo_key UNIQUE (correo);


--
-- TOC entry 5199 (class 2606 OID 16532)
-- Name: usuarios usuarios_pkey; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id_usuario);


--
-- TOC entry 5201 (class 2606 OID 16534)
-- Name: usuarios usuarios_usuario_key; Type: CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.usuarios
    ADD CONSTRAINT usuarios_usuario_key UNIQUE (usuario);


--
-- TOC entry 5248 (class 1259 OID 17141)
-- Name: ix_bitacora_filtros; Type: INDEX; Schema: inmo; Owner: -
--

CREATE INDEX ix_bitacora_filtros ON inmo.bitacora_auditoria USING btree (usuario_id, entidad, fecha_hora);


--
-- TOC entry 5210 (class 1259 OID 16632)
-- Name: ix_inv_propiedad; Type: INDEX; Schema: inmo; Owner: -
--

CREATE INDEX ix_inv_propiedad ON inmo.inventario_bienes USING btree (id_propiedad, area);


--
-- TOC entry 5233 (class 1259 OID 16816)
-- Name: ix_mov_prop_periodo; Type: INDEX; Schema: inmo; Owner: -
--

CREATE INDEX ix_mov_prop_periodo ON inmo.movimientos USING btree (id_propiedad, periodo);


--
-- TOC entry 5202 (class 1259 OID 16606)
-- Name: ix_prop_contador; Type: INDEX; Schema: inmo; Owner: -
--

CREATE INDEX ix_prop_contador ON inmo.propiedades USING btree (id_contador);


--
-- TOC entry 5203 (class 1259 OID 16605)
-- Name: ix_prop_propietario; Type: INDEX; Schema: inmo; Owner: -
--

CREATE INDEX ix_prop_propietario ON inmo.propiedades USING btree (id_propietario);


--
-- TOC entry 5228 (class 1259 OID 16749)
-- Name: ux_adm_vigente; Type: INDEX; Schema: inmo; Owner: -
--

CREATE UNIQUE INDEX ux_adm_vigente ON inmo.contratos_administracion USING btree (id_propiedad) WHERE (estado = 'VIGENTE'::inmo.estado_contrato);


--
-- TOC entry 5219 (class 1259 OID 16693)
-- Name: ux_arriendo_vigente; Type: INDEX; Schema: inmo; Owner: -
--

CREATE UNIQUE INDEX ux_arriendo_vigente ON inmo.contratos_arriendo USING btree (id_propiedad) WHERE (estado = 'VIGENTE'::inmo.estado_contrato);


--
-- TOC entry 5322 (class 2620 OID 17282)
-- Name: adecuaciones tg_aud_adecuaciones; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_adecuaciones AFTER INSERT OR DELETE OR UPDATE ON inmo.adecuaciones FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_adecuacion');


--
-- TOC entry 5305 (class 2620 OID 17277)
-- Name: contratos_administracion tg_aud_administracion; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_administracion AFTER INSERT OR DELETE OR UPDATE ON inmo.contratos_administracion FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_contrato_adm');


--
-- TOC entry 5302 (class 2620 OID 17276)
-- Name: contratos_arriendo tg_aud_arriendo; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_arriendo AFTER INSERT OR DELETE OR UPDATE ON inmo.contratos_arriendo FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_contrato');


--
-- TOC entry 5312 (class 2620 OID 17284)
-- Name: cierres_mes tg_aud_cierres; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_cierres AFTER INSERT OR DELETE OR UPDATE ON inmo.cierres_mes FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('periodo');


--
-- TOC entry 5320 (class 2620 OID 17283)
-- Name: documentos tg_aud_documentos; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_documentos AFTER INSERT OR DELETE OR UPDATE ON inmo.documentos FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_documento');


--
-- TOC entry 5321 (class 2620 OID 17281)
-- Name: facturas_admin tg_aud_facturas; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_facturas AFTER INSERT OR DELETE OR UPDATE ON inmo.facturas_admin FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_factura');


--
-- TOC entry 5309 (class 2620 OID 17280)
-- Name: informes_mensuales tg_aud_informes; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_informes AFTER INSERT OR DELETE OR UPDATE ON inmo.informes_mensuales FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_informe');


--
-- TOC entry 5301 (class 2620 OID 17278)
-- Name: inventario_bienes tg_aud_inventario; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_inventario AFTER INSERT OR DELETE OR UPDATE ON inmo.inventario_bienes FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_bien');


--
-- TOC entry 5310 (class 2620 OID 17279)
-- Name: movimientos tg_aud_movimientos; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_movimientos AFTER INSERT OR DELETE OR UPDATE ON inmo.movimientos FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_movimiento');


--
-- TOC entry 5298 (class 2620 OID 17275)
-- Name: propiedades tg_aud_propiedades; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_propiedades AFTER INSERT OR DELETE OR UPDATE ON inmo.propiedades FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_propiedad');


--
-- TOC entry 5313 (class 2620 OID 17328)
-- Name: recibos tg_aud_recibos; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_aud_recibos AFTER INSERT OR DELETE OR UPDATE ON inmo.recibos FOR EACH ROW EXECUTE FUNCTION inmo.fn_auditar('id_recibo');


--
-- TOC entry 5316 (class 2620 OID 17167)
-- Name: bitacora_auditoria tg_bitacora_inmutable; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_bitacora_inmutable BEFORE DELETE OR UPDATE ON inmo.bitacora_auditoria FOR EACH ROW EXECUTE FUNCTION inmo.fn_solo_insercion();


--
-- TOC entry 5317 (class 2620 OID 17169)
-- Name: bitacora_auditoria tg_bitacora_truncate; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_bitacora_truncate BEFORE TRUNCATE ON inmo.bitacora_auditoria FOR EACH STATEMENT EXECUTE FUNCTION inmo.fn_solo_insercion();


--
-- TOC entry 5315 (class 2620 OID 17101)
-- Name: contrato_admin_propiedad tg_contrato_admin_propiedad; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_contrato_admin_propiedad BEFORE INSERT OR UPDATE ON inmo.contrato_admin_propiedad FOR EACH ROW EXECUTE FUNCTION inmo.fn_valida_contrato_admin_propiedad();


--
-- TOC entry 5306 (class 2620 OID 17065)
-- Name: contratos_administracion tg_estado_adm; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_estado_adm BEFORE INSERT OR UPDATE ON inmo.contratos_administracion FOR EACH ROW EXECUTE FUNCTION inmo.fn_estado_contrato();


--
-- TOC entry 5303 (class 2620 OID 17064)
-- Name: contratos_arriendo tg_estado_arriendo; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_estado_arriendo BEFORE INSERT OR UPDATE ON inmo.contratos_arriendo FOR EACH ROW EXECUTE FUNCTION inmo.fn_estado_contrato();


--
-- TOC entry 5318 (class 2620 OID 17168)
-- Name: historial_cierre_periodo tg_historial_inmutable; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_historial_inmutable BEFORE DELETE OR UPDATE ON inmo.historial_cierre_periodo FOR EACH ROW EXECUTE FUNCTION inmo.fn_solo_insercion();


--
-- TOC entry 5319 (class 2620 OID 17170)
-- Name: historial_cierre_periodo tg_historial_truncate; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_historial_truncate BEFORE TRUNCATE ON inmo.historial_cierre_periodo FOR EACH STATEMENT EXECUTE FUNCTION inmo.fn_solo_insercion();


--
-- TOC entry 5311 (class 2620 OID 16838)
-- Name: movimientos tg_mes_cerrado; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_mes_cerrado BEFORE INSERT OR DELETE OR UPDATE ON inmo.movimientos FOR EACH ROW EXECUTE FUNCTION inmo.fn_bloquea_mes_cerrado();


--
-- TOC entry 5307 (class 2620 OID 16836)
-- Name: contratos_administracion tg_modalidad_adm; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_modalidad_adm BEFORE INSERT OR UPDATE ON inmo.contratos_administracion FOR EACH ROW EXECUTE FUNCTION inmo.fn_valida_modalidad_contrato();


--
-- TOC entry 5304 (class 2620 OID 16835)
-- Name: contratos_arriendo tg_modalidad_arriendo; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_modalidad_arriendo BEFORE INSERT OR UPDATE ON inmo.contratos_arriendo FOR EACH ROW EXECUTE FUNCTION inmo.fn_valida_modalidad_contrato();


--
-- TOC entry 5299 (class 2620 OID 17056)
-- Name: propiedades tg_modalidad_inmutable; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_modalidad_inmutable BEFORE UPDATE OF modalidad ON inmo.propiedades FOR EACH ROW EXECUTE FUNCTION inmo.fn_modalidad_inmutable();


--
-- TOC entry 5300 (class 2620 OID 16833)
-- Name: propiedades tg_roles_propiedad; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_roles_propiedad BEFORE INSERT OR UPDATE ON inmo.propiedades FOR EACH ROW EXECUTE FUNCTION inmo.fn_valida_roles_propiedad();


--
-- TOC entry 5308 (class 2620 OID 17103)
-- Name: contratos_administracion tg_sync_contrato_admin; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_sync_contrato_admin AFTER INSERT ON inmo.contratos_administracion FOR EACH ROW EXECUTE FUNCTION inmo.fn_sync_contrato_admin();


--
-- TOC entry 5314 (class 2620 OID 17327)
-- Name: recibos tg_valida_recibo; Type: TRIGGER; Schema: inmo; Owner: -
--

CREATE TRIGGER tg_valida_recibo BEFORE INSERT OR UPDATE ON inmo.recibos FOR EACH ROW EXECUTE FUNCTION inmo.fn_valida_recibo();


--
-- TOC entry 5295 (class 2606 OID 17254)
-- Name: adecuaciones adecuaciones_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.adecuaciones
    ADD CONSTRAINT adecuaciones_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5296 (class 2606 OID 17259)
-- Name: adecuaciones adecuaciones_registrado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.adecuaciones
    ADD CONSTRAINT adecuaciones_registrado_por_fkey FOREIGN KEY (registrado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5268 (class 2606 OID 16647)
-- Name: arrendatarios arrendatarios_registrado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.arrendatarios
    ADD CONSTRAINT arrendatarios_registrado_por_fkey FOREIGN KEY (registrado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5297 (class 2606 OID 17384)
-- Name: avisos_vencimiento avisos_vencimiento_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.avisos_vencimiento
    ADD CONSTRAINT avisos_vencimiento_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5279 (class 2606 OID 16827)
-- Name: cierres_mes cierres_mes_cerrado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.cierres_mes
    ADD CONSTRAINT cierres_mes_cerrado_por_fkey FOREIGN KEY (cerrado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5280 (class 2606 OID 17117)
-- Name: cierres_mes cierres_mes_id_propietario_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.cierres_mes
    ADD CONSTRAINT cierres_mes_id_propietario_fkey FOREIGN KEY (id_propietario) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5286 (class 2606 OID 17090)
-- Name: contrato_admin_propiedad contrato_admin_propiedad_id_contrato_adm_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contrato_admin_propiedad
    ADD CONSTRAINT contrato_admin_propiedad_id_contrato_adm_fkey FOREIGN KEY (id_contrato_adm) REFERENCES inmo.contratos_administracion(id_contrato_adm) ON DELETE CASCADE;


--
-- TOC entry 5287 (class 2606 OID 17095)
-- Name: contrato_admin_propiedad contrato_admin_propiedad_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contrato_admin_propiedad
    ADD CONSTRAINT contrato_admin_propiedad_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5271 (class 2606 OID 16744)
-- Name: contratos_administracion contratos_administracion_id_admin_externo_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contratos_administracion
    ADD CONSTRAINT contratos_administracion_id_admin_externo_fkey FOREIGN KEY (id_admin_externo) REFERENCES inmo.administradores_externos(id_admin_externo);


--
-- TOC entry 5272 (class 2606 OID 16739)
-- Name: contratos_administracion contratos_administracion_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contratos_administracion
    ADD CONSTRAINT contratos_administracion_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5269 (class 2606 OID 16688)
-- Name: contratos_arriendo contratos_arriendo_id_arrendatario_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contratos_arriendo
    ADD CONSTRAINT contratos_arriendo_id_arrendatario_fkey FOREIGN KEY (id_arrendatario) REFERENCES inmo.arrendatarios(id_arrendatario);


--
-- TOC entry 5270 (class 2606 OID 16683)
-- Name: contratos_arriendo contratos_arriendo_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.contratos_arriendo
    ADD CONSTRAINT contratos_arriendo_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5290 (class 2606 OID 17195)
-- Name: documentos documentos_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.documentos
    ADD CONSTRAINT documentos_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5291 (class 2606 OID 17200)
-- Name: documentos documentos_usuario_carga_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.documentos
    ADD CONSTRAINT documentos_usuario_carga_fkey FOREIGN KEY (usuario_carga) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5292 (class 2606 OID 17224)
-- Name: facturas_admin facturas_admin_id_contrato_adm_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.facturas_admin
    ADD CONSTRAINT facturas_admin_id_contrato_adm_fkey FOREIGN KEY (id_contrato_adm) REFERENCES inmo.contratos_administracion(id_contrato_adm);


--
-- TOC entry 5293 (class 2606 OID 17229)
-- Name: facturas_admin facturas_admin_id_documento_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.facturas_admin
    ADD CONSTRAINT facturas_admin_id_documento_fkey FOREIGN KEY (id_documento) REFERENCES inmo.documentos(id_documento);


--
-- TOC entry 5294 (class 2606 OID 17234)
-- Name: facturas_admin facturas_admin_registrado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.facturas_admin
    ADD CONSTRAINT facturas_admin_registrado_por_fkey FOREIGN KEY (registrado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5288 (class 2606 OID 17156)
-- Name: historial_cierre_periodo historial_cierre_periodo_propietario_id_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.historial_cierre_periodo
    ADD CONSTRAINT historial_cierre_periodo_propietario_id_fkey FOREIGN KEY (propietario_id) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5289 (class 2606 OID 17161)
-- Name: historial_cierre_periodo historial_cierre_periodo_usuario_id_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.historial_cierre_periodo
    ADD CONSTRAINT historial_cierre_periodo_usuario_id_fkey FOREIGN KEY (usuario_id) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5273 (class 2606 OID 16779)
-- Name: informes_mensuales informes_mensuales_cargado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.informes_mensuales
    ADD CONSTRAINT informes_mensuales_cargado_por_fkey FOREIGN KEY (cargado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5274 (class 2606 OID 17110)
-- Name: informes_mensuales informes_mensuales_id_contrato_adm_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.informes_mensuales
    ADD CONSTRAINT informes_mensuales_id_contrato_adm_fkey FOREIGN KEY (id_contrato_adm) REFERENCES inmo.contratos_administracion(id_contrato_adm);


--
-- TOC entry 5275 (class 2606 OID 16774)
-- Name: informes_mensuales informes_mensuales_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.informes_mensuales
    ADD CONSTRAINT informes_mensuales_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5267 (class 2606 OID 16627)
-- Name: inventario_bienes inventario_bienes_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.inventario_bienes
    ADD CONSTRAINT inventario_bienes_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad) ON DELETE CASCADE;


--
-- TOC entry 5276 (class 2606 OID 16806)
-- Name: movimientos movimientos_id_informe_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.movimientos
    ADD CONSTRAINT movimientos_id_informe_fkey FOREIGN KEY (id_informe) REFERENCES inmo.informes_mensuales(id_informe);


--
-- TOC entry 5277 (class 2606 OID 16801)
-- Name: movimientos movimientos_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.movimientos
    ADD CONSTRAINT movimientos_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5278 (class 2606 OID 16811)
-- Name: movimientos movimientos_registrado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.movimientos
    ADD CONSTRAINT movimientos_registrado_por_fkey FOREIGN KEY (registrado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5285 (class 2606 OID 17076)
-- Name: parametros parametros_actualizado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.parametros
    ADD CONSTRAINT parametros_actualizado_por_fkey FOREIGN KEY (actualizado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5264 (class 2606 OID 16595)
-- Name: propiedades propiedades_id_contador_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.propiedades
    ADD CONSTRAINT propiedades_id_contador_fkey FOREIGN KEY (id_contador) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5265 (class 2606 OID 16590)
-- Name: propiedades propiedades_id_propietario_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.propiedades
    ADD CONSTRAINT propiedades_id_propietario_fkey FOREIGN KEY (id_propietario) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5266 (class 2606 OID 16600)
-- Name: propiedades propiedades_registrado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.propiedades
    ADD CONSTRAINT propiedades_registrado_por_fkey FOREIGN KEY (registrado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5281 (class 2606 OID 16925)
-- Name: recibos recibos_emitido_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.recibos
    ADD CONSTRAINT recibos_emitido_por_fkey FOREIGN KEY (emitido_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5282 (class 2606 OID 16915)
-- Name: recibos recibos_id_arrendatario_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.recibos
    ADD CONSTRAINT recibos_id_arrendatario_fkey FOREIGN KEY (id_arrendatario) REFERENCES inmo.arrendatarios(id_arrendatario);


--
-- TOC entry 5283 (class 2606 OID 16910)
-- Name: recibos recibos_id_contrato_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.recibos
    ADD CONSTRAINT recibos_id_contrato_fkey FOREIGN KEY (id_contrato) REFERENCES inmo.contratos_arriendo(id_contrato);


--
-- TOC entry 5284 (class 2606 OID 16920)
-- Name: recibos recibos_id_propiedad_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.recibos
    ADD CONSTRAINT recibos_id_propiedad_fkey FOREIGN KEY (id_propiedad) REFERENCES inmo.propiedades(id_propiedad);


--
-- TOC entry 5263 (class 2606 OID 16539)
-- Name: usuarios usuarios_creado_por_fkey; Type: FK CONSTRAINT; Schema: inmo; Owner: -
--

ALTER TABLE ONLY inmo.usuarios
    ADD CONSTRAINT usuarios_creado_por_fkey FOREIGN KEY (creado_por) REFERENCES inmo.usuarios(id_usuario);


--
-- TOC entry 5524 (class 3256 OID 17269)
-- Name: adecuaciones ade_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY ade_select ON inmo.adecuaciones FOR SELECT USING (inmo.puede_ver_propiedad(id_propiedad));


--
-- TOC entry 5525 (class 3256 OID 17270)
-- Name: adecuaciones ade_write; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY ade_write ON inmo.adecuaciones USING ((inmo.es_admin() OR inmo.es_dueno(id_propiedad))) WITH CHECK (((inmo.es_admin() OR inmo.es_dueno(id_propiedad)) AND (registrado_por = inmo.app_usuario())));


--
-- TOC entry 5492 (class 0 OID 17240)
-- Dependencies: 272
-- Name: adecuaciones; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.adecuaciones ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5507 (class 3256 OID 16875)
-- Name: contratos_administracion adm_all; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY adm_all ON inmo.contratos_administracion USING ((inmo.es_admin() OR inmo.es_dueno(id_propiedad))) WITH CHECK ((inmo.es_admin() OR inmo.es_dueno(id_propiedad)));


--
-- TOC entry 5480 (class 0 OID 16695)
-- Dependencies: 240
-- Name: administradores_externos; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.administradores_externos ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5504 (class 3256 OID 16871)
-- Name: contratos_arriendo arr_all; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY arr_all ON inmo.contratos_arriendo USING ((inmo.es_admin() OR inmo.es_dueno(id_propiedad))) WITH CHECK ((inmo.es_admin() OR inmo.es_dueno(id_propiedad)));


--
-- TOC entry 5505 (class 3256 OID 16872)
-- Name: arrendatarios arrendatario_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY arrendatario_select ON inmo.arrendatarios FOR SELECT USING ((inmo.es_admin() OR (registrado_por = inmo.app_usuario()) OR (EXISTS ( SELECT 1
   FROM inmo.contratos_arriendo c
  WHERE (c.id_arrendatario = arrendatarios.id_arrendatario)))));


--
-- TOC entry 5499 (class 3256 OID 16874)
-- Name: arrendatarios arrendatario_update; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY arrendatario_update ON inmo.arrendatarios FOR UPDATE USING ((inmo.es_admin() OR (registrado_por = inmo.app_usuario()) OR (EXISTS ( SELECT 1
   FROM inmo.contratos_arriendo c
  WHERE (c.id_arrendatario = arrendatarios.id_arrendatario)))));


--
-- TOC entry 5506 (class 3256 OID 16873)
-- Name: arrendatarios arrendatario_write; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY arrendatario_write ON inmo.arrendatarios FOR INSERT WITH CHECK (((inmo.app_rol() = ANY (ARRAY['ADMINISTRADOR'::inmo.rol_usuario, 'PROPIETARIO'::inmo.rol_usuario])) AND (registrado_por = inmo.app_usuario())));


--
-- TOC entry 5478 (class 0 OID 16634)
-- Dependencies: 236
-- Name: arrendatarios; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.arrendatarios ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5533 (class 3256 OID 17389)
-- Name: avisos_vencimiento avi_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY avi_select ON inmo.avisos_vencimiento FOR SELECT USING (inmo.puede_ver_propiedad(id_propiedad));


--
-- TOC entry 5534 (class 3256 OID 17390)
-- Name: avisos_vencimiento avi_update; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY avi_update ON inmo.avisos_vencimiento FOR UPDATE USING (inmo.es_admin()) WITH CHECK (inmo.es_admin());


--
-- TOC entry 5493 (class 0 OID 17365)
-- Dependencies: 279
-- Name: avisos_vencimiento; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.avisos_vencimiento ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5527 (class 3256 OID 17273)
-- Name: bitacora_auditoria bit_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY bit_select ON inmo.bitacora_auditoria FOR SELECT USING (inmo.es_admin());


--
-- TOC entry 5488 (class 0 OID 17128)
-- Dependencies: 264
-- Name: bitacora_auditoria; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.bitacora_auditoria ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5514 (class 3256 OID 17105)
-- Name: contrato_admin_propiedad cap_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY cap_select ON inmo.contrato_admin_propiedad FOR SELECT USING (inmo.puede_ver_propiedad(id_propiedad));


--
-- TOC entry 5515 (class 3256 OID 17106)
-- Name: contrato_admin_propiedad cap_write; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY cap_write ON inmo.contrato_admin_propiedad USING ((inmo.es_admin() OR inmo.es_dueno(id_propiedad))) WITH CHECK ((inmo.es_admin() OR inmo.es_dueno(id_propiedad)));


--
-- TOC entry 5517 (class 3256 OID 17125)
-- Name: cierres_mes cierre_insert; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY cierre_insert ON inmo.cierres_mes FOR INSERT WITH CHECK (((cerrado_por = inmo.app_usuario()) AND (inmo.es_admin() OR ((inmo.app_rol() = 'PROPIETARIO'::inmo.rol_usuario) AND (id_propietario = inmo.app_usuario())))));


--
-- TOC entry 5518 (class 3256 OID 17126)
-- Name: cierres_mes cierre_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY cierre_select ON inmo.cierres_mes FOR SELECT USING ((inmo.es_admin() OR (id_propietario = inmo.app_usuario()) OR ((inmo.app_rol() = 'CONTADOR'::inmo.rol_usuario) AND (EXISTS ( SELECT 1
   FROM inmo.propiedades p
  WHERE ((p.id_propietario = cierres_mes.id_propietario) AND (p.id_contador = inmo.app_usuario())))))));


--
-- TOC entry 5484 (class 0 OID 16817)
-- Dependencies: 247
-- Name: cierres_mes; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.cierres_mes ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5487 (class 0 OID 17083)
-- Dependencies: 262
-- Name: contrato_admin_propiedad; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.contrato_admin_propiedad ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5481 (class 0 OID 16711)
-- Dependencies: 242
-- Name: contratos_administracion; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.contratos_administracion ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5479 (class 0 OID 16653)
-- Dependencies: 238
-- Name: contratos_arriendo; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.contratos_arriendo ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5520 (class 3256 OID 17266)
-- Name: documentos doc_insert; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY doc_insert ON inmo.documentos FOR INSERT WITH CHECK (((inmo.es_admin() OR inmo.es_dueno(id_propiedad)) AND (usuario_carga = inmo.app_usuario())));


--
-- TOC entry 5519 (class 3256 OID 17265)
-- Name: documentos doc_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY doc_select ON inmo.documentos FOR SELECT USING (inmo.puede_ver_propiedad(id_propiedad));


--
-- TOC entry 5490 (class 0 OID 17173)
-- Dependencies: 268
-- Name: documentos; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.documentos ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5508 (class 3256 OID 16876)
-- Name: administradores_externos ext_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY ext_select ON inmo.administradores_externos FOR SELECT USING ((inmo.app_rol() = ANY (ARRAY['ADMINISTRADOR'::inmo.rol_usuario, 'PROPIETARIO'::inmo.rol_usuario])));


--
-- TOC entry 5509 (class 3256 OID 16877)
-- Name: administradores_externos ext_write; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY ext_write ON inmo.administradores_externos USING (inmo.es_admin()) WITH CHECK (inmo.es_admin());


--
-- TOC entry 5521 (class 3256 OID 17267)
-- Name: facturas_admin fac_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY fac_select ON inmo.facturas_admin FOR SELECT USING ((inmo.es_admin() OR inmo.es_dueno_contrato_adm(id_contrato_adm)));


--
-- TOC entry 5523 (class 3256 OID 17268)
-- Name: facturas_admin fac_write; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY fac_write ON inmo.facturas_admin USING ((inmo.es_admin() OR inmo.es_dueno_contrato_adm(id_contrato_adm))) WITH CHECK (((inmo.es_admin() OR inmo.es_dueno_contrato_adm(id_contrato_adm)) AND (registrado_por = inmo.app_usuario())));


--
-- TOC entry 5491 (class 0 OID 17206)
-- Dependencies: 270
-- Name: facturas_admin; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.facturas_admin ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5528 (class 3256 OID 17274)
-- Name: historial_cierre_periodo his_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY his_select ON inmo.historial_cierre_periodo FOR SELECT USING ((inmo.es_admin() OR (propietario_id = inmo.app_usuario())));


--
-- TOC entry 5489 (class 0 OID 17143)
-- Dependencies: 266
-- Name: historial_cierre_periodo; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.historial_cierre_periodo ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5516 (class 3256 OID 17116)
-- Name: informes_mensuales inf_insert; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY inf_insert ON inmo.informes_mensuales FOR INSERT WITH CHECK (((inmo.es_admin() OR inmo.es_dueno(id_propiedad)) AND (cargado_por = inmo.app_usuario())));


--
-- TOC entry 5510 (class 3256 OID 16878)
-- Name: informes_mensuales inf_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY inf_select ON inmo.informes_mensuales FOR SELECT USING (inmo.puede_ver_propiedad(id_propiedad));


--
-- TOC entry 5482 (class 0 OID 16751)
-- Dependencies: 244
-- Name: informes_mensuales; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.informes_mensuales ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5502 (class 3256 OID 16869)
-- Name: inventario_bienes inv_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY inv_select ON inmo.inventario_bienes FOR SELECT USING (inmo.puede_ver_propiedad(id_propiedad));


--
-- TOC entry 5503 (class 3256 OID 16870)
-- Name: inventario_bienes inv_write; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY inv_write ON inmo.inventario_bienes USING ((inmo.es_admin() OR inmo.es_dueno(id_propiedad))) WITH CHECK ((inmo.es_admin() OR inmo.es_dueno(id_propiedad)));


--
-- TOC entry 5477 (class 0 OID 16608)
-- Dependencies: 234
-- Name: inventario_bienes; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.inventario_bienes ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5531 (class 3256 OID 17324)
-- Name: movimientos mov_delete; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY mov_delete ON inmo.movimientos FOR DELETE USING ((inmo.es_admin() OR inmo.es_contador_de(id_propiedad)));


--
-- TOC entry 5522 (class 3256 OID 17322)
-- Name: movimientos mov_insert; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY mov_insert ON inmo.movimientos FOR INSERT WITH CHECK (((inmo.es_admin() OR inmo.es_contador_de(id_propiedad)) AND (registrado_por = inmo.app_usuario())));


--
-- TOC entry 5511 (class 3256 OID 16880)
-- Name: movimientos mov_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY mov_select ON inmo.movimientos FOR SELECT USING (inmo.puede_ver_propiedad(id_propiedad));


--
-- TOC entry 5530 (class 3256 OID 17323)
-- Name: movimientos mov_update; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY mov_update ON inmo.movimientos FOR UPDATE USING ((inmo.es_admin() OR inmo.es_contador_de(id_propiedad))) WITH CHECK ((inmo.es_admin() OR inmo.es_contador_de(id_propiedad)));


--
-- TOC entry 5483 (class 0 OID 16785)
-- Dependencies: 246
-- Name: movimientos; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.movimientos ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5512 (class 3256 OID 17081)
-- Name: parametros par_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY par_select ON inmo.parametros FOR SELECT USING ((inmo.app_usuario() IS NOT NULL));


--
-- TOC entry 5513 (class 3256 OID 17082)
-- Name: parametros par_write; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY par_write ON inmo.parametros FOR UPDATE USING (inmo.es_admin()) WITH CHECK (inmo.es_admin());


--
-- TOC entry 5486 (class 0 OID 17067)
-- Dependencies: 261
-- Name: parametros; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.parametros ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5501 (class 3256 OID 16868)
-- Name: propiedades prop_delete; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY prop_delete ON inmo.propiedades FOR DELETE USING (inmo.es_admin());


--
-- TOC entry 5498 (class 3256 OID 16866)
-- Name: propiedades prop_insert; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY prop_insert ON inmo.propiedades FOR INSERT WITH CHECK ((inmo.es_admin() OR ((inmo.app_rol() = 'PROPIETARIO'::inmo.rol_usuario) AND (id_propietario = inmo.app_usuario()))));


--
-- TOC entry 5497 (class 3256 OID 16865)
-- Name: propiedades prop_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY prop_select ON inmo.propiedades FOR SELECT USING ((inmo.es_admin() OR ((inmo.app_rol() = 'PROPIETARIO'::inmo.rol_usuario) AND (id_propietario = inmo.app_usuario())) OR ((inmo.app_rol() = 'CONTADOR'::inmo.rol_usuario) AND (id_contador = inmo.app_usuario()))));


--
-- TOC entry 5500 (class 3256 OID 16867)
-- Name: propiedades prop_update; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY prop_update ON inmo.propiedades FOR UPDATE USING ((inmo.es_admin() OR ((inmo.app_rol() = 'PROPIETARIO'::inmo.rol_usuario) AND (id_propietario = inmo.app_usuario())))) WITH CHECK ((inmo.es_admin() OR ((inmo.app_rol() = 'PROPIETARIO'::inmo.rol_usuario) AND (id_propietario = inmo.app_usuario()))));


--
-- TOC entry 5476 (class 0 OID 16546)
-- Dependencies: 232
-- Name: propiedades; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.propiedades ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5526 (class 3256 OID 17271)
-- Name: recibos rec_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY rec_select ON inmo.recibos FOR SELECT USING (inmo.puede_ver_propiedad(id_propiedad));


--
-- TOC entry 5532 (class 3256 OID 17325)
-- Name: recibos rec_write; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY rec_write ON inmo.recibos USING ((inmo.es_admin() OR inmo.es_dueno(id_propiedad) OR inmo.es_contador_de(id_propiedad))) WITH CHECK ((inmo.es_admin() OR inmo.es_dueno(id_propiedad) OR inmo.es_contador_de(id_propiedad)));


--
-- TOC entry 5485 (class 0 OID 16892)
-- Dependencies: 249
-- Name: recibos; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.recibos ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5495 (class 3256 OID 16863)
-- Name: usuarios usr_insert; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY usr_insert ON inmo.usuarios FOR INSERT WITH CHECK (inmo.es_admin());


--
-- TOC entry 5494 (class 3256 OID 16861)
-- Name: usuarios usr_select; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY usr_select ON inmo.usuarios FOR SELECT USING ((inmo.es_admin() OR (id_usuario = inmo.app_usuario()) OR (EXISTS ( SELECT 1
   FROM inmo.propiedades p
  WHERE ((p.id_propietario = usuarios.id_usuario) OR (p.id_contador = usuarios.id_usuario))))));


--
-- TOC entry 5529 (class 3256 OID 16862)
-- Name: usuarios usr_select_contadores; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY usr_select_contadores ON inmo.usuarios FOR SELECT USING (((inmo.app_rol() = 'PROPIETARIO'::inmo.rol_usuario) AND (rol = 'CONTADOR'::inmo.rol_usuario)));


--
-- TOC entry 5496 (class 3256 OID 16864)
-- Name: usuarios usr_update; Type: POLICY; Schema: inmo; Owner: -
--

CREATE POLICY usr_update ON inmo.usuarios FOR UPDATE USING ((inmo.es_admin() OR (id_usuario = inmo.app_usuario()))) WITH CHECK ((inmo.es_admin() OR ((id_usuario = inmo.app_usuario()) AND (rol = inmo.app_rol()))));


--
-- TOC entry 5475 (class 0 OID 16514)
-- Dependencies: 229
-- Name: usuarios; Type: ROW SECURITY; Schema: inmo; Owner: -
--

ALTER TABLE inmo.usuarios ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5540 (class 0 OID 0)
-- Dependencies: 7
-- Name: SCHEMA inmo; Type: ACL; Schema: -; Owner: -
--

GRANT USAGE ON SCHEMA inmo TO app_inmobiliaria;


--
-- TOC entry 5541 (class 0 OID 0)
-- Dependencies: 333
-- Name: FUNCTION app_rol(); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.app_rol() TO app_inmobiliaria;


--
-- TOC entry 5542 (class 0 OID 0)
-- Dependencies: 326
-- Name: FUNCTION app_usuario(); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.app_usuario() TO app_inmobiliaria;


--
-- TOC entry 5543 (class 0 OID 0)
-- Dependencies: 334
-- Name: FUNCTION es_admin(); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.es_admin() TO app_inmobiliaria;


--
-- TOC entry 5544 (class 0 OID 0)
-- Dependencies: 336
-- Name: FUNCTION es_dueno(p integer); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.es_dueno(p integer) TO app_inmobiliaria;


--
-- TOC entry 5545 (class 0 OID 0)
-- Dependencies: 342
-- Name: FUNCTION fn_bloquea_mes_cerrado(); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.fn_bloquea_mes_cerrado() TO app_inmobiliaria;


--
-- TOC entry 5546 (class 0 OID 0)
-- Dependencies: 337
-- Name: FUNCTION fn_login(p_usuario text, p_clave text); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.fn_login(p_usuario text, p_clave text) TO app_inmobiliaria;


--
-- TOC entry 5547 (class 0 OID 0)
-- Dependencies: 351
-- Name: FUNCTION fn_reabrir_mes(p_periodo date, p_propietario integer, p_motivo text); Type: ACL; Schema: inmo; Owner: -
--

REVOKE ALL ON FUNCTION inmo.fn_reabrir_mes(p_periodo date, p_propietario integer, p_motivo text) FROM PUBLIC;
GRANT ALL ON FUNCTION inmo.fn_reabrir_mes(p_periodo date, p_propietario integer, p_motivo text) TO app_inmobiliaria;


--
-- TOC entry 5548 (class 0 OID 0)
-- Dependencies: 320
-- Name: FUNCTION fn_valida_modalidad_contrato(); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.fn_valida_modalidad_contrato() TO app_inmobiliaria;


--
-- TOC entry 5549 (class 0 OID 0)
-- Dependencies: 347
-- Name: FUNCTION fn_valida_roles_propiedad(); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.fn_valida_roles_propiedad() TO app_inmobiliaria;


--
-- TOC entry 5550 (class 0 OID 0)
-- Dependencies: 338
-- Name: FUNCTION puede_ver_propiedad(p integer); Type: ACL; Schema: inmo; Owner: -
--

GRANT ALL ON FUNCTION inmo.puede_ver_propiedad(p integer) TO app_inmobiliaria;


--
-- TOC entry 5551 (class 0 OID 0)
-- Dependencies: 272
-- Name: TABLE adecuaciones; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.adecuaciones TO app_inmobiliaria;


--
-- TOC entry 5553 (class 0 OID 0)
-- Dependencies: 240
-- Name: TABLE administradores_externos; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.administradores_externos TO app_inmobiliaria;


--
-- TOC entry 5554 (class 0 OID 0)
-- Dependencies: 239
-- Name: SEQUENCE administradores_externos_id_admin_externo_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.administradores_externos_id_admin_externo_seq TO app_inmobiliaria;


--
-- TOC entry 5555 (class 0 OID 0)
-- Dependencies: 236
-- Name: TABLE arrendatarios; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.arrendatarios TO app_inmobiliaria;


--
-- TOC entry 5556 (class 0 OID 0)
-- Dependencies: 235
-- Name: SEQUENCE arrendatarios_id_arrendatario_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.arrendatarios_id_arrendatario_seq TO app_inmobiliaria;


--
-- TOC entry 5557 (class 0 OID 0)
-- Dependencies: 279
-- Name: TABLE avisos_vencimiento; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,UPDATE ON TABLE inmo.avisos_vencimiento TO app_inmobiliaria;


--
-- TOC entry 5558 (class 0 OID 0)
-- Dependencies: 264
-- Name: TABLE bitacora_auditoria; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT ON TABLE inmo.bitacora_auditoria TO app_inmobiliaria;


--
-- TOC entry 5559 (class 0 OID 0)
-- Dependencies: 247
-- Name: TABLE cierres_mes; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT ON TABLE inmo.cierres_mes TO app_inmobiliaria;


--
-- TOC entry 5560 (class 0 OID 0)
-- Dependencies: 262
-- Name: TABLE contrato_admin_propiedad; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.contrato_admin_propiedad TO app_inmobiliaria;


--
-- TOC entry 5561 (class 0 OID 0)
-- Dependencies: 242
-- Name: TABLE contratos_administracion; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.contratos_administracion TO app_inmobiliaria;


--
-- TOC entry 5562 (class 0 OID 0)
-- Dependencies: 241
-- Name: SEQUENCE contratos_administracion_id_contrato_adm_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.contratos_administracion_id_contrato_adm_seq TO app_inmobiliaria;


--
-- TOC entry 5565 (class 0 OID 0)
-- Dependencies: 238
-- Name: TABLE contratos_arriendo; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.contratos_arriendo TO app_inmobiliaria;


--
-- TOC entry 5566 (class 0 OID 0)
-- Dependencies: 237
-- Name: SEQUENCE contratos_arriendo_id_contrato_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.contratos_arriendo_id_contrato_seq TO app_inmobiliaria;


--
-- TOC entry 5567 (class 0 OID 0)
-- Dependencies: 268
-- Name: TABLE documentos; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.documentos TO app_inmobiliaria;


--
-- TOC entry 5568 (class 0 OID 0)
-- Dependencies: 270
-- Name: TABLE facturas_admin; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.facturas_admin TO app_inmobiliaria;


--
-- TOC entry 5569 (class 0 OID 0)
-- Dependencies: 266
-- Name: TABLE historial_cierre_periodo; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT ON TABLE inmo.historial_cierre_periodo TO app_inmobiliaria;


--
-- TOC entry 5570 (class 0 OID 0)
-- Dependencies: 244
-- Name: TABLE informes_mensuales; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.informes_mensuales TO app_inmobiliaria;


--
-- TOC entry 5571 (class 0 OID 0)
-- Dependencies: 243
-- Name: SEQUENCE informes_mensuales_id_informe_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.informes_mensuales_id_informe_seq TO app_inmobiliaria;


--
-- TOC entry 5572 (class 0 OID 0)
-- Dependencies: 234
-- Name: TABLE inventario_bienes; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.inventario_bienes TO app_inmobiliaria;


--
-- TOC entry 5573 (class 0 OID 0)
-- Dependencies: 233
-- Name: SEQUENCE inventario_bienes_id_bien_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.inventario_bienes_id_bien_seq TO app_inmobiliaria;


--
-- TOC entry 5574 (class 0 OID 0)
-- Dependencies: 246
-- Name: TABLE movimientos; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.movimientos TO app_inmobiliaria;


--
-- TOC entry 5575 (class 0 OID 0)
-- Dependencies: 245
-- Name: SEQUENCE movimientos_id_movimiento_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.movimientos_id_movimiento_seq TO app_inmobiliaria;


--
-- TOC entry 5576 (class 0 OID 0)
-- Dependencies: 261
-- Name: TABLE parametros; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,UPDATE ON TABLE inmo.parametros TO app_inmobiliaria;


--
-- TOC entry 5577 (class 0 OID 0)
-- Dependencies: 230
-- Name: SEQUENCE seq_codigo_propiedad; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.seq_codigo_propiedad TO app_inmobiliaria;


--
-- TOC entry 5578 (class 0 OID 0)
-- Dependencies: 232
-- Name: TABLE propiedades; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.propiedades TO app_inmobiliaria;


--
-- TOC entry 5579 (class 0 OID 0)
-- Dependencies: 231
-- Name: SEQUENCE propiedades_id_propiedad_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.propiedades_id_propiedad_seq TO app_inmobiliaria;


--
-- TOC entry 5581 (class 0 OID 0)
-- Dependencies: 249
-- Name: TABLE recibos; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.recibos TO app_inmobiliaria;


--
-- TOC entry 5583 (class 0 OID 0)
-- Dependencies: 229
-- Name: TABLE usuarios; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE inmo.usuarios TO app_inmobiliaria;


--
-- TOC entry 5584 (class 0 OID 0)
-- Dependencies: 228
-- Name: SEQUENCE usuarios_id_usuario_seq; Type: ACL; Schema: inmo; Owner: -
--

GRANT USAGE ON SEQUENCE inmo.usuarios_id_usuario_seq TO app_inmobiliaria;


--
-- TOC entry 5585 (class 0 OID 0)
-- Dependencies: 277
-- Name: TABLE v_contratos_por_vencer; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT ON TABLE inmo.v_contratos_por_vencer TO app_inmobiliaria;


--
-- TOC entry 5586 (class 0 OID 0)
-- Dependencies: 273
-- Name: TABLE v_finanzas_mensuales; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT ON TABLE inmo.v_finanzas_mensuales TO app_inmobiliaria;


--
-- TOC entry 5587 (class 0 OID 0)
-- Dependencies: 274
-- Name: TABLE v_inventario_valorizado; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT ON TABLE inmo.v_inventario_valorizado TO app_inmobiliaria;


--
-- TOC entry 5588 (class 0 OID 0)
-- Dependencies: 275
-- Name: TABLE v_rentabilidad; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT ON TABLE inmo.v_rentabilidad TO app_inmobiliaria;


--
-- TOC entry 5589 (class 0 OID 0)
-- Dependencies: 276
-- Name: TABLE v_rentabilidad_porcentaje; Type: ACL; Schema: inmo; Owner: -
--

GRANT SELECT ON TABLE inmo.v_rentabilidad_porcentaje TO app_inmobiliaria;


-- Completed on 2026-12-14 10:22:28

--
-- PostgreSQL database dump complete
--

\unrestrict CYBebdUgTLKdJgxksr7FmCJSxZ3YNt6X5PE9tRfFo88n6KuorLb36MWXZfUEDdc

