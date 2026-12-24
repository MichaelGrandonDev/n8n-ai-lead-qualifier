# Sistema Automatizado de Calificación de Leads con IA, CRM y Seguimiento

Flujo de **n8n** que recibe cada consulta entrante, la valida, la califica con IA, la guarda en un CRM en Google Sheets y responde al lead en segundos. Los leads con más intención generan una alerta inmediata al equipo comercial.

> **El problema:** cuando un negocio tarda horas en responder una consulta, el lead suele terminar con quien contestó primero. En clínicas, consultorios, centros terapéuticos, agencias y pymes de servicios, muchas consultas llegan por formulario, Instagram o WhatsApp y quedan sin respuesta hasta el día siguiente. Este flujo responde al instante, ordena los leads por prioridad y deja todo registrado.

---

## Arquitectura

```mermaid
flowchart LR
    A[Formulario / Landing / Anuncio] -->|POST /lead-intake| B[Webhook — Nuevo Lead]
    B --> C[Validar y Normalizar Lead<br/>JavaScript]
    C --> D{¿Lead válido?}
    D -- No --> E[Responder 400<br/>Datos inválidos]
    D -- Sí --> F[Calificar Lead con IA<br/>OpenAI gpt-4o-mini · JSON]
    F --> G[Parsear Scoring IA<br/>JavaScript + fallback]
    G --> H[(Google Sheets<br/>CRM de leads)]
    H --> I{¿Score ≥ 70?}
    I -- Sí · caliente --> J[Alerta inmediata<br/>Slack]
    J --> K[Email VIP<br/>con link de agenda]
    I -- No · tibio / frío --> L[Email de nurturing<br/>personalizado]
    K --> M[Responder 200<br/>Lead procesado]
    L --> M
    N[Error Trigger] --> O[Formatear alerta<br/>JavaScript] --> P[Slack · canal de errores]
```

## Qué hace, paso a paso

1. **Recibe el lead.** Un Webhook `POST /lead-intake` recibe el JSON del formulario.
2. **Valida y normaliza (JavaScript).** Limpia espacios, pasa el email a minúsculas, normaliza el teléfono (agrega prefijo de país si falta), completa campos vacíos y marca `isValid`.
3. **Rechaza datos inválidos.** Si falta el nombre, el email es inválido o el teléfono está incompleto, responde **HTTP 400** con la lista de errores.
4. **Califica con IA.** Llama a OpenAI (`gpt-4o-mini`) pidiendo una respuesta en **JSON estructurado**: `score` (0–100), `priority`, `intent`, `summary` y `recommended_reply`.
5. **Parsea sin romperse (JavaScript).** Lee la respuesta con `try/catch`. Si la IA devuelve algo mal formado o la API falla, aplica un fallback (score 50, revisión manual) y el flujo sigue.
6. **Guarda en el CRM.** Agrega una fila en Google Sheets con fecha, datos de contacto, score, prioridad, resumen y estado.
7. **Enruta por prioridad.**
   - **Score ≥ 70 (caliente):** alerta en Slack para el equipo + email VIP al lead con link para agendar.
   - **Score < 70 (tibio/frío):** email de nurturing personalizado con la respuesta sugerida por la IA.
8. **Responde al origen.** Devuelve **HTTP 200** con `status`, `score`, `priority` y `segment`.
9. **Monitorea errores.** Un segundo workflow escucha fallos y avisa en un canal de Slack de errores.

## Stack y características

| Componente | Uso |
|---|---|
| **n8n** (self-hosted con Docker o n8n Cloud) | Orquestación del flujo |
| **Webhook + Respond to Webhook** | Entrada y respuesta HTTP con códigos 200 / 400 |
| **Code nodes en JavaScript** | Validación, normalización, parseo seguro de la IA |
| **OpenAI Chat Completions** (`gpt-4o-mini`, `response_format: json_object`) | Scoring y respuesta sugerida |
| **Google Sheets** | CRM simple de leads |
| **Slack Incoming Webhooks** | Alertas de leads calientes y de errores |
| **Email (SMTP)** | Respuesta automática VIP o de nurturing |
| **Error Trigger** | Monitoreo de fallos |
| **Bash + curl** | Smoke tests de QA |

