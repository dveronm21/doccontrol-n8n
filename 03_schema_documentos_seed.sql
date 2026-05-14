-- ============================================================
-- SEED: Documentos de prueba con distintos estados
-- Simula una empresa con cumplimiento parcial real
-- ============================================================
DO $$
DECLARE
  id_andinas    UUID;
  id_logistica  UUID;
  id_servicios  UUID;
  id_transporte UUID;
  emp_perez     UUID;
  emp_lopez     UUID;
  emp_gimenez   UUID;
  emp_mendez    UUID;
  emp_torres    UUID;
  emp_herrera   UUID;
  veh_camion_a  UUID;
  veh_ford      UUID;
  veh_volvo     UUID;
  veh_scania    UUID;
  veh_iveco     UUID;
BEGIN
  SELECT id INTO id_andinas   FROM empresas WHERE cuit='30-71234567-8';
  SELECT id INTO id_logistica FROM empresas WHERE cuit='30-68901234-5';
  SELECT id INTO id_servicios FROM empresas WHERE cuit='30-55678901-2';
  SELECT id INTO id_transporte FROM empresas WHERE cuit='30-44567890-1';

  SELECT id INTO emp_perez    FROM recursos WHERE identificador='32456789';
  SELECT id INTO emp_lopez    FROM recursos WHERE identificador='28901234';
  SELECT id INTO emp_gimenez  FROM recursos WHERE identificador='35678901';
  SELECT id INTO emp_mendez   FROM recursos WHERE identificador='29567890';
  SELECT id INTO emp_torres   FROM recursos WHERE identificador='33123456';
  SELECT id INTO emp_herrera  FROM recursos WHERE identificador='31234567';
  SELECT id INTO veh_camion_a FROM recursos WHERE patente='AC123BD';
  SELECT id INTO veh_ford     FROM recursos WHERE patente='ZX456YW';
  SELECT id INTO veh_volvo    FROM recursos WHERE patente='BD789KL';
  SELECT id INTO veh_scania   FROM recursos WHERE patente='MN012OP';
  SELECT id INTO veh_iveco    FROM recursos WHERE patente='QR345ST';

  -- ── CONSTRUCCIONES ANDINAS (objetivo ~75%) ──────────────────
  -- Docs empresa aprobados
  INSERT INTO documentos (tipo_documento_id,empresa_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (1, id_andinas,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'), -- F931
  (2, id_andinas,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'), -- Acuse F931
  (3, id_andinas,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'), -- Recibo F931
  (5, id_andinas,'aprobado','2026-01-15','2026-04-15','2026-01-16','admin'), -- ART no repeticion
  (6, id_andinas,'aprobado','2026-01-01', NULL,       '2026-01-02','admin'), -- Constancia AFIP
  (4, id_andinas,'pendiente',NULL,NULL,NULL,NULL);                           -- Planes de pago

  -- Empleado Perez - completo
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_aprobacion,aprobado_por) VALUES
  (7,  id_andinas,emp_perez,'aprobado','2026-01-05','admin'),
  (8,  id_andinas,emp_perez,'aprobado','2026-01-05','admin'),
  (10, id_andinas,emp_perez,'aprobado','2026-01-05','admin');
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (12, id_andinas,emp_perez,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin');

  -- Empleado Lopez - parcial
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_aprobacion,aprobado_por) VALUES
  (7,  id_andinas,emp_lopez,'aprobado','2026-01-10','admin');
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado) VALUES
  (8,  id_andinas,emp_lopez,'pendiente'),
  (10, id_andinas,emp_lopez,'pendiente');
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (12, id_andinas,emp_lopez,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin');

  -- Empleado Gimenez - vencido
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_aprobacion,aprobado_por) VALUES
  (7, id_andinas,emp_gimenez,'aprobado','2025-06-01','admin');
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento) VALUES
  (12,id_andinas,emp_gimenez,'vencido','2026-01-01','2026-02-01');

  -- Vehiculo Camion - aprobado con VTV proxima a vencer
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (16,id_andinas,veh_camion_a,'aprobado','2025-06-01','2026-06-01','2025-06-02','admin'),
  (18,id_andinas,veh_camion_a,'aprobado','2026-01-01','2026-07-01','2026-01-02','admin'),
  (19,id_andinas,veh_camion_a,'aprobado','2026-01-15','2026-04-15','2026-01-16','admin'),
  (20,id_andinas,veh_camion_a,'aprobado','2025-09-01','2026-03-12','2025-09-02','admin'); -- VTV vence en 6 dias!

  -- Vehiculo Ford
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (16,id_andinas,veh_ford,'aprobado','2024-01-01','2026-12-31','2024-01-02','admin'),
  (18,id_andinas,veh_ford,'aprobado','2026-02-01','2026-08-01','2026-02-02','admin'),
  (20,id_andinas,veh_ford,'aprobado','2025-11-01','2026-05-01','2025-11-02','admin');

  -- ── LOGISTICA DEL NORTE (100% objetivo) ─────────────────────
  INSERT INTO documentos (tipo_documento_id,empresa_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (1,id_logistica,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'),
  (2,id_logistica,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'),
  (3,id_logistica,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'),
  (5,id_logistica,'aprobado','2026-01-15','2026-06-15','2026-01-16','admin'),
  (6,id_logistica,'aprobado','2026-01-01', NULL,       '2026-01-02','admin');

  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_aprobacion,aprobado_por) VALUES
  (7, id_logistica,emp_mendez,'aprobado','2026-01-05','admin'),
  (8, id_logistica,emp_mendez,'aprobado','2026-01-05','admin'),
  (10,id_logistica,emp_mendez,'aprobado','2026-01-05','admin');
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (12,id_logistica,emp_mendez,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin');

  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_aprobacion,aprobado_por) VALUES
  (7, id_logistica,emp_torres,'aprobado','2026-01-10','admin'),
  (8, id_logistica,emp_torres,'aprobado','2026-01-10','admin'),
  (10,id_logistica,emp_torres,'aprobado','2026-01-10','admin');
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (12,id_logistica,emp_torres,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin');

  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (16,id_logistica,veh_volvo,'aprobado','2025-06-01','2026-06-01','2025-06-02','admin'),
  (18,id_logistica,veh_volvo,'aprobado','2026-01-01','2026-12-31','2026-01-02','admin'),
  (20,id_logistica,veh_volvo,'aprobado','2026-01-01','2026-07-01','2026-01-02','admin'),
  (16,id_logistica,veh_scania,'aprobado','2024-06-01','2026-06-01','2024-06-02','admin'),
  (18,id_logistica,veh_scania,'aprobado','2026-02-01','2026-08-01','2026-02-02','admin'),
  (20,id_logistica,veh_scania,'aprobado','2026-03-01','2026-09-01','2026-03-02','admin');

  -- ── SERVICIOS TECNICOS CUYANOS (bajo cumplimiento ~30%) ──────
  INSERT INTO documentos (tipo_documento_id,empresa_id,estado) VALUES
  (1,id_servicios,'vencido'),
  (2,id_servicios,'vencido'),
  (3,id_servicios,'pendiente'),
  (5,id_servicios,'rechazado'),
  (6,id_servicios,'pendiente');

  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_aprobacion,aprobado_por) VALUES
  (7,id_servicios,emp_herrera,'aprobado','2026-01-05','admin');
  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado) VALUES
  (8,id_servicios,emp_herrera,'pendiente'),
  (10,id_servicios,emp_herrera,'pendiente'),
  (12,id_servicios,emp_herrera,'vencido');

  -- ── TRANSPORTES MENDOZA (~85%) ───────────────────────────────
  INSERT INTO documentos (tipo_documento_id,empresa_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (1,id_transporte,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'),
  (2,id_transporte,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'),
  (3,id_transporte,'aprobado','2026-03-01','2026-03-31','2026-03-02','admin'),
  (5,id_transporte,'aprobado','2026-01-15','2026-03-18','2026-01-16','admin'), -- ART vence en 12 dias
  (6,id_transporte,'aprobado','2026-01-01', NULL,       '2026-01-02','admin');

  INSERT INTO documentos (tipo_documento_id,empresa_id,recurso_id,estado,fecha_emision,fecha_vencimiento,fecha_aprobacion,aprobado_por) VALUES
  (16,id_transporte,veh_iveco,'aprobado','2024-06-01','2026-08-01','2024-06-02','admin'),
  (18,id_transporte,veh_iveco,'aprobado','2026-02-01','2026-08-01','2026-02-02','admin'),
  (20,id_transporte,veh_iveco,'aprobado','2025-12-01','2026-06-01','2025-12-02','admin');

END $$;

-- Verificar cumplimiento
SELECT razon_social, docs_aprobados, docs_pendientes, docs_vencidos, docs_total, porcentaje_cumplimiento
FROM v_cumplimiento_empresa
ORDER BY porcentaje_cumplimiento DESC;
