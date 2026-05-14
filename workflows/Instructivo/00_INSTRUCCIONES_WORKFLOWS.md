# 🔧 Guía de instalación — Workflows n8n DocControl

## PASO 1 — Crear credencial PostgreSQL en n8n

1. Abrí **https://localhost** (tu n8n)
2. Menú izquierdo → **Credentials** → **+ Add Credential**
3. Buscá **"PostgreSQL"** → seleccionarlo
4. Completá los datos:

| Campo | Valor |
|---|---|
| **Name** | `PostgreSQL n8n` ← exactamente este nombre |
| **Host** | `postgres` |
| **Port** | `5432` |
| **Database** | `n8n` |
| **User** | `n8n_user` |
| **Password** | `Sistema.2025!` |
| **SSL** | Disabled |

5. Clic en **Save** → debe aparecer ✅ verde

---

## PASO 2 — Verificar credencial Telegram

La credencial de Telegram ya la tenés configurada del workflow de alertas de error.
Verificá que se llame exactamente **"Mi Bot Telegram"**.

Si tiene otro nombre:
- Abrí cada workflow importado
- En el nodo "Enviar a Telegram" → cambiá la credencial

---

## PASO 3 — Importar workflows (en orden)

Para cada archivo `wf_XX_*.json`:

1. n8n → **Workflows** → **+** → **Import from file**
2. Seleccioná el archivo
3. Una vez importado → **Activar** el toggle (arriba a la derecha)
4. Repetir para los 5 workflows

**Orden recomendado:**
- `wf_01` — GET Empresas
- `wf_02` — GET Empresa + Documentos
- `wf_03` — GET Vencimientos
- `wf_04` — POST Crear Empresa
- `wf_05` — CRON Alertas Telegram (activar último)

---

## PASO 4 — Verificar endpoints

Una vez activos, probá cada endpoint desde Git Bash:

```bash
# GET todas las empresas
curl http://localhost:5678/webhook/empresas

# GET vencimientos próximos 30 días
curl http://localhost:5678/webhook/vencimientos

# POST crear empresa de prueba
curl -X POST http://localhost:5678/webhook/empresa \
  -H "Content-Type: application/json" \
  -d '{"razon_social":"Empresa Test S.A.","cuit":"30-99999999-9","email_contacto":"test@empresa.com"}'
```

---

## PASO 5 — Insertar datos de prueba

```bash
docker exec -i n8n_postgres psql -U n8n_user -d n8n << 'SQL'

-- Empresas de prueba
INSERT INTO empresas (razon_social, cuit, estado, email_contacto) VALUES
('Construcciones Andinas S.A.', '30-71234567-8', 'habilitada', 'admin@construandinas.com'),
('Logística del Norte S.R.L.', '30-68901234-5', 'habilitada', 'ops@lognorte.com'),
('Servicios Técnicos Cuyanos', '30-55678901-2', 'suspendida', 'info@stcuyanos.com');

-- Ver empresas creadas
SELECT id, razon_social, cuit, estado FROM empresas;
SQL
```

---

## Endpoints disponibles

| Método | URL | Descripción |
|---|---|---|
| GET | `/webhook/empresas` | Lista todas las empresas con % cumplimiento |
| GET | `/webhook/empresa/:id/documentos` | Detalle empresa + todos sus documentos |
| GET | `/webhook/vencimientos` | Docs que vencen en 30 días |
| POST | `/webhook/empresa` | Crear nueva empresa |
| CRON | Automático 8:00 AM | Alerta Telegram + marcar vencidos |

---

## Próximo módulo

Con los endpoints funcionando, conectamos el **frontend React** para que lea datos reales de PostgreSQL en lugar del mock.