Buenas prácticas incluidas:

- **Sin claves en el flujo:** todo secreto se lee desde variables de entorno (`$env.OPENAI_API_KEY`, `$env.SLACK_WEBHOOK_URL`, etc.).
- **Reintentos** en la llamada a OpenAI y continuidad del flujo si la IA o Slack fallan.
- **Datos de salida predecibles:** el score siempre queda entre 0 y 100 y la prioridad siempre es `alta`, `media` o `baja`.
- **Pruebas de QA** para los tres escenarios principales.

## Estructura del repositorio

```
n8n-ai-lead-qualifier/
├── workflows/
│   ├── lead-qualification-pipeline.json   # Flujo principal
│   └── error-handler.json                 # Monitoreo de errores → Slack
├── sample-data/
│   ├── test-payload-hot.json              # Lead caliente
│   ├── test-payload-warm.json             # Lead tibio
│   ├── test-payload-invalid.json          # Email inválido
│   └── crm-google-sheets-headers.csv      # Encabezados del CRM
├── scripts/
│   └── test-webhook.sh                    # Smoke tests de QA
├── docs/
│   └── linkedin-post.md                   # Post para LinkedIn
├── docker-compose.yml                     # n8n local en un comando
├── .env.example                           # Variables necesarias
├── .gitignore
├── LICENSE
└── README.md
```

## Puesta en marcha (5–10 minutos)

### 1. Levantar n8n

**Opción A · Docker (local)**

```bash
git clone https://github.com/MichaelGrandonDev/n8n-ai-lead-qualifier.git
cd n8n-ai-lead-qualifier
cp .env.example .env
# Editá .env con tus valores
docker compose up -d
```

