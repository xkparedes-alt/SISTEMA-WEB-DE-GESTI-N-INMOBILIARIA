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
