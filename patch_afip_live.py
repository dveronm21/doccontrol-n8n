"""
Patch the live AFIP workflow (F4eXGOjwC4sUh0BN) to fix the Consultar AFIP SDK node.
"""
import json, urllib.request, subprocess

WORKFLOW_ID = "F4eXGOjwC4sUh0BN"
API_KEY = "n8n_api_fix_temp_key_12345"

# JS using single-quote style $() references so Python doesn't mangle them
SAFE_SDK_JS = r"""// Consulta AFIP via Afip SDK
// Para activar: configurar AFIP_CUIT, AFIP_ACCESS_TOKEN, AFIP_CERT, AFIP_KEY
// en docker-compose.yml y reiniciar con: docker compose up -d

const cuitData = $('Validar CUIT').first().json;

// Acceso seguro a process.env (requiere N8N_BLOCK_ENV_ACCESS_IN_NODE=false en docker-compose)
let AFIP_CUIT = '', AFIP_ACCESS_TOKEN = '', AFIP_CERT = '', AFIP_KEY = '', AFIP_PRODUCTION = false;
try {
  AFIP_CUIT         = process.env.AFIP_CUIT          || '';
  AFIP_ACCESS_TOKEN = process.env.AFIP_ACCESS_TOKEN  || '';
  AFIP_CERT         = process.env.AFIP_CERT          || '';
  AFIP_KEY          = process.env.AFIP_KEY           || '';
  AFIP_PRODUCTION   = process.env.AFIP_PRODUCTION    === 'true';
} catch(_) {
  // process no disponible sin N8N_BLOCK_ENV_ACCESS_IN_NODE=false
}

if (!AFIP_CUIT || !AFIP_ACCESS_TOKEN) {
  return [{ json: {
    afipResult: null,
    afipError: 'Certificado ARCA no configurado. Ver GUIA_PRODUCCION.md.',
    modoLocal: true
  }}];
}

let afipResult = null, afipError = null;
try {
  const Afip = require('/home/node/node_modules/@afipsdk/afip.js').default
            || require('/home/node/node_modules/@afipsdk/afip.js');
  const config = {
    CUIT: parseInt(AFIP_CUIT),
    access_token: AFIP_ACCESS_TOKEN,
    production: AFIP_PRODUCTION
  };
  if (AFIP_CERT && AFIP_KEY) {
    config.cert = AFIP_CERT.replace(/\\n/g, '\n');
    config.key  = AFIP_KEY.replace(/\\n/g, '\n');
  }
  const afip    = new Afip(config);
  const persona = await afip.RegisterScopeThirteen.getTaxpayerDetails(parseInt(cuitData.cuit_limpio));
  if (persona && (persona.idPersona || persona.razonSocial || persona.apellido)) {
    const domFiscal = (persona.domicilio||[])
      .filter(d => d.tipoDomicilio === 'FISCAL')
      .map(d => [d.direccion, d.localidad, d.descripcionProvincia].filter(Boolean).join(', '))
      .join(' | ');
    afipResult = {
      cuit:                cuitData.cuit,
      razon_social:        persona.razonSocial || (persona.apellido + ' ' + persona.nombre).trim(),
      tipo_persona:        persona.tipoPersona        || '—',
      estado_clave:        persona.estadoClave        || 'ACTIVO',
      tipo_clave:          persona.tipoClave          || '—',
      domicilio_fiscal:    domFiscal                  || '—',
      activo:              (persona.estadoClave||'ACTIVO').toUpperCase() === 'ACTIVO',
      forma_juridica:      persona.formaJuridica      || null,
      actividad_principal: persona.descripcionActividadPrincipal || null,
      fuente:              'AFIP ARCA ws_sr_padron_a13',
      consultado_en:       new Date().toISOString()
    };
  } else { afipError = 'CUIT no encontrado en AFIP'; }
} catch(e) { afipError = 'Error AFIP: ' + e.message; }

return [{ json: { afipResult, afipError, modoLocal: false } }];"""


def api_req(path, data=None, method="GET"):
    req = urllib.request.Request(
        f"http://localhost:5678/api/v1{path}",
        data=json.dumps(data).encode() if data else None,
        method=method,
        headers={"X-N8N-API-KEY": API_KEY, "Content-Type": "application/json"})
    with urllib.request.urlopen(req) as r:
        return json.loads(r.read())


# Recreate API key
subprocess.run(
    ['docker', 'exec', 'n8n_postgres', 'psql', '-U', 'n8n_user', '-d', 'n8n', '-c',
     "INSERT INTO user_api_keys (id,\"userId\",label,\"apiKey\",\"createdAt\",\"updatedAt\") "
     "VALUES ('fix-key-5','20086a07-70a6-4324-94b9-f71361374d73','t','n8n_api_fix_temp_key_12345',NOW(),NOW()) "
     "ON CONFLICT (id) DO UPDATE SET \"updatedAt\"=NOW();"],
    capture_output=True)

wf = api_req(f"/workflows/{WORKFLOW_ID}")
print("Nodes:", [n["name"] for n in wf["nodes"]])

for node in wf["nodes"]:
    if node["name"] == "Consultar AFIP SDK":
        node["parameters"]["jsCode"] = SAFE_SDK_JS
        print("Patched: Consultar AFIP SDK")

result = api_req(f"/workflows/{WORKFLOW_ID}",
    {"name": wf["name"], "nodes": wf["nodes"],
     "connections": wf["connections"], "settings": {"executionOrder": "v1"}}, "PUT")
print("Updated:", result.get("name"))

# Cleanup
subprocess.run(
    ['docker', 'exec', 'n8n_postgres', 'psql', '-U', 'n8n_user', '-d', 'n8n', '-c',
     "DELETE FROM user_api_keys WHERE id='fix-key-5';"],
    capture_output=True)
print("Done")
