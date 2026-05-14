# DocControl — Guia de Puesta en Produccion

## NUEVO — Sistema de usuarios, roles y login

El frontend ahora incluye:
- **Pantalla de login** con autenticacion por email/password
- **Roles**: Admin / Auditor / Visualizador / Empresa
- **Perfil de usuario**: cambio de nombre, password y preferencias
- **Permisos por rol**: los botones de accion se ocultan segun el rol
- **Fix AFIP**: URL del webhook corregida (`/webhook/afip/:cuit`)

### Cuentas demo (precargadas en localStorage al abrir el HTML)
| Email | Password | Rol |
|---|---|---|
| admin@doccontrol.com | admin2025 | Admin — acceso total |
| auditor@doccontrol.com | auditor2025 | Auditor — aprueba/rechaza docs |
| vista@doccontrol.com | vista2025 | Visualizador — solo lectura |

> Los usuarios se guardan en **localStorage** del navegador para uso standalone.
> Para produccion real, importar `wf_11_API_-_Usuarios_CRUD.json` y aplicar `04_schema_usuarios.sql`.

---

## PASO 0 — Aplicar schema de usuarios (opcional para produccion)

```bash
docker exec -i n8n_postgres psql -U n8n_user -d n8n < 04_schema_usuarios.sql
```

Luego importar `wf_11_API_-_Usuarios_CRUD.json` en n8n para habilitar los endpoints:
- `GET  /webhook/usuarios` — listar usuarios
- `POST /webhook/usuario`  — crear usuario
- `PUT  /webhook/usuario/:id` — editar usuario
- `POST /webhook/login`    — autenticacion (alternativa al localStorage)

---

## PASO 1 — Aplicar datos de prueba en PostgreSQL

```bash
cd ~/Desktop/SCRIPTS/N8N
docker exec -i n8n_postgres psql -U n8n_user -d n8n < 02_schema_recursos.sql
docker exec -i n8n_postgres psql -U n8n_user -d n8n < 03_schema_documentos_seed.sql
```

Verifica el resultado esperado:
| Empresa | Cumplimiento |
|---|---|
| Logística del Norte | ~100% |
| Transportes Mendoza | ~85% |
| Construcciones Andinas | ~75% |
| Servicios Técnicos Cuyanos | ~30% |

---

## PASO 2 — Importar workflows nuevos en n8n

Importar en orden (uno por uno → Publish cada uno):

| Archivo | Funcion |
|---|---|
| `wf_06_API_-_GET_Recursos_por_Empresa.json` | GET /empresa/:id/recursos |
| `wf_07_API_-_POST_Crear_Recurso.json` | POST /recurso |
| `wf_08_API_-_POST_Registrar_Documento.json` | POST /documento |
| `wf_09_API_-_GET_Validar_AFIP_por_CUIT.json` | GET /afip/:cuit |
| `wf_10_CRON_Backup_PostgreSQL_Diario.json` | Backup 2AM + Telegram |
| `wf_11_API_-_Usuarios_CRUD.json` | GET/POST/PUT /usuario + POST /login |

---

## PASO 3 — Desplegar el frontend

Copiá `doccontrol_frontend.html` a la carpeta N8N y servilo con Nginx:

**Opción A — Nginx Docker (recomendado):**

Agregá en tu `docker-compose.yml`:
```yaml
  doccontrol_web:
    image: nginx:alpine
    container_name: doccontrol_web
    ports:
      - "8080:80"
    volumes:
      - ./doccontrol_frontend.html:/usr/share/nginx/html/index.html:ro
    restart: unless-stopped
```

Luego:
```bash
docker-compose up -d doccontrol_web
```

Accedé en: **http://localhost:8080**

**Opción B — Abrir directo en navegador (más simple):**
Solo abrí el archivo `doccontrol_frontend.html` en Chrome/Edge.
(funciona para uso local sin servidor)

---

## PASO 4 — Verificar todos los endpoints

```bash
# Empresas con cumplimiento
curl -s http://localhost:5678/webhook/empresas | python -m json.tool

# Recursos de una empresa (reemplazar ID)
curl -s http://localhost:5678/webhook/empresa/ID_AQUI/recursos | python -m json.tool

# Vencimientos próximos
curl -s http://localhost:5678/webhook/vencimientos | python -m json.tool

# Validar CUIT en AFIP
curl -s http://localhost:5678/webhook/afip/30-71234567-8 | python -m json.tool

# Crear empresa
curl -X POST http://localhost:5678/webhook/empresa \
  -H "Content-Type: application/json" \
  -d '{"razon_social":"Test S.A.","cuit":"30-11111111-1"}'

# Registrar documento
curl -X POST http://localhost:5678/webhook/documento \
  -H "Content-Type: application/json" \
  -d '{"tipo_documento_id":1,"empresa_id":"ID_EMPRESA_AQUI","fecha_vencimiento":"2026-04-30"}'
```

---

## Stack completo en producción

```
[Chrome/Edge]
     ↓ http://localhost:8080
[Nginx Docker — doccontrol_frontend.html]
     ↓ fetch API
[n8n Webhooks :5678]
  ├─ GET  /empresas              → cumplimiento calculado en SQL
  ├─ GET  /empresa/:id/documentos → docs agrupados
  ├─ GET  /empresa/:id/recursos  → empleados/vehículos/socios
  ├─ GET  /vencimientos          → próximos 30 días
  ├─ GET  /afip/:cuit            → validación en tiempo real
  ├─ POST /empresa               → crear empresa (validado)
  ├─ POST /recurso               → crear empleado/vehículo/socio
  └─ POST /documento             → registrar doc + historial
     ↓
[PostgreSQL :5432]
  ├─ empresas
  ├─ recursos (empleados/vehículos/socios)
  ├─ tipos_documento (24 tipos)
  ├─ documentos (con historial completo)
  ├─ historial_documentos
  └─ alertas_vencimiento

CRON Automático (n8n):
  ├─ 08:00 AM → Alertas Telegram de vencimientos
  └─ 02:00 AM → Backup PostgreSQL → Telegram confirmación
```

---

## Endpoints disponibles — Resumen final

| Método | Endpoint | Descripción |
|---|---|---|
| GET | `/webhook/empresas` | Lista + % cumplimiento |
| GET | `/webhook/empresa/:id/documentos` | Detalle empresa |
| GET | `/webhook/empresa/:id/recursos` | Empleados/vehículos/socios |
| GET | `/webhook/vencimientos` | Próximos 30 días |
| GET | `/webhook/afip/:cuit` | Validación AFIP live |
| POST | `/webhook/empresa` | Crear empresa |
| POST | `/webhook/recurso` | Crear recurso |
| POST | `/webhook/documento` | Registrar documento |
| CRON | 8:00 AM | Alertas Telegram |
| CRON | 2:00 AM | Backup PostgreSQL |
