-- Grupo 4 · Migración 03 · 14/12/2026
-- Corrige fn_estado_contrato: en contratos_arriendo, fecha_fin es una columna
-- generada y todavía no tiene valor en un disparador BEFORE INSERT; se calcula
-- con la misma fórmula (detectado por CV-07 T06 en la re-prueba).
BEGIN;
SET LOCAL search_path TO inmo, public;
CREATE OR REPLACE FUNCTION fn_estado_contrato() RETURNS trigger LANGUAGE plpgsql AS $$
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
UPDATE parametros SET valor = '03 · 14/12/2026', fecha_actualizacion = now() WHERE clave = 'version_esquema';
COMMIT;
