#!/bin/bash
# ============================================================
# SETUP INICIAL - n8n Stack Completo
# Ejecutar UNA SOLA VEZ antes del primer docker-compose up
# ============================================================

echo "======================================"
echo "  Setup n8n Stack - Inicio"
echo "======================================"

# 1. Crear estructura de directorios
echo "[1/5] Creando estructura de carpetas..."
mkdir -p nginx/ssl
mkdir -p prometheus
mkdir -p grafana/provisioning/datasources
mkdir -p grafana/provisioning/dashboards

# 2. Generar certificados SSL auto-firmados (para uso local)
echo "[2/5] Generando certificados SSL..."
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout nginx/ssl/n8n.key \
  -out nginx/ssl/n8n.crt \
  -subj "/C=AR/ST=Buenos Aires/L=Buenos Aires/O=Local/CN=localhost" \
  2>/dev/null
echo "    Certificados creados en nginx/ssl/"

# 3. Generar clave de encriptación para n8n
echo "[3/5] Generando N8N_ENCRYPTION_KEY..."
ENCRYPTION_KEY=$(openssl rand -hex 16)
echo "    Tu clave: $ENCRYPTION_KEY"
# Reemplazar en .env automáticamente
sed -i "s/reemplazar_con_32_chars_aleatorios/$ENCRYPTION_KEY/" .env
echo "    .env actualizado automáticamente"

# 4. Configurar datasource de Grafana → Prometheus
echo "[4/5] Configurando Grafana datasource..."
cat > grafana/provisioning/datasources/prometheus.yml << 'EOF'
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
    editable: true
EOF

# 5. Detener contenedor docker run anterior si existe
echo "[5/5] Deteniendo instalación anterior de n8n (si existe)..."
docker stop n8n 2>/dev/null && echo "    Contenedor 'n8n' detenido" || echo "    No había contenedor previo"
docker rm n8n 2>/dev/null || true

echo ""
echo "======================================"
echo "  Setup completado!"
echo "======================================"
echo ""
echo "PRÓXIMO PASO - Levantar el stack:"
echo "  docker-compose up -d"
echo ""
echo "ACCESOS:"
echo "  n8n:       https://localhost"
echo "  Grafana:   http://localhost:3000"
echo "  Prometheus: http://localhost:9090"
echo ""
echo "CREDENCIALES (ver .env para cambiarlas):"
echo "  n8n user:     admin"
echo "  Grafana user: admin"
echo ""
echo "IMPORTANTE: Editá el archivo .env antes de hacer up!"
