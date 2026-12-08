-- Sistema Web de Gestión Inmobiliaria / Grupo 4
-- Esquema lógico inicial, v0.1, 02/12/2026. Borrador NO ejecutado ni aprobado.
-- Entrada: SRS v1.1 (24/11/2026), DAS v0.1 y MER-01.
-- IMPORTANTE: autorización por propietario y bloqueo de meses cerrados requieren
-- verificaciones de servicio/transacciones; este DDL no sustituye dichas pruebas.
BEGIN;

CREATE TABLE usuario (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre VARCHAR(160) NOT NULL,
  correo VARCHAR(180) NOT NULL UNIQUE,
  clave_hash TEXT NOT NULL,
  rol VARCHAR(24) NOT NULL CHECK (rol IN ('propietario','administrador','asistente')),
  activo BOOLEAN NOT NULL DEFAULT TRUE,
  creado_en TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE usuario_modulo (
  usuario_id BIGINT NOT NULL REFERENCES usuario(id),
  modulo SMALLINT NOT NULL CHECK (modulo BETWEEN 1 AND 7),
  PRIMARY KEY(usuario_id, modulo)
);

CREATE TABLE propiedad (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  codigo VARCHAR(30) NOT NULL UNIQUE,
  propietario_id BIGINT NOT NULL REFERENCES usuario(id),
  tipo VARCHAR(20) NOT NULL CHECK (tipo IN ('casa','departamento','local_comercial')),
  ubicacion TEXT NOT NULL,
  metros_cuadrados NUMERIC(12,2) CHECK (metros_cuadrados > 0),
  pisos INTEGER CHECK (pisos >= 0),
  ambientes INTEGER CHECK (ambientes >= 0),
  amoblada_equipada BOOLEAN NOT NULL DEFAULT FALSE,
  modalidad VARCHAR(16) NOT NULL CHECK (modalidad IN ('tradicional','temporal')),
  canon_referencial NUMERIC(14,2) NOT NULL CHECK (canon_referencial >= 0),
  costo_adquisicion NUMERIC(14,2) NOT NULL CHECK (costo_adquisicion >= 0),
  anio_adquisicion INTEGER NOT NULL CHECK (anio_adquisicion BETWEEN 1900 AND 2100),
  creado_en TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_propiedad_propietario ON propiedad(propietario_id);
CREATE INDEX idx_propiedad_modalidad ON propiedad(modalidad, tipo);

CREATE TABLE arrendatario (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre VARCHAR(160) NOT NULL,
  identificacion VARCHAR(40),
  contacto VARCHAR(180)
);

CREATE TABLE contrato_arrendamiento (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  propiedad_id BIGINT NOT NULL REFERENCES propiedad(id),
  arrendatario_id BIGINT NOT NULL REFERENCES arrendatario(id),
  firma DATE NOT NULL,
  inicio DATE NOT NULL,
  vencimiento DATE NOT NULL,
  canon NUMERIC(14,2) NOT NULL CHECK (canon >= 0),
  dia_pago SMALLINT CHECK (dia_pago BETWEEN 1 AND 31),
  garantia NUMERIC(14,2) NOT NULL DEFAULT 0 CHECK (garantia >= 0),
  fecha_entrega_garantia DATE,
  estado VARCHAR(16) NOT NULL DEFAULT 'vigente' CHECK (estado IN ('vigente','vencido','terminado')),
  fecha_terminacion DATE,
  motivo_terminacion TEXT,
  CHECK (vencimiento >= inicio),
  CHECK ((estado <> 'terminado') OR (fecha_terminacion IS NOT NULL AND motivo_terminacion IS NOT NULL))
);
CREATE INDEX idx_contrato_arrendamiento_propiedad ON contrato_arrendamiento(propiedad_id);
CREATE INDEX idx_contrato_arrendamiento_vencimiento ON contrato_arrendamiento(vencimiento);

CREATE TABLE administrador_externo (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  nombre_razon_social VARCHAR(180) NOT NULL,
  identificacion VARCHAR(40),
  contacto VARCHAR(180)
);

CREATE TABLE contrato_administracion (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  administrador_externo_id BIGINT NOT NULL REFERENCES administrador_externo(id),
  propietario_id BIGINT NOT NULL REFERENCES usuario(id),
  firma DATE NOT NULL,
  inicio DATE NOT NULL,
  vencimiento DATE NOT NULL,
  porcentaje_comision NUMERIC(5,2) NOT NULL CHECK (porcentaje_comision BETWEEN 0 AND 100),
  estado VARCHAR(16) NOT NULL DEFAULT 'vigente' CHECK (estado IN ('vigente','vencido','terminado')),
  fecha_terminacion DATE,
  motivo_terminacion TEXT,
  CHECK (vencimiento >= inicio),
  CHECK ((estado <> 'terminado') OR (fecha_terminacion IS NOT NULL AND motivo_terminacion IS NOT NULL))
);

CREATE TABLE contrato_admin_propiedad (
  contrato_administracion_id BIGINT NOT NULL REFERENCES contrato_administracion(id),
  propiedad_id BIGINT NOT NULL REFERENCES propiedad(id),
  PRIMARY KEY (contrato_administracion_id, propiedad_id)
);
-- El backend validará que solo vincule propiedades temporales del propietario.

CREATE TABLE periodo_mensual (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  propietario_id BIGINT NOT NULL REFERENCES usuario(id),
  anio INTEGER NOT NULL CHECK (anio BETWEEN 2000 AND 2100),
  mes SMALLINT NOT NULL CHECK (mes BETWEEN 1 AND 12),
  cerrado BOOLEAN NOT NULL DEFAULT FALSE,
  fecha_cierre TIMESTAMPTZ,
  usuario_cierre_id BIGINT REFERENCES usuario(id),
  UNIQUE (propietario_id, anio, mes),
  CHECK ((NOT cerrado) OR (fecha_cierre IS NOT NULL AND usuario_cierre_id IS NOT NULL))
);

CREATE TABLE bien_inventario (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  propiedad_id BIGINT NOT NULL REFERENCES propiedad(id),
  descripcion TEXT NOT NULL,
  categoria VARCHAR(80),
  cantidad INTEGER NOT NULL CHECK (cantidad > 0),
  valor_unitario NUMERIC(14,2) NOT NULL CHECK (valor_unitario >= 0),
  estado VARCHAR(80) NOT NULL,
  fecha DATE NOT NULL
);
CREATE INDEX idx_inventario_propiedad ON bien_inventario(propiedad_id);

CREATE TABLE ingreso (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  propiedad_id BIGINT NOT NULL REFERENCES propiedad(id),
  periodo_id BIGINT NOT NULL REFERENCES periodo_mensual(id),
  fecha DATE NOT NULL,
  concepto VARCHAR(180) NOT NULL,
  monto NUMERIC(14,2) NOT NULL CHECK (monto >= 0)
);
CREATE INDEX idx_ingreso_periodo_propiedad ON ingreso(periodo_id, propiedad_id);

CREATE TABLE egreso_operativo (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  propiedad_id BIGINT NOT NULL REFERENCES propiedad(id),
  periodo_id BIGINT NOT NULL REFERENCES periodo_mensual(id),
  fecha DATE NOT NULL,
  categoria VARCHAR(80) NOT NULL,
  descripcion TEXT,
  monto NUMERIC(14,2) NOT NULL CHECK (monto >= 0)
);
CREATE INDEX idx_egreso_periodo_propiedad ON egreso_operativo(periodo_id, propiedad_id);

CREATE TABLE informe_mensual (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  propiedad_id BIGINT NOT NULL REFERENCES propiedad(id),
  periodo_id BIGINT NOT NULL REFERENCES periodo_mensual(id),
  plataforma VARCHAR(40) NOT NULL,
  cantidad_reservas INTEGER NOT NULL CHECK (cantidad_reservas >= 0),
  noches INTEGER NOT NULL CHECK (noches >= 0),
  monto_generado NUMERIC(14,2) NOT NULL CHECK (monto_generado >= 0),
  origen VARCHAR(40) NOT NULL CHECK (origen IN ('administrador_externo','plataforma')),
  registrado_por BIGINT NOT NULL REFERENCES usuario(id),
  registrado_en TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (propiedad_id, periodo_id, plataforma)
);
-- La base de cálculo neta/bruta sigue pendiente de respuesta PD-01.
-- El formato del archivo externo es pendiente PD-09.

CREATE TABLE factura_administrador (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  contrato_administracion_id BIGINT NOT NULL REFERENCES contrato_administracion(id),
  numero VARCHAR(80) NOT NULL,
  fecha DATE NOT NULL,
  periodo_id BIGINT NOT NULL REFERENCES periodo_mensual(id),
  monto NUMERIC(14,2) NOT NULL CHECK (monto >= 0)
);

CREATE TABLE adecuacion (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  propiedad_id BIGINT NOT NULL REFERENCES propiedad(id),
  descripcion TEXT NOT NULL,
  fecha DATE NOT NULL,
  monto NUMERIC(14,2) NOT NULL CHECK (monto >= 0)
);

CREATE TABLE documento (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  tipo_documento VARCHAR(40) NOT NULL CHECK (tipo_documento IN ('arrendamiento','administracion','factura_admin','acta_inventario')),
  contrato_arrendamiento_id BIGINT REFERENCES contrato_arrendamiento(id),
  contrato_administracion_id BIGINT REFERENCES contrato_administracion(id),
  factura_administrador_id BIGINT REFERENCES factura_administrador(id),
  propiedad_id BIGINT REFERENCES propiedad(id),
  nombre_archivo TEXT NOT NULL,
  ruta_relativa TEXT NOT NULL UNIQUE,
  tamano_bytes BIGINT NOT NULL CHECK (tamano_bytes BETWEEN 1 AND 10485760),
  hash_sha256 CHAR(64) NOT NULL,
  cargado_por BIGINT NOT NULL REFERENCES usuario(id),
  fecha_carga TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (num_nonnulls(contrato_arrendamiento_id, contrato_administracion_id, factura_administrador_id, propiedad_id)=1)
);
-- La aplicación valida concordancia tipo_documento y FK asociada.
-- El archivo PDF se guarda en un volumen de Docker, nunca en PostgreSQL.

CREATE TABLE bitacora_auditoria (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  usuario_id BIGINT NOT NULL REFERENCES usuario(id),
  fecha_hora TIMESTAMPTZ NOT NULL DEFAULT now(),
  accion VARCHAR(48) NOT NULL,
  entidad VARCHAR(90) NOT NULL,
  registro_id BIGINT NOT NULL,
  valores_anteriores JSONB,
  valores_nuevos JSONB,
  ip_origen INET
);
CREATE INDEX idx_bitacora_fecha_usuario ON bitacora_auditoria(fecha_hora, usuario_id);

CREATE TABLE historial_cierre_periodo (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  periodo_id BIGINT NOT NULL REFERENCES periodo_mensual(id),
  propietario_id BIGINT NOT NULL REFERENCES usuario(id),
  usuario_id BIGINT NOT NULL REFERENCES usuario(id),
  fecha_hora TIMESTAMPTZ NOT NULL DEFAULT now(),
  accion VARCHAR(16) NOT NULL CHECK (accion IN ('cierre','reapertura')),
  motivo TEXT
);
-- Reapertura no habilitada sin decisión expresa del cliente (PD-05).

CREATE FUNCTION bloquear_cambios_auditoria() RETURNS TRIGGER AS $$
BEGIN
  RAISE EXCEPTION 'Los registros de auditoría son de solo lectura';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_bitacora_inmutable
BEFORE UPDATE OR DELETE ON bitacora_auditoria
FOR EACH ROW EXECUTE FUNCTION bloquear_cambios_auditoria();
CREATE TRIGGER trg_cierres_inmutables
BEFORE UPDATE OR DELETE ON historial_cierre_periodo
FOR EACH ROW EXECUTE FUNCTION bloquear_cambios_auditoria();

CREATE FUNCTION impedir_movimientos_periodo_cerrado() RETURNS TRIGGER AS $$
DECLARE v_periodo BIGINT;
BEGIN
  v_periodo := CASE WHEN TG_OP='DELETE' THEN OLD.periodo_id ELSE NEW.periodo_id END;
  IF EXISTS (SELECT 1 FROM periodo_mensual WHERE id=v_periodo AND cerrado) THEN
    RAISE EXCEPTION 'El período mensual está cerrado';
  END IF;
  RETURN CASE WHEN TG_OP='DELETE' THEN OLD ELSE NEW END;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER trg_ingreso_periodo_abierto
BEFORE INSERT OR UPDATE OR DELETE ON ingreso
FOR EACH ROW EXECUTE FUNCTION impedir_movimientos_periodo_cerrado();
CREATE TRIGGER trg_egreso_periodo_abierto
BEFORE INSERT OR UPDATE OR DELETE ON egreso_operativo
FOR EACH ROW EXECUTE FUNCTION impedir_movimientos_periodo_cerrado();

COMMIT;
-- PENDIENTE: pruebas de concurrencia y de consistencia propietario_id/propiedad_id/periodo_id,
-- permisos basados en propietario y auditoría automática de cada creación/cambio/anulación.
