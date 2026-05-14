-- ============================================================
-- SISTEMA DOCUMENTAL TIPO INFOCONTROL
-- Base de datos PostgreSQL - Schema completo
-- ============================================================

-- ──────────────────────────────────────────────
-- EXTENSIONES
-- ──────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm"; -- búsqueda fuzzy por nombre

-- ──────────────────────────────────────────────
-- TIPOS ENUMERADOS
-- ──────────────────────────────────────────────
CREATE TYPE estado_documento AS ENUM (
    'pendiente',    -- no subido aún
    'presentado',   -- subido, esperando revisión
    'aprobado',     -- validado OK
    'rechazado',    -- rechazado, requiere resubida
    'vencido'       -- fecha de vencimiento superada
);

CREATE TYPE tipo_recurso AS ENUM (
    'empleado',
    'vehiculo',
    'socio_monotributista'
);

CREATE TYPE estado_empresa AS ENUM (
    'habilitada',
    'inhabilitada',
    'suspendida'
);

-- ──────────────────────────────────────────────
-- TABLA: empresas
-- ──────────────────────────────────────────────
CREATE TABLE empresas (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    razon_social    VARCHAR(200) NOT NULL,
    cuit            VARCHAR(13) NOT NULL UNIQUE,  -- formato: XX-XXXXXXXX-X
    estado          estado_empresa NOT NULL DEFAULT 'habilitada',
    email_contacto  VARCHAR(150),
    telefono        VARCHAR(50),
    direccion       TEXT,
    fecha_alta      TIMESTAMP NOT NULL DEFAULT NOW(),
    fecha_baja      TIMESTAMP,
    notas           TEXT,
    created_at      TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_empresas_cuit ON empresas(cuit);
CREATE INDEX idx_empresas_razon_social ON empresas USING gin(razon_social gin_trgm_ops);
CREATE INDEX idx_empresas_estado ON empresas(estado);

-- ──────────────────────────────────────────────
-- TABLA: tipos_documento
-- Catálogo maestro de documentos requeridos
-- ──────────────────────────────────────────────
CREATE TABLE tipos_documento (
    id                  SERIAL PRIMARY KEY,
    nombre              VARCHAR(200) NOT NULL,
    descripcion         TEXT,
    aplica_a            tipo_recurso NOT NULL,  -- empresa, empleado, vehiculo, socio
    aplica_a_empresa    BOOLEAN NOT NULL DEFAULT FALSE, -- también aplica nivel empresa
    tiene_vencimiento   BOOLEAN NOT NULL DEFAULT TRUE,
    dias_alerta         INTEGER NOT NULL DEFAULT 30, -- alertar X días antes del vencimiento
    es_obligatorio      BOOLEAN NOT NULL DEFAULT TRUE,
    auditado_por_ic     BOOLEAN NOT NULL DEFAULT TRUE, -- auditado por el sistema
    activo              BOOLEAN NOT NULL DEFAULT TRUE,
    orden               INTEGER NOT NULL DEFAULT 0,
    created_at          TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Insertar catálogo base desde la matriz de requerimientos
INSERT INTO tipos_documento (nombre, aplica_a, aplica_a_empresa, tiene_vencimiento, dias_alerta, es_obligatorio, auditado_por_ic, orden) VALUES
-- NIVEL EMPRESA - General
('Formulario 931',                          'empleado', TRUE, TRUE,  30, TRUE,  TRUE, 10),
('Acuse de presentación F.931',             'empleado', TRUE, TRUE,  30, TRUE,  TRUE, 11),
('Recibo de pago F.931',                    'empleado', TRUE, TRUE,  30, TRUE,  TRUE, 12),
('Planes de pago seguridad social',         'empleado', TRUE, TRUE,  30, FALSE, TRUE, 13),
('ART - Cláusula de no repetición',         'empleado', TRUE, TRUE,  30, TRUE,  TRUE, 14),
('Constancia de inscripción en AFIP',       'empleado', TRUE, FALSE, 30, TRUE,  TRUE, 15),

-- NIVEL EMPLEADO - General
('DNI - Documento Nacional de Identidad',   'empleado', FALSE, FALSE, 30, TRUE,  TRUE, 20),
('Alta temprana AFIP',                      'empleado', FALSE, FALSE, 30, TRUE,  TRUE, 21),
('SVO - Certificado afiliación y nómina',   'empleado', FALSE, TRUE,  30, TRUE,  TRUE, 22),
('ART - Certificado afiliación y nómina',   'empleado', FALSE, TRUE,  30, TRUE,  TRUE, 23),
('Nómina personal incluido en F.931',       'empleado', FALSE, TRUE,  30, TRUE,  TRUE, 24),
('Recibo de sueldo firmado',                'empleado', FALSE, TRUE,  30, TRUE,  TRUE, 25),
('Certificado de Antecedentes',             'empleado', FALSE, TRUE,  90, TRUE,  TRUE, 26),
('Baja de AFIP',                            'empleado', FALSE, FALSE, 30, FALSE, TRUE, 27),
('Liquidación Final - Recibo firmado',      'empleado', FALSE, FALSE, 30, FALSE, TRUE, 28),

-- NIVEL VEHÍCULO - General
('Tarjeta Verde / Cédula vigente',          'vehiculo', FALSE, TRUE,  30, TRUE,  TRUE, 30),
('Título de Propiedad / Contrato Alquiler', 'vehiculo', FALSE, FALSE, 30, TRUE,  TRUE, 31),
('Póliza de Seguro Automotor',              'vehiculo', FALSE, TRUE,  30, TRUE,  TRUE, 32),
('Comprobante de pago del seguro',          'vehiculo', FALSE, TRUE,  30, TRUE,  TRUE, 33),
('Verificación Técnica Vehicular (VTV)',    'vehiculo', FALSE, TRUE,  30, TRUE,  TRUE, 34),

-- NIVEL SOCIO/MONOTRIBUTISTA - General
('DNI Socio / Monotributista',              'socio_monotributista', FALSE, FALSE, 30, TRUE,  TRUE, 40),
('Seguro de accidentes personales',         'socio_monotributista', FALSE, TRUE,  30, TRUE,  TRUE, 41),
('Comprobante de pago del seguro',          'socio_monotributista', FALSE, TRUE,  30, TRUE,  TRUE, 42),
('Certificado de Antecedentes',             'socio_monotributista', FALSE, TRUE,  90, TRUE,  TRUE, 43);

-- ──────────────────────────────────────────────
-- TABLA: recursos
-- Empleados, vehículos y socios de una empresa
-- ──────────────────────────────────────────────
CREATE TABLE recursos (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    empresa_id      UUID NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
    tipo            tipo_recurso NOT NULL,
    -- Campos comunes
    nombre          VARCHAR(200),   -- nombre persona o descripción vehículo
    identificador   VARCHAR(50),    -- DNI, CUIL, dominio/patente
    activo          BOOLEAN NOT NULL DEFAULT TRUE,
    fecha_alta      TIMESTAMP NOT NULL DEFAULT NOW(),
    fecha_baja      TIMESTAMP,
    -- Campos específicos empleado
    cuil            VARCHAR(13),
    cargo           VARCHAR(100),
    -- Campos específicos vehículo
    patente         VARCHAR(20),
    marca           VARCHAR(50),
    modelo          VARCHAR(50),
    anio            INTEGER,
    -- Campos específicos socio
    condicion_fiscal VARCHAR(50),   -- monotributista, autónomo
    created_at      TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_recursos_empresa ON recursos(empresa_id);
CREATE INDEX idx_recursos_tipo ON recursos(tipo);
CREATE INDEX idx_recursos_identificador ON recursos(identificador);
CREATE INDEX idx_recursos_activo ON recursos(activo);

-- ──────────────────────────────────────────────
-- TABLA: documentos
-- Instancia de un documento para empresa o recurso
-- ──────────────────────────────────────────────
CREATE TABLE documentos (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tipo_documento_id   INTEGER NOT NULL REFERENCES tipos_documento(id),
    empresa_id          UUID NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
    recurso_id          UUID REFERENCES recursos(id) ON DELETE CASCADE, -- NULL si es doc de empresa
    estado              estado_documento NOT NULL DEFAULT 'pendiente',
    -- Archivo
    archivo_nombre      VARCHAR(255),
    archivo_path        VARCHAR(500),   -- path en el filesystem / S3
    archivo_size        INTEGER,        -- bytes
    archivo_mime        VARCHAR(100),
    -- Fechas
    fecha_emision       DATE,
    fecha_vencimiento   DATE,
    fecha_presentacion  TIMESTAMP,
    fecha_aprobacion    TIMESTAMP,
    -- Auditoría
    aprobado_por        VARCHAR(100),
    motivo_rechazo      TEXT,
    notas               TEXT,
    -- Control
    alerta_enviada      BOOLEAN NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_documentos_empresa ON documentos(empresa_id);
CREATE INDEX idx_documentos_recurso ON documentos(recurso_id);
CREATE INDEX idx_documentos_tipo ON documentos(tipo_documento_id);
CREATE INDEX idx_documentos_estado ON documentos(estado);
CREATE INDEX idx_documentos_vencimiento ON documentos(fecha_vencimiento);
CREATE INDEX idx_documentos_alerta ON documentos(alerta_enviada, fecha_vencimiento);

-- ──────────────────────────────────────────────
-- TABLA: historial_documentos
-- Auditoría completa de cambios de estado
-- ──────────────────────────────────────────────
CREATE TABLE historial_documentos (
    id              SERIAL PRIMARY KEY,
    documento_id    UUID NOT NULL REFERENCES documentos(id) ON DELETE CASCADE,
    estado_anterior estado_documento,
    estado_nuevo    estado_documento NOT NULL,
    usuario         VARCHAR(100),
    comentario      TEXT,
    created_at      TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_historial_documento ON historial_documentos(documento_id);

-- ──────────────────────────────────────────────
-- TABLA: alertas_vencimiento
-- Log de alertas enviadas por Telegram
-- ──────────────────────────────────────────────
CREATE TABLE alertas_vencimiento (
    id              SERIAL PRIMARY KEY,
    documento_id    UUID NOT NULL REFERENCES documentos(id) ON DELETE CASCADE,
    empresa_id      UUID NOT NULL REFERENCES empresas(id),
    dias_restantes  INTEGER NOT NULL,
    canal           VARCHAR(50) NOT NULL DEFAULT 'telegram',
    mensaje         TEXT,
    enviado         BOOLEAN NOT NULL DEFAULT FALSE,
    error           TEXT,
    created_at      TIMESTAMP NOT NULL DEFAULT NOW()
);

-- ──────────────────────────────────────────────
-- VIEWS útiles
-- ──────────────────────────────────────────────

-- Vista: cumplimiento por empresa
CREATE VIEW v_cumplimiento_empresa AS
SELECT
    e.id,
    e.razon_social,
    e.cuit,
    e.estado,
    COUNT(d.id) FILTER (WHERE d.estado = 'aprobado') AS docs_aprobados,
    COUNT(d.id) FILTER (WHERE d.estado = 'pendiente') AS docs_pendientes,
    COUNT(d.id) FILTER (WHERE d.estado = 'vencido') AS docs_vencidos,
    COUNT(d.id) FILTER (WHERE d.estado = 'rechazado') AS docs_rechazados,
    COUNT(d.id) AS docs_total,
    CASE
        WHEN COUNT(d.id) = 0 THEN 0
        ELSE ROUND(100.0 * COUNT(d.id) FILTER (WHERE d.estado = 'aprobado') / COUNT(d.id), 1)
    END AS porcentaje_cumplimiento
FROM empresas e
LEFT JOIN documentos d ON d.empresa_id = e.id
GROUP BY e.id, e.razon_social, e.cuit, e.estado;

-- Vista: documentos próximos a vencer (30 días)
CREATE VIEW v_documentos_por_vencer AS
SELECT
    d.id,
    e.razon_social,
    e.cuit,
    r.nombre AS recurso_nombre,
    r.tipo AS recurso_tipo,
    td.nombre AS tipo_documento,
    d.fecha_vencimiento,
    d.fecha_vencimiento - CURRENT_DATE AS dias_restantes,
    d.estado,
    d.alerta_enviada
FROM documentos d
JOIN empresas e ON e.id = d.empresa_id
JOIN tipos_documento td ON td.id = d.tipo_documento_id
LEFT JOIN recursos r ON r.id = d.recurso_id
WHERE d.fecha_vencimiento IS NOT NULL
  AND d.fecha_vencimiento BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '30 days'
  AND d.estado NOT IN ('vencido', 'rechazado')
ORDER BY d.fecha_vencimiento ASC;

-- ──────────────────────────────────────────────
-- FUNCIÓN: actualizar updated_at automáticamente
-- ──────────────────────────────────────────────
CREATE OR REPLACE FUNCTION trigger_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER set_updated_at_empresas
    BEFORE UPDATE ON empresas
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER set_updated_at_recursos
    BEFORE UPDATE ON recursos
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

CREATE TRIGGER set_updated_at_documentos
    BEFORE UPDATE ON documentos
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at();

-- ──────────────────────────────────────────────
-- FUNCIÓN: marcar documentos vencidos automáticamente
-- (ejecutar diariamente desde n8n)
-- ──────────────────────────────────────────────
CREATE OR REPLACE FUNCTION marcar_documentos_vencidos()
RETURNS INTEGER AS $$
DECLARE
    cantidad INTEGER;
BEGIN
    UPDATE documentos
    SET estado = 'vencido'
    WHERE fecha_vencimiento < CURRENT_DATE
      AND estado IN ('aprobado', 'presentado', 'pendiente');
    GET DIAGNOSTICS cantidad = ROW_COUNT;
    RETURN cantidad;
END;
$$ LANGUAGE plpgsql;

