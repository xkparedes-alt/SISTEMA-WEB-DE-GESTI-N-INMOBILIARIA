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
-- =====================================================================
-- v4 (14/12/2026, tras las migraciones 02 a 05 · CR-03) · CV-05 · Montos y cálculos (RNF-02, RF-20, RF-26, RF-28, RNF-10)
-- Requiere haber ejecutado antes 00_preparar.sql en la misma sesión.
-- Datos sintéticos con id 99xxxx y periodo 2031; todo se revierte.
-- =====================================================================
DELETE FROM resultado_cv WHERE caso = 'CV-05';
DO $$
DECLARE r jsonb := '[]'; v text; s text := '';
BEGIN
  BEGIN
    -- Preparación (como propietario sintético 990001)
    s := s || pg_temp.vv($q$INSERT INTO usuarios (id_usuario, usuario, clave_hash, rol, nombres, apellidos) OVERRIDING SYSTEM VALUE
         VALUES (990001, 'vv_prop_a', crypt('Prueba#2026', gen_salt('bf')), 'PROPIETARIO', 'Propietario', 'Sintético A')$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO propiedades (id_propiedad, codigo, id_propietario, nombre, modalidad, ciudad, metros_cuadrados, amoblada, valor_mensual, registrado_por) OVERRIDING SYSTEM VALUE
         VALUES (990101, 'VV-T01', 990001, 'Casa sintética temporal', 'TEMPORAL', 'Quito', 120, true, 800, 990001)$q$, 990001) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO inventario_bienes (id_bien, id_propiedad, area, descripcion, categoria, cantidad, valor) OVERRIDING SYSTEM VALUE
         VALUES (990201, 990101, 'COMEDOR', 'Silla de comedor', 'Mobiliario', 4, 25.00)$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO administradores_externos (id_admin_externo, razon_social, ruc, representante) OVERRIDING SYSTEM VALUE
         VALUES (990301, 'Administradora Sintética S.A.', '9999999999001', 'Representante Sintético')$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO contratos_administracion (id_contrato_adm, numero, id_propiedad, id_admin_externo, fecha_inicio, fecha_fin, porcentaje_comision, ciudad_firma) OVERRIDING SYSTEM VALUE
         VALUES (990401, 'VV-AD-01', 990101, 990301, '2031-01-01', '2031-12-31', 30.00, 'Quito')$q$);
    r := r || jsonb_build_object('p','T00','req','Preparación','esp','5 inserciones OK','obt',s,'pat','^(OK filas=1 \| ){4}OK filas=1$','t','N');

    -- T01 RNF-02: columnas monetarias NUMERIC con 2 decimales
    v := pg_temp.vv($q$SELECT count(*) FILTER (WHERE data_type='numeric' AND numeric_scale=2) || ' de ' || count(*) || ' columnas monetarias NUMERIC(p,2); tipos: ' ||
         string_agg(DISTINCT data_type || '(' || numeric_precision || ',' || numeric_scale || ')', ', ')
         FROM information_schema.columns c JOIN information_schema.tables t USING (table_schema, table_name)
         WHERE table_schema='inmo' AND t.table_type='BASE TABLE' AND table_name <> 'parametros'
         AND column_name IN ('costo_adquisicion','monto','monto_generado','comision','valor','canon','garantia','valor_mensual','alicuota','monto_pago','avaluo_catastral')$q$);
    r := r || jsonb_build_object('p','T01','req','RNF-02','esp','Todas las columnas de dinero en NUMERIC(14,2)','obt',v,'pat','^(\d+) de \1 .*tipos: numeric\(14,2\)$','t','N');

    -- T02 RNF-02: suma exacta 0,10 + 0,20 = 0,30 (sin error de coma flotante)
    PERFORM pg_temp.vv($q$INSERT INTO movimientos (id_movimiento, id_propiedad, fecha, tipo, categoria, monto, registrado_por) OVERRIDING SYSTEM VALUE
         VALUES (990501, 990101, '2031-05-10', 'INGRESO', 'Prueba decimal', 0.10, 990001),
                (990502, 990101, '2031-05-11', 'INGRESO', 'Prueba decimal', 0.20, 990001)$q$);
    v := pg_temp.vv($q$SELECT sum(monto)::text FROM movimientos WHERE id_movimiento IN (990501, 990502)$q$);
    r := r || jsonb_build_object('p','T02','req','RNF-02','esp','0.30','obt',v,'pat','^0\.30$','t','N');

    -- T03 RF-20: 4 sillas × $25,00 = $100,00
    v := pg_temp.vv($q$SELECT sum(valor_total)::text FROM v_inventario_valorizado WHERE id_propiedad = 990101$q$);
    r := r || jsonb_build_object('p','T03','req','RF-20','esp','100.00','obt',v,'pat','^100\.00$','t','N');

    -- T04 RF-26: informe de $1 000,00 con contrato al 30 % → comisión $300,00
    v := pg_temp.vv($q$SELECT inmo.fn_registrar_informe(990101, 'AIRBNB', '2031-03-01', 5, 12, 1000.00, NULL)::text$q$, 990001);
    v := v || ' → comisión ' || pg_temp.vv($q$SELECT comision::text FROM informes_mensuales WHERE id_propiedad = 990101 AND periodo = '2031-03-01'$q$);
    r := r || jsonb_build_object('p','T04','req','RF-26','esp','Informe registrado; comisión 300.00','obt',v,'pat','comisión 300\.00$','t','N');

    -- T05 RF-26 / RF-23: la comisión se asienta como egreso de $300,00 en el mismo mes
    v := pg_temp.vv($q$SELECT string_agg(tipo || ' ' || monto || ' ' || categoria, ' ; ' ORDER BY tipo) FROM movimientos WHERE id_propiedad = 990101 AND periodo = '2031-03-01'$q$);
    r := r || jsonb_build_object('p','T05','req','RF-26','esp','INGRESO 1000.00 y EGRESO 300.00 (comisión)','obt',v,'pat','^INGRESO 1000\.00 .*; EGRESO 300\.00 ','t','N');

    -- T06 RF-28: egreso operativo $150,00 → utilidad neta 1 000 − 300 − 150 = 550
    PERFORM pg_temp.vv($q$INSERT INTO movimientos (id_movimiento, id_propiedad, fecha, tipo, categoria, monto, registrado_por) OVERRIDING SYSTEM VALUE
         VALUES (990503, 990101, '2031-03-15', 'EGRESO', 'Mantenimiento', 150.00, 990001)$q$);
    v := pg_temp.vv($q$SELECT utilidad_neta::text FROM v_finanzas_mensuales WHERE id_propiedad = 990101 AND periodo = '2031-03-01'$q$);
    r := r || jsonb_build_object('p','T06','req','RF-28','esp','550.00','obt',v,'pat','^550\.00$','t','N');

    -- T07 RF-28: la vista separa comisión (300) de egresos operativos (150)
    v := pg_temp.vv($q$SELECT 'ingresos=' || ingresos || ' comision=' || COALESCE(comision::text,'nulo') || ' egresos=' || COALESCE(egresos::text,'nulo') FROM v_finanzas_mensuales WHERE id_propiedad = 990101 AND periodo = '2031-03-01'$q$);
    r := r || jsonb_build_object('p','T07','req','RF-28','esp','ingresos=1000.00 comision=300.00 egresos=150.00','obt',v,'pat','^ingresos=1000\.00 comision=300\.00 egresos=150\.00$','t','N');

    -- T08 RNF-10: la categoría generada está en español y bien codificada
    v := pg_temp.vv($q$SELECT categoria || ' (bytes=' || octet_length(categoria) || ')' FROM movimientos WHERE id_propiedad = 990101 AND periodo = '2031-03-01' AND tipo = 'EGRESO' AND id_informe IS NOT NULL$q$);
    r := r || jsonb_build_object('p','T08','req','RNF-10','esp','Comisión administrador (bytes=23)','obt',v,'pat','^Comisión administrador \(bytes=23\)$','t','N');

    -- T09 RF-25: el informe guarda su origen
    v := pg_temp.vv($q$SELECT origen FROM informes_mensuales WHERE id_propiedad = 990101 AND periodo = '2031-03-01'$q$);
    r := r || jsonb_build_object('p','T09','req','RF-25','esp','ADMINISTRADOR_EXTERNO','obt',v,'pat','^ADMINISTRADOR_EXTERNO$','t','N');

    -- T10 RF-36 / RN-10: una adecuación no altera la utilidad neta del mes
    PERFORM pg_temp.vv($q$INSERT INTO adecuaciones (id_propiedad, descripcion, fecha, monto, registrado_por) VALUES (990101, 'Pintura interior', '2031-03-20', 500.00, 990001)$q$);
    v := pg_temp.vv($q$SELECT utilidad_neta::text FROM v_finanzas_mensuales WHERE id_propiedad = 990101 AND periodo = '2031-03-01'$q$);
    r := r || jsonb_build_object('p','T10','req','RF-36','esp','550.00 (la adecuación va aparte)','obt',v,'pat','^550\.00$','t','N');

    -- T11 RF-37 / RF-38: 80 000 + 5 000 + 3 000 = 88 000; 8 800 / 88 000 = 10,00 %
    PERFORM pg_temp.vv($q$INSERT INTO propiedades (id_propiedad, codigo, id_propietario, nombre, modalidad, ciudad, metros_cuadrados, amoblada, valor_mensual, registrado_por, costo_adquisicion) OVERRIDING SYSTEM VALUE
         VALUES (990102, 'VV-T02', 990001, 'Casa sintética rentabilidad', 'TRADICIONAL', 'Quito', 100, true, 700, 990001, 80000.00)$q$);
    PERFORM pg_temp.vv($q$INSERT INTO adecuaciones (id_propiedad, descripcion, fecha, monto, registrado_por) VALUES (990102, 'Remodelación de cocina', '2031-01-15', 5000.00, 990001)$q$);
    PERFORM pg_temp.vv($q$INSERT INTO inventario_bienes (id_propiedad, area, descripcion, categoria, cantidad, valor) VALUES (990102, 'SALA', 'Juego de muebles', 'Mobiliario', 1, 3000.00)$q$);
    PERFORM pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990102, '2031-06-30', 'INGRESO', 'Canon', 8800.00, 990001)$q$);
    v := pg_temp.vv($q$SELECT 'inversion=' || inversion_total || ' utilidad=' || utilidad_acumulada || ' rentabilidad=' || porcentaje_recuperacion FROM v_rentabilidad_porcentaje WHERE id_propiedad = 990102$q$);
    r := r || jsonb_build_object('p','T11','req','RF-38','esp','inversion=88000.00 utilidad=8800.00 rentabilidad=10.00','obt',v,'pat','^inversion=88000\.00 utilidad=8800\.00 rentabilidad=10\.00$','t','N');

    -- T12 RF-17: porcentaje propuesto 30 / 25 / 20 según número de propiedades
    PERFORM pg_temp.vv($q$INSERT INTO administradores_externos (id_admin_externo, razon_social, ruc, representante) OVERRIDING SYSTEM VALUE VALUES (990302, 'Gestora Sintética Dos S.A.', '9999999999002', 'Representante Dos')$q$);
    v := 'p1=' || pg_temp.vv($q$SELECT inmo.fn_porcentaje_propuesto(990302, 1)::text$q$) || ' p2=' || pg_temp.vv($q$SELECT inmo.fn_porcentaje_propuesto(990302, 2)::text$q$) || ' p3=' || pg_temp.vv($q$SELECT inmo.fn_porcentaje_propuesto(990302, 3)::text$q$);
    r := r || jsonb_build_object('p','T12','req','RF-17','esp','p1=30.00 p2=25.00 p3=20.00','obt',v,'pat','^p1=30\.00 p2=25\.00 p3=20\.00$','t','N');

    -- T13 RF-27: factura del administrador externo asociada a su contrato
    v := pg_temp.vv($q$INSERT INTO facturas_admin (id_contrato_adm, numero, fecha, periodo, monto, registrado_por) VALUES (990401, '001-001-000000123', '2031-04-05', '2031-03-01', 300.00, 990001)$q$);
    r := r || jsonb_build_object('p','T13','req','RF-27','esp','Factura registrada (OK filas=1)','obt',v,'pat','^OK filas=1$','t','N');

    -- T14 RNF-07: un PDF de 11 MB se rechaza; uno de 2 MB se registra con sus metadatos
    v := pg_temp.vv($q$INSERT INTO documentos (tipo_documento, id_propiedad, entidad, registro_id, nombre_archivo, ruta, tamano_bytes, hash_sha256, usuario_carga)
         VALUES ('FACTURA', 990101, 'facturas_admin', '1', 'factura.pdf', 'facturas/factura.pdf', 11534336, repeat('a', 64), 990001)$q$);
    v := v || ' | ' || pg_temp.vv($q$INSERT INTO documentos (tipo_documento, id_propiedad, entidad, registro_id, nombre_archivo, ruta, tamano_bytes, hash_sha256, usuario_carga)
         VALUES ('FACTURA', 990101, 'facturas_admin', '1', 'factura.pdf', 'facturas/factura.pdf', 2097152, repeat('a', 64), 990001)$q$);
    r := r || jsonb_build_object('p','T14','req','RNF-07','esp','11 MB rechazado | 2 MB aceptado','obt',v,'pat','^ERROR 23514.* \| OK filas=1$','t','N');

    -- T15 CR-03 / PD-01: la comisión se calcula sobre el neto (1 000 − 100 − 50) × 30 % = 255
    v := pg_temp.vv($q$SELECT inmo.fn_registrar_informe(990101, 'AIRBNB', '2031-04-01', 4, 10, 1000.00, NULL, 'PLATAFORMA', 100.00, 50.00)::text$q$, 990001);
    v := pg_temp.vv($q$SELECT 'base=' || base_comision || ' comision=' || comision FROM informes_mensuales WHERE id_propiedad = 990101 AND periodo = '2031-04-01'$q$)
      || ' utilidad=' || pg_temp.vv($q$SELECT utilidad_neta::text FROM v_finanzas_mensuales WHERE id_propiedad = 990101 AND periodo = '2031-04-01'$q$);
    r := r || jsonb_build_object('p','T15','req','RF-26','esp','base=850.00 comision=255.00 utilidad=595.00 (CR-03)','obt',v,'pat','^base=850\.00 comision=255\.00 utilidad=595\.00$','t','N');

    RAISE EXCEPTION 'fin' USING ERRCODE = 'VV999';   -- revierte todos los datos sintéticos
  EXCEPTION WHEN SQLSTATE 'VV999' THEN NULL;
  END;
  INSERT INTO resultado_cv (caso, prueba, requisito, esperado, obtenido, veredicto)
  SELECT 'CV-05', x->>'p', x->>'req', x->>'esp', x->>'obt',
         CASE WHEN x->>'t' = 'H' THEN 'HALLAZGO' WHEN (x->>'obt') ~ (x->>'pat') THEN 'CONFORME' ELSE 'NO CONFORME' END
  FROM jsonb_array_elements(r) x;
