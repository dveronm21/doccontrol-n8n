-- ============================================================
-- EXTENSIONES / AJUSTES ADICIONALES DOCONTROL
-- Reglas, rubros, rechazo con motivo, QR (sin cambios de tabla)
-- ============================================================

-- Rubro / categoria de empresa (para motor de reglas)
ALTER TABLE empresas
  ADD COLUMN IF NOT EXISTS rubro VARCHAR(120);

-- Campos de rechazo (auditoria)
ALTER TABLE documentos
  ADD COLUMN IF NOT EXISTS rechazado_por VARCHAR(100);

ALTER TABLE documentos
  ADD COLUMN IF NOT EXISTS fecha_rechazo TIMESTAMP;

-- Motor de reglas: documentos requeridos por rubro
CREATE TABLE IF NOT EXISTS dc_reglas_documentos (
  id                SERIAL PRIMARY KEY,
  rubro             VARCHAR(120) NOT NULL,
  tipo_documento_id INTEGER NOT NULL REFERENCES tipos_documento(id) ON DELETE CASCADE,
  aplica_a          VARCHAR(30) NOT NULL DEFAULT 'empresa', -- empresa / empleado / vehiculo / socio
  obligatorio       BOOLEAN NOT NULL DEFAULT TRUE,
  activo            BOOLEAN NOT NULL DEFAULT TRUE,
  created_at        TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_dc_reglas_rubro ON dc_reglas_documentos(rubro);
CREATE INDEX IF NOT EXISTS idx_dc_reglas_tipo ON dc_reglas_documentos(tipo_documento_id);
