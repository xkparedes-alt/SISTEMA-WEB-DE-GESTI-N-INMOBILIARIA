-- =====================================================================
-- CV-06 · Cierre de mes (RF-34, RF-35, RN-11, RN-17, HU-15)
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
    v := pg_temp.vv($q$INSERT INTO cierres_mes (periodo, cerrado_por) VALUES ('2031-03-01', 990002)$q$, 990002, true);
    r := r || jsonb_build_object('p','T02','req','RF-34','esp','Cierre registrado (OK filas=1)','obt',v,'pat','^OK filas=1$','t','N');

    -- T03 RN-17 / HU-15 CA1: el cierre guarda usuario, fecha y hora
    v := pg_temp.vv($q$SELECT 'cerrado_por=' || cerrado_por || ' fecha_hora_registrada=' || (fecha_cierre IS NOT NULL) FROM cierres_mes WHERE periodo = '2031-03-01'$q$);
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
    r := r || jsonb_build_object('p','T07','req','RF-35','esp','Rechazado: el mes está cerrado','obt',v,'pat','^ERROR .*cerrado','t','N');

    -- T08 Control: en un mes abierto el registro sí se acepta
    v := pg_temp.vv($q$INSERT INTO movimientos (id_propiedad, fecha, tipo, categoria, monto, registrado_por) VALUES (990101, '2031-04-05', 'INGRESO', 'Canon', 500.00, 990002)$q$, 990002, true);
    r := r || jsonb_build_object('p','T08','req','RF-22','esp','Aceptado en mes abierto (OK filas=1)','obt',v,'pat','^OK filas=1$','t','N');

    -- T09 RF-34 / HU-15 (v1.1): el propietario también puede cerrar su mes
    v := pg_temp.vv($q$INSERT INTO cierres_mes (periodo, cerrado_por) VALUES ('2031-04-01', 990001)$q$, 990001, true);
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

    RAISE EXCEPTION 'fin' USING ERRCODE = 'VV999';
  EXCEPTION WHEN SQLSTATE 'VV999' THEN NULL;
  END;
  INSERT INTO resultado_cv (caso, prueba, requisito, esperado, obtenido, veredicto)
  SELECT 'CV-06', x->>'p', x->>'req', x->>'esp', x->>'obt',
         CASE WHEN x->>'t' = 'H' THEN 'HALLAZGO' WHEN (x->>'obt') ~ (x->>'pat') THEN 'CONFORME' ELSE 'NO CONFORME' END
  FROM jsonb_array_elements(r) x;
END $$;
SELECT caso, prueba, requisito, esperado, obtenido, veredicto, ejecutado FROM resultado_cv WHERE caso = 'CV-06' ORDER BY prueba;