END $$;
SELECT caso, prueba, requisito, esperado, obtenido, veredicto, ejecutado FROM resultado_cv WHERE caso = 'CV-05' ORDER BY prueba;
-- =====================================================================
-- v4 (14/12/2026, tras las migraciones 02 a 05 · CR-03) · CV-06 · Cierre de mes (RF-34, RF-35, RN-11, RN-17, HU-15)
-- Requiere 00_preparar.sql en la misma sesión. Se ejecuta con el rol
-- app_inmobiliaria para que apliquen las políticas RLS. Todo se revierte.
-- =====================================================================
DELETE FROM resultado_cv WHERE caso = 'CV-06';
DO $$
DECLARE r jsonb := '[]'; v text; s text := '';
BEGIN
  BEGIN
    s := s || pg_temp.vv($q$INSERT INTO usuarios (id_usuario, usuario, clave_hash, rol, nombres, apellidos) OVERRIDING SYSTEM VALUE VALUES
         (990001, 'vv_prop_a', crypt('Prueba#2026', gen_salt('bf')), 'PROPIETARIO',   'Propietario',   'Sintético A'),
         (990002, 'vv_admin',  crypt('Prueba#2026', gen_salt('bf')), 'ADMINISTRADOR', 'Administrador', 'Sintético'),
         (990003, 'vv_prop_b', crypt('Prueba#2026', gen_salt('bf')), 'PROPIETARIO',   'Propietario',   'Sintético B')$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO propiedades (id_propiedad, codigo, id_propietario, nombre, modalidad, ciudad, metros_cuadrados, amoblada, valor_mensual, registrado_por) OVERRIDING SYSTEM VALUE VALUES
         (990101, 'VV-A1', 990001, 'Casa sintética A', 'TRADICIONAL', 'Quito', 100, false, 500, 990002),
         (990102, 'VV-B1', 990003, 'Casa sintética B', 'TRADICIONAL', 'Quito', 100, false, 500, 990002)$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO movimientos (id_movimiento, id_propiedad, fecha, tipo, categoria, monto, registrado_por) OVERRIDING SYSTEM VALUE VALUES
         (990501, 990101, '2031-03-10', 'INGRESO', 'Canon', 500.00, 990002)$q$);
    r := r || jsonb_build_object('p','T00','req','Preparación','esp','3 inserciones OK','obt',s,'pat','^OK filas=3 \| OK filas=2 \| OK filas=1$','t','N');

    v := pg_temp.vv($q$SELECT count(*)::text FROM pg_roles WHERE rolname = 'app_inmobiliaria'$q$);
    r := r || jsonb_build_object('p','T01','req','Precondición','esp','Existe el rol de aplicación app_inmobiliaria (1)','obt',v,'pat','^1$','t','N');

    -- T02 RF-34: el administrador del sistema cierra marzo de 2031
    v := pg_temp.vv($q$INSERT INTO cierres_mes (periodo, id_propietario, cerrado_por) VALUES ('2031-03-01', 990001, 990002)$q$, 990002, true);
    r := r || jsonb_build_object('p','T02','req','RF-34','esp','Cierre registrado (OK filas=1)','obt',v,'pat','^OK filas=1$','t','N');

    -- T03 RN-17 / HU-15 CA1: el cierre guarda usuario, fecha y hora
    v := pg_temp.vv($q$SELECT 'cerrado_por=' || cerrado_por || ' fecha_hora_registrada=' || (fecha_cierre IS NOT NULL) FROM cierres_mes WHERE periodo = '2031-03-01' AND id_propietario = 990001$q$);
    r := r || jsonb_build_object('p','T03','req','RN-17','esp','cerrado_por=990002 fecha_hora_registrada=true','obt',v,'pat','^cerrado_por=990002 fecha_hora_registrada=true$','t','N');

    -- T04 RF-35: crear un movimiento en el mes cerrado
    v := pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990101, '2031-03-20', 'EGRESO', 'Mantenimiento', 40.00, 990002)$q$, 990002, true);
    r := r || jsonb_build_object('p','T04','req','RF-35','esp','Rechazado: el mes está cerrado','obt',v,'pat','^ERROR .*cerrado','t','N');

    -- T05 RF-35: modificar un movimiento del mes cerrado
    v := pg_temp.vv($q$UPDATE movimientos SET monto = 600.00 WHERE id_movimiento = 990501$q$, 990002, true);
    r := r || jsonb_build_object('p','T05','req','RF-35','esp','Rechazado: el mes está cerrado','obt',v,'pat','^ERROR .*cerrado','t','N');

    -- T06 RF-35: eliminar un movimiento del mes cerrado
    v := pg_temp.vv($q$DELETE FROM movimientos WHERE id_movimiento = 990501$q$, 990002, true);
    r := r || jsonb_build_object('p','T06','req','RF-35','esp','Rechazado: el mes está cerrado','obt',v,'pat','^ERROR .*cerrado','t','N');

    -- T07 RF-35: mover la fecha del movimiento fuera del mes cerrado
    v := pg_temp.vv($q$UPDATE movimientos SET fecha = '2031-04-10' WHERE id_movimiento = 990501$q$, 990002, true);
    r := r || jsonb_build_object('p','T07','req','RF-35','esp','Rechazado: el mes 03/2031 está cerrado','obt',v,'pat','^ERROR .*03/2031 está cerrado','t','N');

    -- T08 Control: en un mes abierto el registro sí se acepta
    v := pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990101, '2031-04-05', 'INGRESO', 'Canon', 500.00, 990002)$q$, 990002, true);
    r := r || jsonb_build_object('p','T08','req','RF-22','esp','Aceptado en mes abierto (OK filas=1)','obt',v,'pat','^OK filas=1$','t','N');

    -- T09 RF-34 / HU-15 (v1.1): el propietario también puede cerrar su mes
    v := pg_temp.vv($q$INSERT INTO cierres_mes (periodo, id_propietario, cerrado_por) VALUES ('2031-04-01', 990001, 990001)$q$, 990001, true);
    r := r || jsonb_build_object('p','T09','req','RF-34','esp','Aceptado: HU-15 permite al propietario cerrar el mes','obt',v,'pat','^OK filas=1$','t','N');

    -- T10 §5.4.1: el periodo mensual es por mes y propietario
    v := pg_temp.vv($q$SELECT count(*)::text || ' columna(s) de propietario en cierres_mes' FROM information_schema.columns WHERE table_schema = 'inmo' AND table_name = 'cierres_mes' AND column_name LIKE '%propietario%'$q$);
    r := r || jsonb_build_object('p','T10','req','RF-34','esp','1 o más columnas que identifiquen al propietario','obt',v,'pat','^[1-9]','t','N');

    -- T11 §5.4.1: el cierre de marzo no debería bloquear al propietario B
    v := pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990102, '2031-03-20', 'INGRESO', 'Canon', 500.00, 990002)$q$, 990002, true);
    r := r || jsonb_build_object('p','T11','req','RF-35','esp','Aceptado: el cierre es por propietario y B no cerró marzo','obt',v,'pat','^OK filas=1$','t','N');

    -- T12 RNF-04 / RN-17: existe el historial de cierres y la bitácora
    v := pg_temp.vv($q$SELECT count(*)::text || ' de 2 tablas (bitacora_auditoria, historial_cierre_periodo)' FROM information_schema.tables WHERE table_schema = 'inmo' AND table_name IN ('bitacora_auditoria', 'historial_cierre_periodo')$q$);
    r := r || jsonb_build_object('p','T12','req','RNF-04','esp','2 de 2 tablas','obt',v,'pat','^2 de 2','t','N');

    -- T13 §5.4.3: el cierre queda en el historial con propietario y usuario
    v := pg_temp.vv($q$SELECT accion || ' propietario=' || propietario_id || ' usuario=' || usuario_id FROM historial_cierre_periodo WHERE periodo = '2031-03-01' AND propietario_id = 990001$q$);
    r := r || jsonb_build_object('p','T13','req','RN-17','esp','CIERRE propietario=990001 usuario=990002','obt',v,'pat','^CIERRE propietario=990001 usuario=990002$','t','N');

    -- T14 RNF-04: la bitácora registra el cierre y los movimientos con usuario y valores nuevos
    v := pg_temp.vv($q$SELECT string_agg(accion || ':' || entidad || ':' || usuario_id, ', ' ORDER BY accion, entidad) FROM (SELECT DISTINCT accion, entidad, usuario_id FROM bitacora_auditoria WHERE usuario_id IN (990001, 990002) AND valores_nuevos IS NOT NULL) x$q$);
    r := r || jsonb_build_object('p','T14','req','RNF-04','esp','CERRAR_MES y CREAR movimientos registrados','obt',v,'pat','CERRAR_MES:cierres_mes:990002.*CREAR:movimientos:990002','t','N');

    -- T15 RNF-04: la bitácora no se puede modificar ni eliminar
    v := pg_temp.vv($q$UPDATE bitacora_auditoria SET accion = 'ANULAR' WHERE usuario_id = 990002$q$) || ' | ' || pg_temp.vv($q$DELETE FROM historial_cierre_periodo WHERE propietario_id = 990001$q$);
    r := r || jsonb_build_object('p','T15','req','RNF-04','esp','Ambas operaciones rechazadas','obt',v,'pat','^ERROR .*solo inserción.* \| ERROR .*solo inserción','t','N');

    -- T16 RF-39: el administrador consulta la bitácora filtrando por usuario y entidad; el propietario no puede
    v := 'admin=' || pg_temp.vv($q$SELECT (count(*) > 0)::text FROM bitacora_auditoria WHERE usuario_id = 990002 AND entidad = 'movimientos' AND fecha_hora >= now() - interval '1 day'$q$, 990002, true)
      || ' propietario=' || pg_temp.vv($q$SELECT count(*)::text FROM bitacora_auditoria$q$, 990001, true);
    r := r || jsonb_build_object('p','T16','req','RF-39','esp','admin=true propietario=0','obt',v,'pat','^admin=true propietario=0$','t','N');

    -- T17 CR-03 / PD-05: el administrador reabre el mes con motivo y luego se puede corregir
    v := pg_temp.vv($q$SELECT inmo.fn_reabrir_mes('2031-03-01', 990001, 'Corrección de un egreso mal registrado')::text$q$, 990002, true)
      || ' | ' || pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990101, '2031-03-25', 'EGRESO', 'Mantenimiento', 40.00, 990002)$q$, 990002, true)
      || ' | ' || pg_temp.vv($q$SELECT accion || ': ' || motivo FROM historial_cierre_periodo WHERE periodo = '2031-03-01' AND propietario_id = 990001 AND accion = 'REAPERTURA'$q$);
    r := r || jsonb_build_object('p','T17','req','RN-11','esp','Reabierto | OK filas=1 | REAPERTURA con motivo','obt',v,'pat','^(?!ERROR).*\| OK filas=1 \| REAPERTURA: Corrección','t','N');

    -- T18 CR-03 / PD-05: el propietario no puede reabrir
    v := pg_temp.vv($q$SELECT inmo.fn_reabrir_mes('2031-04-01', 990001, 'Intento del propietario')::text$q$, 990001, true);
    r := r || jsonb_build_object('p','T18','req','RN-11','esp','Rechazado (solo el administrador del sistema)','obt',v,'pat','^ERROR .*administrador del sistema','t','N');

    RAISE EXCEPTION 'fin' USING ERRCODE = 'VV999';
  EXCEPTION WHEN SQLSTATE 'VV999' THEN NULL;
  END;
  INSERT INTO resultado_cv (caso, prueba, requisito, esperado, obtenido, veredicto)
  SELECT 'CV-06', x->>'p', x->>'req', x->>'esp', x->>'obt',
         CASE WHEN x->>'t' = 'H' THEN 'HALLAZGO' WHEN (x->>'obt') ~ (x->>'pat') THEN 'CONFORME' ELSE 'NO CONFORME' END
  FROM jsonb_array_elements(r) x;
