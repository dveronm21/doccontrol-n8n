import json, subprocess, uuid

MINIO_CODE = r"""const crypto = require('crypto');
const b = $('Validar documento').first().json.data;
const BUCKET = process.env.MINIO_BUCKET   || 'doccontrol-docs';
const ACCESS = process.env.MINIO_ACCESS_KEY || 'doccontrol';
const SECRET = process.env.MINIO_SECRET_KEY || 'DocControl2026!';
const HOST   = process.env.MINIO_HOST     || 'doccontrol_minio';
const PORT   = process.env.MINIO_PORT     || '9000';
const REGION = process.env.MINIO_REGION   || 'us-east-1';

const rawB64 = b.contenido_base64 || '';
if (!rawB64) return [{ json: { ...b, skip_upload: true, archivo_url: null, archivo_size: 0 } }];

const fileBuffer = Buffer.from(rawB64, 'base64');
const safeName = (b.nombre_archivo || 'doc').replace(/[^a-zA-Z0-9._-]/g,'_');
const key = `${b.empresa_id}/${Date.now()}_${safeName}`;
const mime = b.tipo_mime || 'application/octet-stream';

const now = new Date();
const pad = n => n.toString().padStart(2,'0');
const amzDate = now.getUTCFullYear()
  + pad(now.getUTCMonth()+1) + pad(now.getUTCDate())
  + 'T' + pad(now.getUTCHours()) + pad(now.getUTCMinutes()) + pad(now.getUTCSeconds()) + 'Z';
const dateStamp = amzDate.slice(0,8);

const payloadHash = crypto.createHash('sha256').update(fileBuffer).digest('hex');
const canonHeaders = `content-type:${mime}\nhost:${HOST}:${PORT}\nx-amz-content-sha256:${payloadHash}\nx-amz-date:${amzDate}\n`;
const signedHeaders = 'content-type;host;x-amz-content-sha256;x-amz-date';
const canonReq = `PUT\n/${BUCKET}/${key}\n\n${canonHeaders}\n${signedHeaders}\n${payloadHash}`;
const credScope = `${dateStamp}/${REGION}/s3/aws4_request`;
const sts = `AWS4-HMAC-SHA256\n${amzDate}\n${credScope}\n` + crypto.createHash('sha256').update(canonReq).digest('hex');
const hmac = (k,d) => crypto.createHmac('sha256', k).update(d).digest();
const sigKey = hmac(hmac(hmac(hmac('AWS4'+SECRET, dateStamp), REGION), 's3'), 'aws4_request');
const sig = crypto.createHmac('sha256', sigKey).update(sts).digest('hex');
const auth = `AWS4-HMAC-SHA256 Credential=${ACCESS}/${credScope}, SignedHeaders=${signedHeaders}, Signature=${sig}`;
const url = `http://${HOST}:${PORT}/${BUCKET}/${key}`;

return [{
  json: {
    tipo_documento_id: b.tipo_documento_id,
    empresa_id: b.empresa_id,
    recurso_id: b.recurso_id || null,
    fecha_emision: b.fecha_emision || null,
    fecha_vencimiento: b.fecha_vencimiento || null,
    notas: b.notas || null,
    archivo_nombre: b.nombre_archivo,
    archivo_url: url,
    archivo_size: fileBuffer.length,
    archivo_mime: mime,
    skip_upload: false,
    minio_endpoint: url,
    minio_headers: { authorization: auth, 'x-amz-date': amzDate, 'x-amz-content-sha256': payloadHash }
  },
  binary: { data: { data: fileBuffer, mimeType: mime, fileName: b.nombre_archivo || 'documento' } }
}];"""

NEW_ID = "wf08RegistrarDoc"
VER_ID = str(uuid.uuid4())

