-- ============================================================
-- SCHEMA: Usuarios del sistema DocControl
-- Ejecutar: docker exec -i n8n_postgres psql -U n8n_user -d n8n < 04_schema_usuarios.sql
-- ============================================================

-- Enum roles
DO $$ BEGIN
  CREATE TYPE rol_usuario AS ENUM ('admin', 'auditor', 'visualizador', 'empresa');
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- Tabla usuarios
CREATE TABLE IF NOT EXISTS dc_usuarios (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    nombre          VARCHAR(150) NOT NULL,
    email           VARCHAR(150) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,  -- bcrypt en producción, plain en demo
    rol             rol_usuario NOT NULL DEFAULT 'visualizador',
    empresa_id      UUID REFERENCES empresas(id) ON DELETE SET NULL, -- para rol=empresa
    activo          BOOLEAN NOT NULL DEFAULT TRUE,
    ultimo_acceso   TIMESTAMP,
    created_at      TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_dc_usuarios_email ON dc_usuarios(email);
CREATE INDEX IF NOT EXISTS idx_dc_usuarios_rol   ON dc_usuarios(rol);

-- Trigger updated_at
CREATE OR REPLACE FUNCTION trigger_set_updated_at_usuarios()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS set_updated_at_dc_usuarios ON dc_usuarios;
CREATE TRIGGER set_updated_at_dc_usuarios
    BEFORE UPDATE ON dc_usuarios
    FOR EACH ROW EXECUTE FUNCTION trigger_set_updated_at_usuarios();

-- Tabla sesiones (para auditoría)
CREATE TABLE IF NOT EXISTS dc_sesiones (
    id          SERIAL PRIMARY KEY,
    usuario_id  UUID NOT NULL REFERENCES dc_usuarios(id) ON DELETE CASCADE,
    ip          VARCHAR(50),
    user_agent  TEXT,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_dc_sesiones_usuario ON dc_sesiones(usuario_id);

-- Usuarios demo (password en plain-text, en prod usar bcrypt)
-- Nota: en producción reemplazar password_hash con hash bcrypt real
INSERT INTO dc_usuarios (nombre, email, password_hash, rol) VALUES
  ('Administrador', 'admin@doccontrol.com',   'admin2025',   'admin'),
  ('Auditor Demo',  'auditor@doccontrol.com', 'auditor2025', 'auditor'),
  ('Solo Vista',    'vista@doccontrol.com',   'vista2025',   'visualizador')
ON CONFLICT (email) DO NOTHING;