END $$;
SELECT caso, prueba, requisito, esperado, obtenido, veredicto, ejecutado FROM resultado_cv WHERE caso = 'CV-06' ORDER BY prueba;
-- =====================================================================
-- v4 (14/12/2026, tras las migraciones 02 a 05 · CR-03) · CV-07 · Modalidad, contratos e informes (RF-02, RF-03, RF-10, RF-12,
-- RF-13, RF-14, RF-24, RF-26, RN-02, RN-04, RN-07, RN-14) y reglas de
-- la base que no están en el SRS. Requiere 00_preparar.sql. Se revierte.
-- =====================================================================
DELETE FROM resultado_cv WHERE caso = 'CV-07';
DO $$
DECLARE r jsonb := '[]'; v text; s text := '';
BEGIN
  BEGIN
    s := s || pg_temp.vv($q$INSERT INTO usuarios (id_usuario, usuario, clave_hash, rol, nombres, apellidos) OVERRIDING SYSTEM VALUE VALUES
         (990001, 'vv_prop_a', crypt('Prueba#2026', gen_salt('bf')), 'PROPIETARIO',   'Propietario',   'Sintético A'),
         (990002, 'vv_admin',  crypt('Prueba#2026', gen_salt('bf')), 'ADMINISTRADOR', 'Administrador', 'Sintético')$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO propiedades (id_propiedad, codigo, id_propietario, nombre, modalidad, ciudad, metros_cuadrados, amoblada, valor_mensual, registrado_por) OVERRIDING SYSTEM VALUE VALUES
         (990101, 'VV-T01', 990001, 'Temporal sin contrato adm.', 'TEMPORAL',    'Quito', 90, true,  700, 990002),
         (990102, 'VV-R01', 990001, 'Tradicional sintética',      'TRADICIONAL', 'Quito', 90, false, 500, 990002),
         (990103, 'VV-T02', 990001, 'Temporal con contrato adm.', 'TEMPORAL',    'Quito', 90, true,  700, 990002),
         (990104, 'VV-R02', 990001, 'Tradicional para edición',   'TRADICIONAL', 'Quito', 90, false, 500, 990002),
         (990105, 'VV-R03', 990001, 'Tradicional contrato 2020',  'TRADICIONAL', 'Quito', 90, false, 500, 990002),
         (990106, 'VV-R04', 990001, 'Tradicional plazo 12 meses', 'TRADICIONAL', 'Quito', 90, false, 500, 990002),
         (990107, 'VV-R05', 990001, 'Tradicional garantía alta',  'TRADICIONAL', 'Quito', 90, false, 500, 990002)$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO administradores_externos (id_admin_externo, razon_social, ruc, representante) OVERRIDING SYSTEM VALUE
         VALUES (990301, 'Administradora Sintética S.A.', '9999999999001', 'Representante Sintético')$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO contratos_administracion (id_contrato_adm, numero, id_propiedad, id_admin_externo, fecha_inicio, fecha_fin, porcentaje_comision, ciudad_firma) OVERRIDING SYSTEM VALUE
         VALUES (990401, 'VV-AD-01', 990103, 990301, '2031-01-01', '2031-12-31', 25.00, 'Quito')$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO arrendatarios (id_arrendatario, nombres_completos, identificacion, registrado_por) OVERRIDING SYSTEM VALUE
         VALUES (990601, 'Arrendatario Sintético', '9999999901', 990002)$q$);
    r := r || jsonb_build_object('p','T00','req','Preparación','esp','5 inserciones OK','obt',s,'pat','^OK filas=2 \| OK filas=7 \| OK filas=1 \| OK filas=1 \| OK filas=1$','t','N');

    -- T01 RF-02: guardar una propiedad sin modalidad
    v := pg_temp.vv($q$INSERT INTO propiedades (codigo, id_propietario, nombre, ciudad, metros_cuadrados, amoblada, valor_mensual, registrado_por)
         VALUES ('VV-X01', 990001, 'Sin modalidad', 'Quito', 80, false, 400, 990002)$q$);
    r := r || jsonb_build_object('p','T01','req','RF-02','esp','Rechazado (modalidad obligatoria)','obt',v,'pat','^ERROR 23502','t','N');

    -- T02 RF-03: cambiar la modalidad de una propiedad ya registrada (propietario, con RLS)
    v := pg_temp.vv($q$UPDATE propiedades SET modalidad = 'TEMPORAL' WHERE id_propiedad = 990104$q$, 990001, true);
    r := r || jsonb_build_object('p','T02','req','RF-03','esp','Rechazado (la modalidad no se puede modificar)','obt',v,'pat','^ERROR .*RF-03','t','N');

    -- T03 RF-12 / RN-14: catálogo de estados de contrato
    v := pg_temp.vv($q$SELECT string_agg(enumlabel, ',' ORDER BY enumsortorder) FROM pg_enum WHERE enumtypid = 'inmo.estado_contrato'::regtype$q$);
    r := r || jsonb_build_object('p','T03','req','RF-12','esp','VIGENTE,VENCIDO,TERMINADO','obt',v,'pat','^VIGENTE,VENCIDO,TERMINADO$','t','N');

    -- T04 RF-12: estado fuera del catálogo
    v := pg_temp.vv($q$INSERT INTO contratos_arriendo (numero, id_propiedad, id_arrendatario, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma, estado)
         VALUES ('VV-CA-X', 990102, 990601, '2031-01-01', 24, 500, 500, 'Quito', 'ANULADO')$q$);
    r := r || jsonb_build_object('p','T04','req','RF-12','esp','Rechazado (estado inválido)','obt',v,'pat','^ERROR 22P02','t','N');

    -- T05 RF-10: contrato de arrendamiento válido (24 meses, garantía = 1 canon)
    v := pg_temp.vv($q$INSERT INTO contratos_arriendo (id_contrato, numero, id_propiedad, id_arrendatario, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma) OVERRIDING SYSTEM VALUE
         VALUES (990701, 'VV-CA-01', 990102, 990601, '2031-01-01', 24, 500.00, 500.00, 'Quito')$q$);
    v := v || ' ; fecha_fin=' || pg_temp.vv($q$SELECT fecha_fin::text FROM contratos_arriendo WHERE id_contrato = 990701$q$);
    r := r || jsonb_build_object('p','T05','req','RF-10','esp','Registrado; fecha_fin=2032-12-31','obt',v,'pat','^OK filas=1 ; fecha_fin=2032-12-31$','t','N');

    -- T06 RF-13 / RN-14: contrato vigente con fecha de fin ya pasada
    PERFORM pg_temp.vv($q$INSERT INTO contratos_arriendo (id_contrato, numero, id_propiedad, id_arrendatario, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma, fecha_firma) OVERRIDING SYSTEM VALUE
         VALUES (990702, 'VV-CA-02', 990105, 990601, '2020-01-01', 24, 500.00, 500.00, 'Quito', '2019-12-20')$q$);
    v := pg_temp.vv($q$SELECT 'fecha_fin=' || fecha_fin || ' estado=' || estado FROM contratos_arriendo WHERE id_contrato = 990702$q$);
    r := r || jsonb_build_object('p','T06','req','RF-13','esp','estado=VENCIDO (cambio automático)','obt',v,'pat','estado=VENCIDO$','t','N');

    -- T07 RF-14 / RN-14: columnas para fecha y motivo de terminación
    v := pg_temp.vv($q$SELECT count(*)::text || ' columna(s): ' || COALESCE(string_agg(column_name, ','), 'ninguna') FROM information_schema.columns
         WHERE table_schema = 'inmo' AND table_name = 'contratos_arriendo' AND (column_name LIKE '%terminacion%' OR column_name LIKE '%motivo%')$q$);
    r := r || jsonb_build_object('p','T07','req','RF-14','esp','2 columnas (fecha y motivo de terminación)','obt',v,'pat','^2 ','t','N');

    -- T08 RF-10 / RN-03: contrato de arrendamiento sobre una propiedad temporal
    v := pg_temp.vv($q$INSERT INTO contratos_arriendo (numero, id_propiedad, id_arrendatario, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma)
         VALUES ('VV-CA-03', 990101, 990601, '2031-01-01', 24, 500, 500, 'Quito')$q$);
    r := r || jsonb_build_object('p','T08','req','RF-10','esp','Rechazado (solo renta tradicional)','obt',v,'pat','^ERROR .*TRADICIONAL','t','N');

    -- T09 RF-24: informe mensual sobre una propiedad tradicional (propietario)
    v := pg_temp.vv($q$SELECT inmo.fn_registrar_informe(990102, 'AIRBNB', '2031-03-01', 3, 9, 600.00, NULL)::text$q$, 990001);
    r := r || jsonb_build_object('p','T09','req','RF-24','esp','Rechazado (solo propiedades en renta temporal)','obt',v,'pat','^ERROR .*renta temporal','t','N');

    -- T10 RF-24 / RN-07 (v1.1): el administrador del sistema registra el informe
    v := pg_temp.vv($q$SELECT inmo.fn_registrar_informe(990103, 'BOOKING', '2031-03-01', 4, 10, 800.00, NULL)::text$q$, 990002);
    r := r || jsonb_build_object('p','T10','req','RN-07','esp','Aceptado (propietario o administrador del sistema)','obt',v,'pat','^[0-9]+$','t','N');

    -- T11 RF-26 / RN-04 / PD-13: propiedad temporal sin contrato de administración
    v := pg_temp.vv($q$SELECT inmo.fn_registrar_informe(990101, 'AIRBNB', '2031-03-01', 5, 12, 1000.00, NULL)::text$q$, 990001);
    r := r || jsonb_build_object('p','T11','req','RN-04','esp','Informe registrado sin comisión','obt',v,'pat','^[0-9]+$','t','N');

    -- T12 RN-02 / P-09: contrato de vivienda a 12 meses (la cliente citó «uno o dos años»)
    v := pg_temp.vv($q$INSERT INTO contratos_arriendo (numero, id_propiedad, id_arrendatario, destino, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma)
         VALUES ('VV-CA-04', 990106, 990601, 'VIVIENDA', '2031-01-01', 12, 500, 500, 'Quito')$q$);
    v := v || ' ; aviso=' || pg_temp.vv($q$SELECT plazo_menor_24_meses::text FROM contratos_arriendo WHERE numero = 'VV-CA-04'$q$);
    r := r || jsonb_build_object('p','T12','req','RN-02','esp','Aceptado sin penalización, marcado como plazo menor a 24 meses (CR-03 ajustado)','obt',v,'pat','^OK filas=1 ; aviso=true$','t','N');

    -- T13 Regla de la base no especificada en el SRS: garantía de 3 cánones
    v := pg_temp.vv($q$INSERT INTO contratos_arriendo (numero, id_propiedad, id_arrendatario, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma)
         VALUES ('VV-CA-05', 990107, 990601, '2031-01-01', 24, 500, 1500, 'Quito')$q$);
    r := r || jsonb_build_object('p','T13','req','RN-02','esp','Rechazado: garantía mayor a dos cánones (CR-03)','obt',v,'pat','^ERROR 23514.*ck_garantia_max','t','N');

    -- T14 Regla de la base no especificada en el SRS: cédula con formato inválido
    v := pg_temp.vv($q$INSERT INTO arrendatarios (nombres_completos, identificacion, registrado_por) VALUES ('Cédula inválida', '12345', 990002)$q$);
    r := r || jsonb_build_object('p','T14','req','RF-10','esp','Rechazado: cédula de 5 dígitos (CR-03)','obt',v,'pat','^ERROR 23514.*ck_identificacion','t','N');

    -- T15 Integridad referencial (MER-01): movimiento de una propiedad inexistente
    v := pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (999999999, '2031-03-05', 'INGRESO', 'Canon', 100, 990002)$q$);
    r := r || jsonb_build_object('p','T15','req','RF-22','esp','Rechazado (clave foránea)','obt',v,'pat','^ERROR 23503','t','N');

    -- T16 RF-23 / RNF-02: egreso con monto negativo
    v := pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990102, '2031-03-05', 'EGRESO', 'Mantenimiento', -50, 990002)$q$);
    r := r || jsonb_build_object('p','T16','req','RF-23','esp','Rechazado (monto debe ser positivo)','obt',v,'pat','^ERROR 23514','t','N');

    -- T17 RF-26 / RN-04: informe de un periodo fuera de la vigencia del contrato (2031)
    v := pg_temp.vv($q$SELECT inmo.fn_registrar_informe(990103, 'AIRBNB', '2033-03-01', 2, 5, 400.00, NULL)::text$q$, 990001);
    v := v || ' → comisión ' || pg_temp.vv($q$SELECT COALESCE(comision::text, 'sin comisión') FROM informes_mensuales WHERE id_propiedad = 990103 AND periodo = '2033-03-01'$q$);
    r := r || jsonb_build_object('p','T17','req','RF-26','esp','Sin comisión (contrato no vigente en el periodo)','obt',v,'pat','(sin comisión|comisión 0\.00)$','t','N');

    -- T18 RN-04 / PD-13: el informe sin contrato no genera comisión ni egreso
    v := pg_temp.vv($q$SELECT 'comision=' || i.comision || ' egresos=' || (SELECT count(*) FROM movimientos m WHERE m.id_informe = i.id_informe AND m.tipo = 'EGRESO') FROM informes_mensuales i WHERE id_propiedad = 990101 AND periodo = '2031-03-01'$q$);
    r := r || jsonb_build_object('p','T18','req','RF-26','esp','comision=0.00 egresos=0','obt',v,'pat','^comision=0\.00 egresos=0$','t','N');

    -- T19 RF-14: terminar un contrato exige fecha y motivo
    v := pg_temp.vv($q$UPDATE contratos_arriendo SET estado = 'TERMINADO' WHERE id_contrato = 990701$q$)
      || ' | ' || pg_temp.vv($q$UPDATE contratos_arriendo SET estado = 'TERMINADO', fecha_terminacion = '2031-06-30', motivo_terminacion = 'Mutuo acuerdo' WHERE id_contrato = 990701$q$);
    r := r || jsonb_build_object('p','T19','req','RF-14','esp','Sin motivo: rechazado | con fecha y motivo: aceptado','obt',v,'pat','^ERROR 23514.* \| OK filas=1$','t','N');

    -- T20 RF-15 / CR-03 PD-02: avisos a 60, 30 y 15 días; a 15 días también al inquilino
    PERFORM pg_temp.vv($q$INSERT INTO contratos_arriendo (numero, id_propiedad, id_arrendatario, destino, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma)
         VALUES ('VV-CA-06', 990104, 990601, 'COMERCIAL', ((current_date + 21) - interval '12 months')::date, 12, 500, 500, 'Quito')$q$);
    PERFORM pg_temp.vv($q$INSERT INTO arrendatarios (id_arrendatario, nombres_completos, identificacion, registrado_por) OVERRIDING SYSTEM VALUE VALUES (990602, 'Arrendataria Sintética', '9999999902', 990002)$q$);
    PERFORM pg_temp.vv($q$INSERT INTO contratos_arriendo (numero, id_propiedad, id_arrendatario, destino, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma)
         VALUES ('VV-CA-07', 990107, 990602, 'COMERCIAL', ((current_date + 11) - interval '12 months')::date, 12, 500, 500, 'Quito')$q$);
    v := pg_temp.vv($q$SELECT string_agg(numero || ':' || nivel_aviso || ':' || destinatarios, ' ; ' ORDER BY numero) FROM v_contratos_por_vencer WHERE numero IN ('VV-CA-06', 'VV-CA-07')$q$);
    PERFORM pg_temp.vv($q$SELECT inmo.fn_generar_avisos()::text$q$);
    v := v || ' | avisos VV-CA-07: ' || pg_temp.vv($q$SELECT string_agg(destinatario, ',' ORDER BY destinatario) FROM avisos_vencimiento a JOIN contratos_arriendo c ON c.id_contrato = a.id_contrato AND a.tipo_contrato = 'ARRENDAMIENTO' WHERE c.numero = 'VV-CA-07'$q$);
    r := r || jsonb_build_object('p','T20','req','RF-15','esp','VV-CA-06 a 30 días: propietario; VV-CA-07 a 15 días: inquilino y propietario','obt',v,'pat','^VV-CA-06:30:PROPIETARIO ; VV-CA-07:15:INQUILINO, PROPIETARIO \| avisos VV-CA-07: INQUILINO,PROPIETARIO$','t','N');

    -- T21 CR-03: vivienda de 12 meses con penalización pactada (opcional) se acepta y la guarda
    v := pg_temp.vv($q$INSERT INTO contratos_arriendo (numero, id_propiedad, id_arrendatario, destino, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma, penalizacion)
         VALUES ('VV-CA-08', 990105, 990601, 'VIVIENDA', '2031-01-01', 12, 500, 500, 'Quito', 500.00)$q$);
    r := r || jsonb_build_object('p','T21','req','RN-02','esp','Aceptado con penalización pactada (CR-03)','obt',v,'pat','^OK filas=1$','t','N');

    -- T22 CR-03: arrendatario extranjero con pasaporte y con RUC
    v := pg_temp.vv($q$INSERT INTO arrendatarios (nombres_completos, identificacion, tipo_identificacion, registrado_por) VALUES ('Extranjero Sintético', 'XK1234567', 'PASAPORTE', 990002)$q$)
      || ' | ' || pg_temp.vv($q$INSERT INTO arrendatarios (nombres_completos, identificacion, tipo_identificacion, registrado_por) VALUES ('Empresa Sintética', '9999999999001', 'RUC', 990002)$q$)
      || ' | ' || pg_temp.vv($q$INSERT INTO arrendatarios (nombres_completos, identificacion, tipo_identificacion, registrado_por) VALUES ('RUC inválido', '12345', 'RUC', 990002)$q$);
    r := r || jsonb_build_object('p','T22','req','RF-10','esp','Pasaporte OK | RUC OK | RUC inválido rechazado','obt',v,'pat','^OK filas=1 \| OK filas=1 \| ERROR 23514','t','N');

    RAISE EXCEPTION 'fin' USING ERRCODE = 'VV999';
  EXCEPTION WHEN SQLSTATE 'VV999' THEN NULL;
  END;
  INSERT INTO resultado_cv (caso, prueba, requisito, esperado, obtenido, veredicto)
  SELECT 'CV-07', x->>'p', x->>'req', x->>'esp', x->>'obt',
         CASE WHEN x->>'t' = 'H' THEN 'HALLAZGO' WHEN (x->>'obt') ~ (x->>'pat') THEN 'CONFORME' ELSE 'NO CONFORME' END
  FROM jsonb_array_elements(r) x;
