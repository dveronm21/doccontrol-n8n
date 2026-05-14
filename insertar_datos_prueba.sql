INSERT INTO empresas (razon_social, cuit, estado, email_contacto, telefono) VALUES
('Construcciones Andinas S.A.', '30-71234567-8', 'habilitada', 'admin@construandinas.com', '264-4123456'),
('Logistica del Norte S.R.L.', '30-68901234-5', 'habilitada', 'ops@lognorte.com', '264-4234567'),
('Servicios Tecnicos Cuyanos', '30-55678901-2', 'suspendida', 'info@stcuyanos.com', '264-4345678'),
('Transportes Mendoza S.A.', '30-44567890-1', 'habilitada', 'ops@transmendoza.com', '261-4456789'),
('Agro San Juan Ltda.', '30-33456789-0', 'inhabilitada', 'legal@agrosanjuan.com', '264-4567890');

SELECT id, razon_social, estado FROM empresas;
