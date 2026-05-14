#!/bin/bash
# ============================================================
# Aplica el schema de Infocontrol en la PostgreSQL del stack
# Ejecutar desde la carpeta C:\Users\DVERON\Desktop\SCRIPTS\N8N
# ============================================================

echo "Aplicando schema en PostgreSQL..."
docker exec -i n8n_postgres psql -U n8n_user -d n8n < infocontrol_schema.sql

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Schema aplicado correctamente"
    echo ""
    echo "Tablas creadas:"
    docker exec n8n_postgres psql -U n8n_user -d n8n -c "\dt"
    echo ""
    echo "Documentos en catálogo:"
    docker exec n8n_postgres psql -U n8n_user -d n8n -c "SELECT id, nombre, aplica_a FROM tipos_documento ORDER BY orden;"
else
    echo "❌ Error al aplicar el schema"
fi