Abrí [http://localhost:5678](http://localhost:5678) y creá tu usuario.

**Opción B · npx (sin Docker)**

```bash
cp .env.example .env
set -a && source .env && set +a
npx n8n
```

**Opción C · n8n Cloud**

Importás los workflows igual. En Cloud no siempre se pueden definir variables de entorno propias: en ese caso reemplazá cada `$env.VARIABLE` por el valor correspondiente o, mejor, usá credenciales de n8n (por ejemplo, *Header Auth* para OpenAI).

> **Importante (n8n 2.x):** el acceso a `$env` está bloqueado por defecto. Definí `N8N_BLOCK_ENV_ACCESS_IN_NODE=false` en el entorno de n8n (ya viene en `.env.example` y en `docker-compose.yml`).

### 2. Importar los workflows

1. En n8n: **Workflows → Import from File**.
2. Importá `workflows/lead-qualification-pipeline.json`.
3. Importá `workflows/error-handler.json`.
4. En el flujo principal: **⋯ → Settings → Error workflow** → elegí *Monitoreo de Errores — Alerta en Slack*.

### 3. Conectar credenciales

- **Google Sheets:** abrí el nodo *Guardar Lead en CRM (Google Sheets)* y conectá tu cuenta de Google (OAuth2 o Service Account). La planilla se toma de `$env.GOOGLE_SHEET_ID`.
- **Email:** abrí los nodos *Email VIP con Link de Agenda* y *Email de Nurturing Personalizado* y conectá tus credenciales SMTP.
- **OpenAI y Slack:** no necesitan credenciales en n8n; usan las variables de entorno.

### 4. Preparar la planilla del CRM

Creá una hoja llamada `Leads` y pegá en la fila 1 los encabezados de [`sample-data/crm-google-sheets-headers.csv`](sample-data/crm-google-sheets-headers.csv):

```
fecha, lead_id, nombre, email, telefono, empresa, servicio, mensaje, origen, score, prioridad, segmento, intencion, resumen, estado, nota_ia
```

### 5. Probar

1. En el nodo **Webhook — Nuevo Lead**, hacé clic en **Listen for test event** (URL de prueba: `/webhook-test/lead-intake`).
2. Ejecutá los smoke tests:

```bash
./scripts/test-webhook.sh http://localhost:5678/webhook-test/lead-intake
```

Para producción, activá el workflow y usá la URL `/webhook/lead-intake`.

## Pruebas de QA

El script `scripts/test-webhook.sh` envía los tres payloads de ejemplo y verifica código HTTP y cuerpo de la respuesta:

| Caso | Payload | Esperado |
|---|---|---|
| Lead caliente | `test-payload-hot.json` | HTTP 200 · `"status": "ok"` · `segment: "caliente"` |
| Lead tibio | `test-payload-warm.json` | HTTP 200 · `"status": "ok"` · `segment: "tibio"` o `"frio"` |
| Email inválido | `test-payload-invalid.json` | HTTP 400 · `"status": "error"` con el detalle |

Sale con código `0` si todo pasa y `1` si algo falla, así que se puede sumar a un pipeline de CI.

Casos borde cubiertos en el código:

- Campos con espacios de más, email en mayúsculas, teléfono con guiones o paréntesis.
- Campos en español o inglés (`nombre`/`name`, `telefono`/`phone`).
- Respuesta de la IA envuelta en bloque de código Markdown.
- Respuesta de la IA que no es JSON, o error de la API.
- Score fuera de rango (se ajusta a 0–100).

Ejemplo de respuesta exitosa:

```json
{
  "status": "ok",
  "leadId": "LEAD-MY11TDSU-Z1S7",
  "score": 88,
  "priority": "alta",
  "segment": "caliente",
  "aiFallback": false
}
```

Ejemplo de respuesta con datos inválidos:

```json
{
  "status": "error",
  "message": "Datos inválidos",
  "errors": [
    "El email no tiene un formato válido.",
    "El teléfono parece incompleto."
  ]
}
```

## Casos de uso y cómo se vende este flujo

### Nichos donde encaja

- **Clínicas, consultorios y centros terapéuticos:** consultas por primera cita, derivar rápido a agenda, seguimiento de quienes solo preguntaron precios.
- **Agencias (marketing, diseño, desarrollo):** calificar presupuestos entrantes y avisar al equipo de ventas de los más serios.
- **Inmobiliarias:** separar a quien quiere visitar una propiedad esta semana de quien solo está mirando.
- **Pymes B2B y servicios profesionales:** estudios contables, consultoras, academias: registrar cada contacto y responder con un mensaje acorde.

### Qué se entrega al cliente

- Flujo instalado y conectado a su formulario, Google Sheets, Slack y correo.
- Criterios de calificación ajustados a su negocio (prompt y umbral de score).
- Emails con su tono y marca.
- Pruebas de los escenarios principales antes de la entrega.
- Documentación breve y capacitación de uso.

### Estructura de precios orientativa

Son valores de referencia para armar una propuesta; se ajustan según país, alcance e integraciones.

| Concepto | Qué incluye | Referencia |
|---|---|---|
| **Setup** | Instalación, integraciones, personalización de prompt y emails, pruebas y entrega | **USD 400 – 1.200** (pago único) |
| **Mantenimiento mensual** | Monitoreo, ajustes de prompt, cambios menores, revisión de errores | **USD 50 – 150 / mes** |
| **Extras** | Integrar WhatsApp, HubSpot/Pipedrive, agenda (Cal.com/Calendly), reportes semanales | Según alcance |

> Los costos de terceros (OpenAI, n8n Cloud, hosting) los paga el cliente directamente.

### Cómo presentarlo

1. Mostrar el problema con números del cliente: cuántas consultas recibe por semana y cuánto tarda en responder.
2. Hacer una demo en vivo: enviar un lead caliente y mostrar la alerta en Slack y el email.
3. Proponer un piloto de 2 semanas con un solo formulario.

## Privacidad

Los leads incluyen datos personales. Antes de enviar mensajes a una IA o guardarlos en una planilla, revisá la normativa de protección de datos aplicable y limitá el acceso al CRM. Evitá pedir información sensible (por ejemplo, datos de salud) en el formulario.

## Autor

**Michael Grandon** · QA, JavaScript y automatización
GitHub: [github.com/MichaelGrandonDev](https://github.com/MichaelGrandonDev)

## Licencia

[MIT](LICENSE) © 2026 Michael Grandon
