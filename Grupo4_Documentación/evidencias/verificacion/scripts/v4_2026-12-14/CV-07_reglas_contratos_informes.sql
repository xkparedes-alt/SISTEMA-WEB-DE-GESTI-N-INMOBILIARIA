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
