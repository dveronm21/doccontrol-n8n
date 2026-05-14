import json, urllib.request, urllib.error, subprocess

WORKFLOW_ID = "aF692aoEVLkFjsC2"
API_KEY = "n8n_api_fix_temp_key_67890"

JS_CODE = """const input = $input.first().json;\nconst d = input.data || input;\n\nconst raw = d.archivo_base64 || d.archivo || d.file_base64 || '';\nif (!raw) {\n  return [{\n    json: {\n      ...d,\n      archivo_nombre: d.archivo_nombre || null,\n      archivo_url: null,\n      archivo_size: null,\n      archivo_mime: d.archivo_mime || null,\n      skip_upload: true\n    }\n  }];\n}\n\nlet base64 = raw;\nlet contentType = d.archivo_mime || 'application/octet-stream';\nconst dataUrl = raw.match(/^data:([^;]+);base64,(.*)$/);\nif (dataUrl) {\n  contentType = d.archivo_mime || dataUrl[1];\n  base64 = dataUrl[2];\n}\n\nconst buffer = Buffer.from(base64, 'base64');\nconst archivoNombre = (d.archivo_nombre || 'documento.bin').toString();\n\nconst accessKey = process.env.MINIO_ACCESS_KEY || process.env.MINIO_ROOT_USER || '';\nconst secretKey = process.env.MINIO_SECRET_KEY || process.env.MINIO_ROOT_PASSWORD || '';\nif (!accessKey || !secretKey) throw new Error('MinIO credentials no configuradas');\n\nconst bucket = process.env.MINIO_BUCKET || 'doccontrol-docs';\nconst region = process.env.MINIO_REGION || 'us-east-1';\nconst host = process.env.MINIO_HOST || 'doccontrol_minio';\nconst port = process.env.MINIO_PORT || '9000';\nconst hostHeader = `${host}:${port}`;\nconst endpoint = `http://${hostHeader}`;\n\nfunction hmac(key, data){ return require('crypto').createHmac('sha256', key).update(data).digest(); }\nfunction hmacHex(key, data){ return require('crypto').createHmac('sha256', key).update(data).digest('hex'); }\nfunction sha256hex(data){ return require('crypto').createHash('sha256').update(data).digest('hex'); }\nfunction getKey(key, dateStamp, region, service){\n  const kDate = hmac('AWS4' + key, dateStamp);\n  const kRegion = hmac(kDate, region);\n  const kService = hmac(kRegion, service);\n  return hmac(kService, 'aws4_request');\n}\nfunction encodePath(p){ return p.split('/').map(encodeURIComponent).join('/'); }\n\nconst safeName = archivoNombre.replace(/[^A-Za-z0-9._-]+/g,'_');\nconst now = new Date();\nconst amzDate = now.toISOString().replace(/[:-]|\\.\\d{3}/g, '');\nconst dateStamp = amzDate.slice(0, 8);\nconst key = `${d.empresa_id}/${dateStamp}/${Date.now()}_${safeName}`;\n\nconst canonicalUri = `/${bucket}/${encodePath(key)}`;\nconst signedHeaders = 'host;x-amz-content-sha256;x-amz-date';\nconst payloadHash = sha256hex(buffer);\nconst canonicalHeaders = `host:${hostHeader}\\n` + `x-amz-content-sha256:${payloadHash}\\n` + `x-amz-date:${amzDate}\\n`;\nconst canonicalRequest = `PUT\\n${canonicalUri}\\n\\n${canonicalHeaders}\\n${signedHeaders}\\n${payloadHash}`;\nconst algorithm = 'AWS4-HMAC-SHA256';\nconst credentialScope = `${dateStamp}/${region}/s3/aws4_request`;\nconst stringToSign = `${algorithm}\\n${amzDate}\\n${credentialScope}\\n${sha256hex(canonicalRequest)}`;\nconst signingKey = getKey(secretKey, dateStamp, region, 's3');\nconst signature = hmacHex(signingKey, stringToSign);\nconst authorization = `${algorithm} Credential=${accessKey}/${credentialScope}, SignedHeaders=${signedHeaders}, Signature=${signature}`;\n\nreturn [{\n  json: {\n    ...d,\n    archivo_nombre: archivoNombre,\n    archivo_url: `/minio/${bucket}/${key}`,\n    archivo_size: buffer.length,\n    archivo_mime: contentType,\n    minio_endpoint: `${endpoint}/${bucket}/${key}`,\n    minio_headers: {\n      authorization,\n      'x-amz-date': amzDate,\n      'x-amz-content-sha256': payloadHash\n    },\n    skip_upload: false\n  },\n  binary: {\n    data: {\n      data: buffer.toString('base64'),\n      mimeType: contentType,\n      fileName: archivoNombre\n    }\n  }\n}];"""


