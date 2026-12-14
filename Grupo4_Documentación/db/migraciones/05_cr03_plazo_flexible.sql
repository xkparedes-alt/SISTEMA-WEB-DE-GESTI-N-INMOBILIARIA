-- =====================================================================
-- Grupo 4 · Migración 05 · 14/12/2026 · Ajuste del CR-03, punto 2
-- Decisión comunicada por el enlace con la cliente (14/12/2026, 10:20):
-- el arriendo tradicional también se puede pactar por menos de dos años.
-- Se elimina el bloqueo; la penalización queda como dato opcional y el
-- sistema marca los contratos de vivienda menores a 24 meses.
-- =====================================================================
BEGIN;
SET LOCAL search_path TO inmo, public;
ALTER TABLE contratos_arriendo DROP CONSTRAINT IF EXISTS ck_plazo_vivienda_penalizacion;
ALTER TABLE contratos_arriendo ADD COLUMN plazo_menor_24_meses boolean
  GENERATED ALWAYS AS (destino = 'VIVIENDA' AND plazo_meses < 24) STORED;
COMMENT ON COLUMN contratos_arriendo.penalizacion IS 'Penalización pactada (opcional). CR-03 ajustado el 14/12/2026';
COMMENT ON COLUMN contratos_arriendo.plazo_menor_24_meses IS 'Aviso: contrato de vivienda menor a 24 meses (Ley de Inquilinato)';
UPDATE parametros SET valor = '05 · 14/12/2026', fecha_actualizacion = now() WHERE clave = 'version_esquema';
COMMIT;
