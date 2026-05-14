-- ============================================================
-- MÓDULO RECURSOS: empleados, vehículos, socios
-- Ejecutar: docker exec -i n8n_postgres psql -U n8n_user -d n8n < schema_recursos.sql
-- ============================================================

-- Insertar recursos de prueba para las empresas existentes
DO $$
DECLARE
  id_andinas   UUID;
  id_logistica UUID;
  id_servicios UUID;
  id_transporte UUID;
BEGIN
  SELECT id INTO id_andinas   FROM empresas WHERE cuit = '30-71234567-8';
  SELECT id INTO id_logistica FROM empresas WHERE cuit = '30-68901234-5';
  SELECT id INTO id_servicios FROM empresas WHERE cuit = '30-55678901-2';
  SELECT id INTO id_transporte FROM empresas WHERE cuit = '30-44567890-1';

  -- Empleados Construcciones Andinas
  INSERT INTO recursos (empresa_id, tipo, nombre, identificador, cuil, cargo) VALUES
  (id_andinas, 'empleado', 'Juan Carlos Perez',    '32456789', '20-32456789-4', 'Operario'),
  (id_andinas, 'empleado', 'Maria Fernanda Lopez', '28901234', '27-28901234-6', 'Administrativa'),
  (id_andinas, 'empleado', 'Roberto Gimenez',      '35678901', '20-35678901-2', 'Capataz');

  -- Vehiculos Construcciones Andinas
  INSERT INTO recursos (empresa_id, tipo, nombre, identificador, patente, marca, modelo, anio) VALUES
  (id_andinas, 'vehiculo', 'Camion Mercedes Benz', 'AC123BD', 'AC123BD', 'Mercedes Benz', 'Actros 2651', 2019),
  (id_andinas, 'vehiculo', 'Camioneta Ford',       'ZX456YW', 'ZX456YW', 'Ford',          'F-150',       2021);

  -- Empleados Logistica del Norte
  INSERT INTO recursos (empresa_id, tipo, nombre, identificador, cuil, cargo) VALUES
  (id_logistica, 'empleado', 'Carlos Mendez',    '29567890', '20-29567890-5', 'Chofer'),
  (id_logistica, 'empleado', 'Ana Paula Torres', '33123456', '27-33123456-9', 'Supervisora');

  -- Vehiculos Logistica del Norte
  INSERT INTO recursos (empresa_id, tipo, nombre, identificador, patente, marca, modelo, anio) VALUES
  (id_logistica, 'vehiculo', 'Semi Volvo FH',  'BD789KL', 'BD789KL', 'Volvo',    'FH 460',     2020),
  (id_logistica, 'vehiculo', 'Trailer Scania', 'MN012OP', 'MN012OP', 'Scania',   'R450',       2018);

  -- Empleados Servicios Tecnicos
  INSERT INTO recursos (empresa_id, tipo, nombre, identificador, cuil, cargo) VALUES
  (id_servicios, 'empleado', 'Diego Herrera', '31234567', '20-31234567-8', 'Tecnico');

  -- Socios/Monotributistas Transportes
  INSERT INTO recursos (empresa_id, tipo, nombre, identificador, cuil, condicion_fiscal) VALUES
  (id_transporte, 'socio_monotributista', 'Luis Alberto Rios', '27890123', '20-27890123-3', 'monotributista'),
  (id_transporte, 'socio_monotributista', 'Sandra Morales',    '34567890', '27-34567890-1', 'autonomo');

  -- Vehiculos Transportes Mendoza
  INSERT INTO recursos (empresa_id, tipo, nombre, identificador, patente, marca, modelo, anio) VALUES
  (id_transporte, 'vehiculo', 'Camion Iveco',   'QR345ST', 'QR345ST', 'Iveco',    'Stralis 480', 2022);

END $$;

-- Verificar
SELECT e.razon_social, r.tipo, r.nombre, r.identificador
FROM recursos r
JOIN empresas e ON e.id = r.empresa_id
ORDER BY e.razon_social, r.tipo, r.nombre;