def run_psql(sql):
    result = subprocess.run(
        ["docker", "exec", "n8n_postgres", "psql", "-U", "n8n_user", "-d", "n8n", "-t", "-A", "-c", sql],
        capture_output=True, text=True
    )
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or "psql error")
    return result.stdout.strip()


def api_req(path, data=None, method="GET"):
    req = urllib.request.Request(
        f"http://localhost:5678/api/v1{path}",
        data=json.dumps(data).encode() if data is not None else None,
        method=method,
        headers={"X-N8N-API-KEY": API_KEY, "Content-Type": "application/json"}
    )
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        body = e.read().decode(errors="ignore")
        raise RuntimeError(f"HTTP {e.code}: {body}") from None


def find_node(nodes, name):
    for n in nodes:
        if n.get("name") == name:
            return n
    return None


def main():
    user_id = run_psql('SELECT id FROM public."user" ORDER BY "createdAt" LIMIT 1;')
    if not user_id:
        raise RuntimeError("No se encontro usuario en n8n")

    run_psql(
        "INSERT INTO user_api_keys (id,\"userId\",label,\"apiKey\",\"createdAt\",\"updatedAt\") "
        f"VALUES ('fix-key-8','{user_id}','temp','{API_KEY}',NOW(),NOW()) "
        "ON CONFLICT (id) DO UPDATE SET \"userId\"=EXCLUDED.\"userId\", \"apiKey\"=EXCLUDED.\"apiKey\", \"updatedAt\"=NOW();"
    )

    try:
        wf = api_req(f"/workflows/{WORKFLOW_ID}")
        nodes = wf.get("nodes", [])
        conns = wf.get("connections", {})

        code_node = find_node(nodes, "Preparar upload MinIO")
        if code_node is None:
            nodes.append({
                "parameters": {"jsCode": JS_CODE},
                "name": "Preparar upload MinIO",
                "type": "n8n-nodes-base.code",
                "typeVersion": 2,
                "position": [720, 300]
            })
        else:
            code_node.setdefault("parameters", {})["jsCode"] = JS_CODE

        if find_node(nodes, "¿Tiene archivo?") is None:
            nodes.append({
                "parameters": {
                    "conditions": {
                        "options": {
                            "caseSensitive": True,
                            "leftValue": "",
                            "typeValidation": "strict"
                        },
                        "conditions": [
                            {
                                "leftValue": "={{ $json.skip_upload }}",
                                "rightValue": True,
                                "operator": {"type": "boolean", "operation": "equals"}
                            }
                        ],
                        "combinator": "and"
                    }
                },
                "name": "¿Tiene archivo?",
                "type": "n8n-nodes-base.if",
                "typeVersion": 2,
                "position": [830, 300]
            })

        http_node = find_node(nodes, "MinIO — Subir archivo")
        if http_node is None:
            nodes.append({
                "parameters": {
                    "method": "PUT",
                    "url": "={{ $json.minio_endpoint }}",
                    "sendHeaders": True,
                    "headerParameters": {
                        "parameters": [
                            {"name": "Authorization", "value": "={{ $json.minio_headers.authorization }}"},
                            {"name": "x-amz-date", "value": "={{ $json.minio_headers['x-amz-date'] }}"},
                            {"name": "x-amz-content-sha256", "value": "={{ $json.minio_headers['x-amz-content-sha256'] }}"},
                            {"name": "Content-Type", "value": "={{ $json.archivo_mime }}"}
                        ]
                    },
                    "sendBinaryData": True,
                    "binaryPropertyName": "data",
                    "responseFormat": "string",
                    "options": {}
                },
                "name": "MinIO — Subir archivo",
                "type": "n8n-nodes-base.httpRequest",
                "typeVersion": 4,
                "position": [1040, 300]
            })

        pg = find_node(nodes, "PostgreSQL - Insertar documento")
        if not pg:
            raise RuntimeError("No se encontro nodo PostgreSQL - Insertar documento")

        pg["parameters"]["query"] = (
            "INSERT INTO documentos (tipo_documento_id, empresa_id, recurso_id, estado, fecha_emision, fecha_vencimiento, archivo_nombre, archivo_url, archivo_size, archivo_mime, notas) "
            "VALUES ("
            "{{ $('Preparar upload MinIO').item.json.tipo_documento_id }}, "
            "'{{ $('Preparar upload MinIO').item.json.empresa_id }}', "
            "{{ $('Preparar upload MinIO').item.json.recurso_id ? `'${$('Preparar upload MinIO').item.json.recurso_id}'` : 'NULL' }}, "
            "'presentado', "
            "{{ $('Preparar upload MinIO').item.json.fecha_emision ? `'${$('Preparar upload MinIO').item.json.fecha_emision}'` : 'NULL' }}, "
            "{{ $('Preparar upload MinIO').item.json.fecha_vencimiento ? `'${$('Preparar upload MinIO').item.json.fecha_vencimiento}'` : 'NULL' }}, "
            "{{ $('Preparar upload MinIO').item.json.archivo_nombre ? `'${$('Preparar upload MinIO').item.json.archivo_nombre}'` : 'NULL' }}, "
            "{{ $('Preparar upload MinIO').item.json.archivo_url ? `'${$('Preparar upload MinIO').item.json.archivo_url}'` : 'NULL' }}, "
            "{{ ($('Preparar upload MinIO').item.json.archivo_size !== null && $('Preparar upload MinIO').item.json.archivo_size !== undefined) ? $('Preparar upload MinIO').item.json.archivo_size : 'NULL' }}, "
            "{{ $('Preparar upload MinIO').item.json.archivo_mime ? `'${$('Preparar upload MinIO').item.json.archivo_mime}'` : 'NULL' }}, "
            "{{ $('Preparar upload MinIO').item.json.notas ? `'${$('Preparar upload MinIO').item.json.notas}'` : 'NULL' }}"
            ") RETURNING id, tipo_documento_id, empresa_id, estado, fecha_vencimiento, archivo_url, archivo_mime, archivo_size, created_at"
        )

        conns.setdefault("¿Válido?", {}).setdefault("main", [[], []])
        conns["¿Válido?"]["main"][0] = [{"node": "Preparar upload MinIO", "type": "main", "index": 0}]
        conns["Preparar upload MinIO"] = {"main": [[{"node": "¿Tiene archivo?", "type": "main", "index": 0}]]}
        conns["¿Tiene archivo?"] = {
            "main": [
                [{"node": "PostgreSQL - Insertar documento", "type": "main", "index": 0}],
                [{"node": "MinIO — Subir archivo", "type": "main", "index": 0}]
            ]
        }
        conns["MinIO — Subir archivo"] = {"main": [[{"node": "PostgreSQL - Insertar documento", "type": "main", "index": 0}]]}

        payload = {
            "name": wf.get("name"),
            "nodes": nodes,
            "connections": conns,
            "settings": {"executionOrder": "v1"}
        }
        result = api_req(f"/workflows/{WORKFLOW_ID}", payload, "PUT")
        print("Updated:", result.get("name", "(sin nombre)"))
    finally:
        run_psql("DELETE FROM user_api_keys WHERE id='fix-key-8';")


if __name__ == "__main__":
    main()
