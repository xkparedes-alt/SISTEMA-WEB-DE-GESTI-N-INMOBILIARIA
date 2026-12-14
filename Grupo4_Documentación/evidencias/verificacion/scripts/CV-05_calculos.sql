-- =====================================================================
-- CV-05 · Montos y cálculos (RNF-02, RF-20, RF-26, RF-28, RNF-10)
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
         WHERE table_schema='inmo' AND t.table_type='BASE TABLE'
         AND column_name IN ('monto','monto_generado','comision','valor','canon','garantia','valor_mensual','alicuota','monto_pago','avaluo_catastral')$q$);
    r := r || jsonb_build_object('p','T01','req','RNF-02','esp','Todas las columnas de dinero en NUMERIC con 2 decimales','obt',v,'pat','^(\d+) de \1 ','t','N');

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

    RAISE EXCEPTION 'fin' USING ERRCODE = 'VV999';   -- revierte todos los datos sintéticos
  EXCEPTION WHEN SQLSTATE 'VV999' THEN NULL;
  END;
  INSERT INTO resultado_cv (caso, prueba, requisito, esperado, obtenido, veredicto)
  SELECT 'CV-05', x->>'p', x->>'req', x->>'esp', x->>'obt',
         CASE WHEN x->>'t' = 'H' THEN 'HALLAZGO' WHEN (x->>'obt') ~ (x->>'pat') THEN 'CONFORME' ELSE 'NO CONFORME' END
  FROM jsonb_array_elements(r) x;
END $$;
SELECT caso, prueba, requisito, esperado, obtenido, veredicto, ejecutado FROM resultado_cv WHERE caso = 'CV-05' ORDER BY prueba;