nodes = [
  {"parameters":{"httpMethod":"POST","path":"documento","responseMode":"responseNode","options":{}},"name":"Webhook POST /documento","type":"n8n-nodes-base.webhook","typeVersion":2,"position":[-992,272],"webhookId":"documento-registrar","id":"wh-doc-01"},
  {"parameters":{"jsCode":"const b = $input.first().json.body;\nconst errors = [];\nif (!b.tipo_documento_id) errors.push('tipo_documento_id requerido');\nif (!b.empresa_id) errors.push('empresa_id requerido');\nif (errors.length > 0) return [{ json: { valid: false, errors } }];\nreturn [{ json: { valid: true, data: b } }];"},"name":"Validar documento","type":"n8n-nodes-base.code","typeVersion":2,"position":[-780,272],"id":"code-val-01"},
  {"parameters":{"conditions":{"conditions":[{"leftValue":"={{ $json.valid }}","rightValue":True,"operator":{"type":"boolean","operation":"equals"}}],"combinator":"and","options":{}}},"name":"Valido?","type":"n8n-nodes-base.if","typeVersion":2,"position":[-580,272],"id":"if-val-01"},
  {"parameters":{"respondWith":"json","responseBody":"={{ JSON.stringify({ success: false, errors: $('Validar documento').item.json.errors }) }}","options":{"responseCode":400,"responseHeaders":{"entries":[{"name":"Access-Control-Allow-Origin","value":"*"}]}}},"name":"Responder 400","type":"n8n-nodes-base.respondToWebhook","typeVersion":1,"position":[-580,480],"id":"resp-400-01"},
  {"parameters":{"jsCode":MINIO_CODE},"name":"Preparar upload MinIO","type":"n8n-nodes-base.code","typeVersion":2,"position":[-336,272],"id":"code-minio-01"},
  {"parameters":{"conditions":{"conditions":[{"leftValue":"={{ $json.skip_upload }}","rightValue":True,"operator":{"type":"boolean","operation":"equals"}}],"combinator":"and","options":{}}},"name":"Tiene archivo?","type":"n8n-nodes-base.if","typeVersion":2,"position":[-112,272],"id":"if-arch-01"},
  {"parameters":{"method":"PUT","url":"={{ $json.minio_endpoint }}","sendHeaders":True,"headerParameters":{"parameters":[{"name":"Authorization","value":"={{ $json.minio_headers.authorization }}"},{"name":"x-amz-date","value":"={{ $json.minio_headers['x-amz-date'] }}"},{"name":"x-amz-content-sha256","value":"={{ $json.minio_headers['x-amz-content-sha256'] }}"},{"name":"Content-Type","value":"={{ $json.archivo_mime }}"}]},"sendBinaryData":True,"binaryPropertyName":"data","responseFormat":"string","options":{}},"name":"MinIO Subir archivo","type":"n8n-nodes-base.httpRequest","typeVersion":4,"position":[100,160],"id":"http-minio-01","continueOnFail":True},
  {"parameters":{"operation":"executeQuery","query":"INSERT INTO documentos (tipo_documento_id, empresa_id, recurso_id, estado, fecha_emision, fecha_vencimiento, archivo_nombre, archivo_url, archivo_size, archivo_mime, notas) VALUES ({{ $('Preparar upload MinIO').item.json.tipo_documento_id }}, '{{ $('Preparar upload MinIO').item.json.empresa_id }}', {{ $('Preparar upload MinIO').item.json.recurso_id ? `'${$('Preparar upload MinIO').item.json.recurso_id}'` : 'NULL' }}, 'presentado', {{ $('Preparar upload MinIO').item.json.fecha_emision ? `'${$('Preparar upload MinIO').item.json.fecha_emision}'` : 'NULL' }}, {{ $('Preparar upload MinIO').item.json.fecha_vencimiento ? `'${$('Preparar upload MinIO').item.json.fecha_vencimiento}'` : 'NULL' }}, {{ $('Preparar upload MinIO').item.json.archivo_nombre ? `'${$('Preparar upload MinIO').item.json.archivo_nombre}'` : 'NULL' }}, {{ $('Preparar upload MinIO').item.json.archivo_url ? `'${$('Preparar upload MinIO').item.json.archivo_url}'` : 'NULL' }}, {{ $('Preparar upload MinIO').item.json.archivo_size || 0 }}, {{ $('Preparar upload MinIO').item.json.archivo_mime ? `'${$('Preparar upload MinIO').item.json.archivo_mime}'` : 'NULL' }}, {{ $('Preparar upload MinIO').item.json.notas ? `'${$('Preparar upload MinIO').item.json.notas}'` : 'NULL' }}) RETURNING id, tipo_documento_id, empresa_id, estado, fecha_vencimiento, archivo_url, archivo_mime, archivo_size, created_at","options":{}},"name":"PostgreSQL - Insertar documento","type":"n8n-nodes-base.postgres","typeVersion":2,"position":[320,272],"id":"pg-insert-01","credentials":{"postgres":{"id":"jU23dQDvog8hgIN5","name":"Postgres account"}}},
  {"parameters":{"operation":"executeQuery","query":"INSERT INTO historial_documentos (documento_id, estado_anterior, estado_nuevo, usuario, comentario) VALUES ('{{ $json.id }}', NULL, 'presentado', 'sistema', 'Documento registrado via API')","options":{}},"name":"PostgreSQL - Historial","type":"n8n-nodes-base.postgres","typeVersion":2,"position":[540,272],"id":"pg-hist-01","credentials":{"postgres":{"id":"jU23dQDvog8hgIN5","name":"Postgres account"}}},
  {"parameters":{"respondWith":"json","responseBody":"={{ JSON.stringify({ success: true, message: 'Documento registrado', data: $('PostgreSQL - Insertar documento').item.json }) }}","options":{"responseCode":201,"responseHeaders":{"entries":[{"name":"Access-Control-Allow-Origin","value":"*"}]}}},"name":"Responder 201","type":"n8n-nodes-base.respondToWebhook","typeVersion":1,"position":[760,272],"id":"resp-201-01"}
]