END $$;
SELECT caso, prueba, requisito, esperado, obtenido, veredicto, ejecutado FROM resultado_cv WHERE caso = 'CV-07' ORDER BY prueba;
-- =====================================================================
-- v4 (14/12/2026, tras las migraciones 02 a 05 · CR-03) · CV-08 · Roles, aislamiento y contraseñas (RF-05, RF-06, RF-07, RF-08,
-- RNF-03, RN-15). Se ejecuta como app_inmobiliaria para aplicar RLS.
-- Requiere 00_preparar.sql en la misma sesión. Todo se revierte.
-- =====================================================================
DELETE FROM resultado_cv WHERE caso = 'CV-08';
DO $$
DECLARE r jsonb := '[]'; v text; s text := '';
BEGIN
  BEGIN
    s := s || pg_temp.vv($q$INSERT INTO usuarios (id_usuario, usuario, clave_hash, rol, nombres, apellidos) OVERRIDING SYSTEM VALUE VALUES
         (990001, 'vv_prop_a', crypt('Prueba#2026', gen_salt('bf')), 'PROPIETARIO',   'Propietario',   'Sintético A'),
         (990002, 'vv_admin',  crypt('Prueba#2026', gen_salt('bf')), 'ADMINISTRADOR', 'Administrador', 'Sintético'),
         (990003, 'vv_prop_b', crypt('Prueba#2026', gen_salt('bf')), 'PROPIETARIO',   'Propietario',   'Sintético B')$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO propiedades (id_propiedad, codigo, id_propietario, nombre, modalidad, ciudad, metros_cuadrados, amoblada, valor_mensual, registrado_por) OVERRIDING SYSTEM VALUE VALUES
         (990101, 'VV-A1', 990001, 'Casa sintética A', 'TRADICIONAL', 'Quito', 100, false, 500, 990002),
         (990102, 'VV-B1', 990003, 'Casa sintética B', 'TRADICIONAL', 'Quito', 100, false, 500, 990002)$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO movimientos (id_movimiento, id_propiedad, fecha, tipo, categoria, monto, registrado_por) OVERRIDING SYSTEM VALUE VALUES
         (990501, 990102, '2031-03-10', 'INGRESO', 'Canon', 500.00, 990002)$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO arrendatarios (id_arrendatario, nombres_completos, identificacion, registrado_por) OVERRIDING SYSTEM VALUE
         VALUES (990601, 'Arrendatario Sintético', '9999999901', 990002)$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO contratos_arriendo (id_contrato, numero, id_propiedad, id_arrendatario, fecha_inicio, plazo_meses, canon, garantia, ciudad_firma) OVERRIDING SYSTEM VALUE
         VALUES (990701, 'VV-CA-01', 990102, 990601, '2031-01-01', 24, 500.00, 500.00, 'Quito')$q$) || ' | ';
    s := s || pg_temp.vv($q$INSERT INTO recibos (id_recibo, numero_recibo, id_contrato, id_arrendatario, id_propiedad, monto_pago, emitido_por) OVERRIDING SYSTEM VALUE
         VALUES (990801, 'VV-R-0001', 990701, 990601, 990102, 500.00, 990002)$q$);
    r := r || jsonb_build_object('p','T00','req','Preparación','esp','6 inserciones OK','obt',s,'pat','^OK filas=3 \| OK filas=2 \| (OK filas=1 \| ){3}OK filas=1$','t','N');

    -- T01 RF-05: el propietario A solo ve sus propiedades
    v := pg_temp.vv($q$SELECT COALESCE(string_agg(codigo, ',' ORDER BY codigo), 'ninguna') FROM propiedades WHERE codigo LIKE 'VV-%'$q$, 990001, true);
    r := r || jsonb_build_object('p','T01','req','RF-05','esp','VV-A1','obt',v,'pat','^VV-A1$','t','N');

    -- T02 RF-05: el propietario B solo ve sus propiedades
    v := pg_temp.vv($q$SELECT COALESCE(string_agg(codigo, ',' ORDER BY codigo), 'ninguna') FROM propiedades WHERE codigo LIKE 'VV-%'$q$, 990003, true);
    r := r || jsonb_build_object('p','T02','req','RF-05','esp','VV-B1','obt',v,'pat','^VV-B1$','t','N');

    -- T03 RF-05 / RF-08: el administrador del sistema ve todas
    v := pg_temp.vv($q$SELECT COALESCE(string_agg(codigo, ',' ORDER BY codigo), 'ninguna') FROM propiedades WHERE codigo LIKE 'VV-%'$q$, 990002, true);
    r := r || jsonb_build_object('p','T03','req','RF-08','esp','VV-A1,VV-B1','obt',v,'pat','^VV-A1,VV-B1$','t','N');

    -- T04 RF-05: A no ve los movimientos de la propiedad de B
    v := pg_temp.vv($q$SELECT count(*)::text FROM movimientos WHERE id_propiedad = 990102$q$, 990001, true);
    r := r || jsonb_build_object('p','T04','req','RF-05','esp','0','obt',v,'pat','^0$','t','N');

    -- T05 RF-05: A no puede modificar la propiedad de B
    v := pg_temp.vv($q$UPDATE propiedades SET nombre = 'Intento de A' WHERE id_propiedad = 990102$q$, 990001, true);
    r := r || jsonb_build_object('p','T05','req','RF-05','esp','OK filas=0 (sin efecto)','obt',v,'pat','^OK filas=0$','t','N');

    -- T06 RF-05: A no puede registrar una propiedad a nombre de B
    v := pg_temp.vv($q$INSERT INTO propiedades (codigo, id_propietario, nombre, modalidad, ciudad, metros_cuadrados, amoblada, valor_mensual, registrado_por)
         VALUES ('VV-X1', 990003, 'Ajena', 'TRADICIONAL', 'Quito', 50, false, 300, 990001)$q$, 990001, true);
    r := r || jsonb_build_object('p','T06','req','RF-05','esp','Rechazado por política RLS','obt',v,'pat','^ERROR 42501','t','N');

    -- T07 RF-05: A no ve los contratos de arrendamiento de B
    v := pg_temp.vv($q$SELECT count(*)::text FROM contratos_arriendo WHERE id_propiedad = 990102$q$, 990001, true);
    r := r || jsonb_build_object('p','T07','req','RF-05','esp','0','obt',v,'pat','^0$','t','N');

    -- T08 RF-05: A no ve los recibos de la propiedad de B (tabla recibos)
    v := pg_temp.vv($q$SELECT count(*)::text FROM recibos WHERE id_propiedad = 990102$q$, 990001, true);
    r := r || jsonb_build_object('p','T08','req','RF-05','esp','0 (RLS de recibos)','obt',v,'pat','^0$','t','N');

    -- T09 RF-06: sin sesión (app.id_usuario vacío) no se ve ninguna propiedad
    v := pg_temp.vv($q$SELECT count(*)::text FROM propiedades$q$, NULL, true);
    r := r || jsonb_build_object('p','T09','req','RF-06','esp','0','obt',v,'pat','^0$','t','N');

    -- T10 RNF-03: todas las contraseñas guardadas como hash bcrypt
    v := pg_temp.vv($q$SELECT count(*) FILTER (WHERE clave_hash !~ '^\$2[aby]\$') || ' sin bcrypt de ' || count(*) || ' usuarios' FROM usuarios$q$);
    r := r || jsonb_build_object('p','T10','req','RNF-03','esp','0 sin bcrypt','obt',v,'pat','^0 sin bcrypt','t','N');

    -- T11 RNF-03: misma contraseña, distinto hash (sal)
    v := pg_temp.vv($q$SELECT ((SELECT clave_hash FROM usuarios WHERE id_usuario = 990001) <> (SELECT clave_hash FROM usuarios WHERE id_usuario = 990003))::text$q$);
    r := r || jsonb_build_object('p','T11','req','RNF-03','esp','true','obt',v,'pat','^true$','t','N');

    -- T12 RF-06: inicio de sesión con clave correcta e incorrecta
    v := 'correcta=' || pg_temp.vv($q$SELECT count(*)::text FROM inmo.fn_login('vv_prop_a', 'Prueba#2026')$q$, NULL, true)
      || ' incorrecta=' || pg_temp.vv($q$SELECT count(*)::text FROM inmo.fn_login('vv_prop_a', 'otra-clave')$q$, NULL, true);
    r := r || jsonb_build_object('p','T12','req','RF-06','esp','correcta=1 incorrecta=0','obt',v,'pat','^correcta=1 incorrecta=0$','t','N');

    -- T13 RF-07 / RN-15: roles disponibles
    v := pg_temp.vv($q$SELECT string_agg(enumlabel, ',' ORDER BY enumsortorder) FROM pg_enum WHERE enumtypid = 'inmo.rol_usuario'::regtype$q$);
    r := r || jsonb_build_object('p','T13','req','RN-15','esp','ADMINISTRADOR,PROPIETARIO,CONTADOR (CR-03)','obt',v,'pat','^ADMINISTRADOR,PROPIETARIO,CONTADOR$','t','N');

    -- T14 RLS habilitada en todas las tablas
    v := pg_temp.vv($q$SELECT COALESCE(string_agg(relname, ','), 'ninguna') FROM pg_class WHERE relnamespace = 'inmo'::regnamespace AND relkind = 'r' AND NOT relrowsecurity$q$);
    r := r || jsonb_build_object('p','T14','req','RF-05','esp','Tablas sin RLS: ninguna','obt',v,'pat','^ninguna$','t','N');

    -- T15 RF-05: las vistas respetan el aislamiento (security_invoker)
    PERFORM pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990101, '2031-03-11', 'INGRESO', 'Canon', 500.00, 990002)$q$);
    v := pg_temp.vv($q$SELECT COALESCE(string_agg(DISTINCT codigo, ','), 'ninguna') FROM v_finanzas_mensuales WHERE codigo LIKE 'VV-%'$q$, 990001, true);
    r := r || jsonb_build_object('p','T15','req','RF-05','esp','VV-A1','obt',v,'pat','^VV-A1$','t','N');

    -- T16 CR-03: el propietario asigna un contador a su propiedad
    PERFORM pg_temp.vv($q$INSERT INTO usuarios (id_usuario, usuario, clave_hash, rol, nombres, apellidos) OVERRIDING SYSTEM VALUE VALUES (990004, 'vv_contador', crypt('Prueba#2026', gen_salt('bf')), 'CONTADOR', 'Contador', 'Sintético')$q$);
    v := pg_temp.vv($q$UPDATE propiedades SET id_contador = 990004 WHERE id_propiedad = 990101$q$, 990001, true)
      || ' | ' || pg_temp.vv($q$UPDATE propiedades SET id_contador = 990004 WHERE id_propiedad = 990102$q$, 990001, true);
    r := r || jsonb_build_object('p','T16','req','RF-09','esp','Asigna en su propiedad (1 fila); en la ajena no (0 filas)','obt',v,'pat','^OK filas=1 \| OK filas=0$','t','N');

    -- T17 CR-03: el contador registra en la propiedad asignada y no en otra
    v := pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990101, '2031-05-05', 'EGRESO', 'Mantenimiento', 20.00, 990004)$q$, 990004, true)
      || ' | ' || pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990102, '2031-05-06', 'EGRESO', 'Mantenimiento', 20.00, 990004)$q$, 990004, true);
    r := r || jsonb_build_object('p','T17','req','RF-09','esp','Asignada OK | ajena rechazada','obt',v,'pat','^OK filas=1 \| ERROR 42501','t','N');

    -- T18 RN-07 / RF-24: el contador no puede registrar el informe mensual
    v := pg_temp.vv($q$SELECT inmo.fn_registrar_informe(990101, 'AIRBNB', '2031-03-01', 1, 2, 100.00, NULL)::text$q$, 990004, true);
    r := r || jsonb_build_object('p','T18','req','RN-07','esp','Rechazado','obt',v,'pat','^ERROR .*RN-07','t','N');

    -- T19 CR-03: el contador ve los recibos de su propiedad asignada y no los de otra
    v := pg_temp.vv($q$SELECT count(*)::text FROM recibos WHERE id_propiedad = 990102$q$, 990004, true);
    r := r || jsonb_build_object('p','T19','req','RF-05','esp','0 (recibo de una propiedad no asignada)','obt',v,'pat','^0$','t','N');

    RAISE EXCEPTION 'fin' USING ERRCODE = 'VV999';
  EXCEPTION WHEN SQLSTATE 'VV999' THEN NULL;
  END;
  INSERT INTO resultado_cv (caso, prueba, requisito, esperado, obtenido, veredicto)
  SELECT 'CV-08', x->>'p', x->>'req', x->>'esp', x->>'obt',
         CASE WHEN x->>'t' = 'H' THEN 'HALLAZGO' WHEN (x->>'obt') ~ (x->>'pat') THEN 'CONFORME' ELSE 'NO CONFORME' END
  FROM jsonb_array_elements(r) x;
END $$;
SELECT caso, prueba, requisito, esperado, obtenido, veredicto, ejecutado FROM resultado_cv WHERE caso = 'CV-08' ORDER BY prueba;

SELECT caso, prueba, requisito, esperado, obtenido, veredicto, ejecutado FROM resultado_cv ORDER BY caso, prueba;
