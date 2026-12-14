-- =====================================================================
-- v3 (14/12/2026, tras las migraciones 02 a 04 · CR-03) · CV-05 · Montos y cálculos (RNF-02, RF-20, RF-26, RF-28, RNF-10)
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