connections = {
  "Webhook POST /documento":{"main":[[{"node":"Validar documento","type":"main","index":0}]]},
  "Validar documento":{"main":[[{"node":"Valido?","type":"main","index":0}]]},
  "Valido?":{"main":[[{"node":"Preparar upload MinIO","type":"main","index":0}],[{"node":"Responder 400","type":"main","index":0}]]},
  "Preparar upload MinIO":{"main":[[{"node":"Tiene archivo?","type":"main","index":0}]]},
  "Tiene archivo?":{"main":[[{"node":"PostgreSQL - Insertar documento","type":"main","index":0}],[{"node":"MinIO Subir archivo","type":"main","index":0}]]},
  "MinIO Subir archivo":{"main":[[{"node":"PostgreSQL - Insertar documento","type":"main","index":0}]]},
  "PostgreSQL - Insertar documento":{"main":[[{"node":"PostgreSQL - Historial","type":"main","index":0}]]},
  "PostgreSQL - Historial":{"main":[[{"node":"Responder 201","type":"main","index":0}]]}
}

nodes_s   = json.dumps(nodes).replace("'","''")
conn_s    = json.dumps(connections).replace("'","''")
settings  = '{"executionOrder":"v1"}'

sql = f"""
-- Step 1: Delete old WF08 (cascades to webhook_entity, shared_workflow, workflow_history)
DELETE FROM workflow_entity WHERE id='aF692aoEVLkFjsC2';

-- Step 2: Insert workflow_entity WITHOUT activeVersionId first (circular FK)
INSERT INTO workflow_entity (id, name, active, nodes, connections, settings, "versionId", "activeVersionId", "createdAt", "updatedAt", "triggerCount", "versionCounter")
VALUES (
  '{NEW_ID}',
  'API - POST Registrar Documento',
  true,
  '{nodes_s}',
  '{conn_s}',
  '{settings}',
  '{VER_ID}',
  NULL,
  NOW(), NOW(), 0, 1
);

-- Step 3: Insert workflow_history
INSERT INTO workflow_history ("versionId", "workflowId", authors, nodes, connections, name, autosaved)
VALUES ('{VER_ID}', '{NEW_ID}', 'sistema', '{nodes_s}', '{conn_s}', 'API - POST Registrar Documento', false);

-- Step 4: Set activeVersionId now that history entry exists
UPDATE workflow_entity SET "activeVersionId" = '{VER_ID}' WHERE id = '{NEW_ID}';

-- Step 5: Share with personal project (where credential lives)
INSERT INTO shared_workflow ("workflowId", "projectId", role)
VALUES ('{NEW_ID}', 'Qzs18sQCpSX0wINK', 'workflow:owner');

-- Step 6: Register webhook
INSERT INTO webhook_entity ("webhookPath", method, node, "webhookId", "workflowId")
VALUES ('documento', 'POST', 'Webhook POST /documento', 'documento-registrar', '{NEW_ID}')
ON CONFLICT ("webhookPath", method) DO UPDATE SET "workflowId"='{NEW_ID}', node='Webhook POST /documento';
"""

r = subprocess.run(
    ['docker','exec','-i','n8n_postgres','psql','-U','n8n_user','-d','n8n'],
    input=sql, capture_output=True, text=True
)
if 'ERROR' in r.stderr:
    print("ERROR:", r.stderr[:600])
else:
    print("WF08 recreado OK. New ID:", NEW_ID, "| VersionID:", VER_ID)
    print(r.stdout.strip())
