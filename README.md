# CHM Agent v2.2 — Carlos

Bot de WhatsApp para Charlie's Motors, concesionaria de vehículos en Santiago,
República Dominicana. Atiende clientes de forma autónoma: desde el primer "Hola"
hasta la notificación al asesor humano, pasando por catálogo, trade-in y scoring.

**Estado:** Listo para producción · Soft launch planificado mayo 2026

---

## Resumen ejecutivo

| Parámetro | Valor |
|-----------|-------|
| Nombre del agente | Carlos |
| Canal | WhatsApp Cloud API |
| Idioma | Español dominicano |
| LLM primario | Gemini 2.0 Flash Lite |
| LLM fallback | Claude Haiku 4.5 |
| Orquestación | n8n v1.123.21 (self-hosted, EasyPanel) |
| Base de datos | PostgreSQL 15 (`realtygo`) |
| Tasa esperada | >95 % de éxito conversacional |
| Costo operativo | ~US$ 5/mes (APIs) |
| Inventario activo | 75 vehículos, 22 marcas, 137 modelos en catálogo |

---

## Arquitectura — 4 capas

```
 ┌──────────────────────────────────────────────────────────────┐
 │  CAPA 1 · ENTRADA                                            │
 │                                                              │
 │   Cliente WhatsApp  ──►  Meta Cloud API                      │
 │                          Phone ID: 936140748825047           │
 │                          │                                   │
 │                          │  POST /webhook                    │
 └──────────────────────────┼───────────────────────────────────┘
                            │
 ┌──────────────────────────▼───────────────────────────────────┐
 │  CAPA 2 · ORQUESTACIÓN  (n8n v1.123.21 — EasyPanel)         │
 │                                                              │
 │  ┌─────────────────────┐   ┌──────────────────────────────┐  │
 │  │  Principal (webhook)│   │  Extractor V2 (cron 3×/día)  │  │
 │  │  50 nodos           │   │  10:00 · 15:00 · 19:00 AST   │  │
 │  │  Lock · Rate limit  │   │  13 nodos — scraper + upsert │  │
 │  │  Decisor 18 casos   │   └──────────────────────────────┘  │
 │  │  6 rutas de respuesta│  ┌──────────────────────────────┐  │
 │  │  Lead Scoring 100pt │   │  Media Generator (webhook)   │  │
 │  └─────────────────────┘   │  GIF + video por vehículo    │  │
 │                             └──────────────────────────────┘  │
 │  ┌──────────────────────┐  ┌──────────────────────────────┐  │
 │  │  Trade-in Eval       │  │  Meta Health Check (cron 6h) │  │
 │  │  (webhook interno)   │  │  Quality Rating · alertas    │  │
 │  │  Claude Vision 3-foto│  └──────────────────────────────┘  │
 │  └──────────────────────┘  ┌──────────────────────────────┐  │
 │                             │  Resumen IA Diario (23:00)   │  │
 │                             │  Claude Haiku · 7 nodos      │  │
 │                             └──────────────────────────────┘  │
 └──────────────────────────────┬───────────────────────────────┘
                                │
 ┌──────────────────────────────▼───────────────────────────────┐
 │  CAPA 3 · INTELIGENCIA ARTIFICIAL                            │
 │                                                              │
 │  ┌───────────────────────────┐  ┌────────────────────────┐  │
 │  │  Gemini 2.0 Flash Lite    │  │  Claude Haiku 4.5      │  │
 │  │  (LLM primario · routing) │  │  (fallback + resumen)  │  │
 │  └───────────────────────────┘  └────────────────────────┘  │
 │  ┌─────────────────────────────────────────────────────────┐ │
 │  │  memoryPostgresChat — contexto conversacional por phone │ │
 │  └─────────────────────────────────────────────────────────┘ │
 └──────────────────────────────┬───────────────────────────────┘
                                │
 ┌──────────────────────────────▼───────────────────────────────┐
 │  CAPA 4 · DATOS                                              │
 │                                                              │
 │  ┌────────────────────┐  ┌──────────────┐  ┌─────────────┐  │
 │  │  PostgreSQL 15     │  │ Google Sheets│  │  Gmail      │  │
 │  │  DB: realtygo      │  │ Leads CHM v2 │  │ notif. VIP  │  │
 │  │  8 tablas + vistas │  │ append live  │  │ realtygo33  │  │
 │  └────────────────────┘  └──────────────┘  └─────────────┘  │
 └──────────────────────────────────────────────────────────────┘
```

---

## Flujo de una conversación

```
Cliente envía mensaje
        │
        ▼
[Webhook] → Parse & Route
        │
        ├─ ¿Es status/ping? → Skip (204)
        ├─ ¿Lock activo? → "Procesando…"
        ├─ ¿Rate limit? → "Un momento…"
        │
        ▼
[Decisor de Paso] — 18 casos determinísticos (sin LLM)
        │
        ├─ Paso 0: capturar nombre
        ├─ Paso 1: ¿directo o exploratorio?
        ├─ Paso 2–4: vehículo, trade-in, financiamiento
        ├─ Paso 5–7: datos personales, cédula, provincia
        ├─ Paso 8: resumen + confirmación
        └─ Paso 9: handoff + scoring + cierre
                │
                ▼
        [Gemini 2.0 Flash Lite]
         ↓ si falla 3 veces
        [Claude Haiku 4.5]
                │
                ▼
        [Lead Scoring 100 pts]
                │
                ▼
        [CTE UPSERT → PostgreSQL]
        [Gmail si HOT_LEAD]
        [Google Sheets append]
        [Release Lock]
```

---

## Setup desde cero

### Requisitos

| Componente | Versión mínima |
|-----------|----------------|
| n8n self-hosted | v1.100+ |
| PostgreSQL | 15+ |
| FFmpeg (en contenedor n8n) | 6.1+ |
| Node.js (en contenedor n8n) | 18+ |
| Docker / EasyPanel | cualquier versión reciente |

Extensiones PostgreSQL necesarias:
```sql
CREATE EXTENSION IF NOT EXISTS pg_trgm;   -- búsqueda fuzzy
CREATE EXTENSION IF NOT EXISTS pgcrypto;  -- UUIDs
CREATE EXTENSION IF NOT EXISTS btree_gin; -- índices GIN
```

### Variables de entorno en EasyPanel (servicio n8n)

```env
# Zona horaria — crítico para que los crons corran a la hora correcta
GENERIC_TIMEZONE=America/Santo_Domingo
TZ=America/Santo_Domingo

# Base de datos de memoria conversacional (memoryPostgresChat)
DB_POSTGRESDB_HOST=realtygo_db-charlies
DB_POSTGRESDB_PORT=5432
DB_POSTGRESDB_DATABASE=realtygo
DB_POSTGRESDB_USER=postgres
DB_POSTGRESDB_PASSWORD=<password>

# URL pública de n8n (para webhooks)
N8N_HOST=realtygo-n8n.jk7rr3.easypanel.host
N8N_PROTOCOL=https
WEBHOOK_URL=https://realtygo-n8n.jk7rr3.easypanel.host/
```

### Orden de aplicación de archivos

Ejecutar en este orden exacto. No saltar pasos.

```
1. docs/01_SCHEMA_SQL_v2.1.sql       ← Crea las 8 tablas y funciones PG
2. docs/03_CATALOGO_MAESTRO.sql      ← Pobla 137 modelos / 22 marcas
3. operacion/14_DATOS_PRUEBA.sql     ← Datos sandbox para suite de pruebas
```

Comandos exactos (desde el VPS vía SSH):

```bash
# Conectar a PostgreSQL dentro del contenedor
docker exec -it realtygo_db-charlies psql -U postgres -d realtygo

# Dentro de psql, aplicar cada archivo:
\i /path/to/docs/01_SCHEMA_SQL_v2.1.sql
\i /path/to/docs/03_CATALOGO_MAESTRO.sql
\i /path/to/operacion/14_DATOS_PRUEBA.sql

# Verificar instalación
SELECT 'chm_leads_estado' AS tabla, COUNT(*) FROM chm_leads_estado
UNION ALL SELECT 'chm_catalogo', COUNT(*) FROM chm_catalogo
UNION ALL SELECT 'inventario_charlies', COUNT(*) FROM inventario_charlies;
-- Esperado: 0 | 137 | 75+
```

### Importar workflows en n8n

Ir a `https://realtygo-n8n.jk7rr3.easypanel.host` → Settings → Import.
Importar en este orden (NO activar ninguno hasta completar la configuración):

| # | Archivo | Descripción |
|---|---------|-------------|
| 1 | `n8n-workflows/05_WORKFLOW_PRINCIPAL.json` | Agente principal (50 nodos) |
| 2 | `n8n-workflows/06_WORKFLOW_EXTRACTOR_V2.json` | Extractor de inventario |
| 3 | `n8n-workflows/07_WORKFLOW_MEDIA_GENERATOR.json` | Generador de GIF/video |
| 4 | `n8n-workflows/08_WORKFLOW_EVALUACION_TRADEIN.json` | Evaluación trade-in |
| 5 | `n8n-workflows/09_WORKFLOW_META_HEALTH_CHECK.json` | Monitor Meta |
| 6 | `n8n-workflows/11_WORKFLOW_CRON_RESUMEN_IA.json` | Resumen diario IA |

### Credenciales a crear en n8n

| Nombre sugerido | Tipo | Dónde se usa |
|----------------|------|-------------|
| `realtygo_postgres` | PostgreSQL | Todos los workflows (ID actual: `mmfh11Zh1Hs0M63N`) |
| `gemini_charlies` | Google Gemini | Agente principal (nodo n24) |
| `anthropic_charlies` | Anthropic | Fallback (nodo n28) + Resumen IA |
| `whatsapp_charlies` | HTTP Header Auth (Bearer) | Envío de mensajes WA |
| `gmail_charlies` | Gmail OAuth2 | Notificaciones HOT_LEAD |
| `gsheets_charlies` | Google Sheets OAuth2 | Append leads |

### Placeholders a reemplazar antes de activar

| Archivo | Placeholder | Reemplazar por |
|---------|-------------|----------------|
| `05_WORKFLOW_PRINCIPAL.json` | `GEMINI_CRED_ID` | ID de credencial Gemini |
| `05_WORKFLOW_PRINCIPAL.json` | `ANTHROPIC_CRED_ID` | ID de credencial Anthropic |
| `05_WORKFLOW_PRINCIPAL.json` | `WA_BEARER_CRED_ID` | ID de credencial WA Bearer |
| `05_WORKFLOW_PRINCIPAL.json` | `GMAIL_CRED_ID` | ID de credencial Gmail |
| `05_WORKFLOW_PRINCIPAL.json` | `GSHEETS_CRED_ID` | ID de credencial GSheets |
| `05_WORKFLOW_PRINCIPAL.json` | `SPREADSHEET_ID_AQUI` | `1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ` |
| `05_WORKFLOW_PRINCIPAL.json` | nodo n24 system prompt | Pegar `docs/02_SYSTEM_PROMPT_CARLOS_v2.1.txt` |
| `05_WORKFLOW_PRINCIPAL.json` | nodo n28 system prompt | Ídem |
| `08_WORKFLOW_EVALUACION_TRADEIN.json` | `ANTHROPIC_API_KEY_AQUI` | API key Anthropic real |
| `09_WORKFLOW_META_HEALTH_CHECK.json` | `GMAIL_CRED_ID` | ID de credencial Gmail |
| `11_WORKFLOW_CRON_RESUMEN_IA.json` | `ANTHROPIC_API_KEY_AQUI` | API key Anthropic real |
| `operacion/13_DASHBOARD_HTML.html` | `CAMBIAR_ANTES_DE_DEPLOY` | Token secreto del dashboard |

---

## Workflows activos

### 1. Principal — Agente Carlos (webhook v2)

- **Trigger:** POST desde Meta WhatsApp Cloud API
- **Nodos:** 50
- **Funciones clave:**
  - Lock de concurrencia por teléfono (evita procesamiento doble)
  - Rate limit: 30 mensajes/minuto por conversación
  - Decisor de Paso: 18 casos determinísticos sin LLM
  - Switch de 6 rutas: texto · tarjetas de vehículo · exploración · datos · ubicación · handoff
  - Lead Scoring: 100 puntos en 5 componentes
  - Upsert CTE atómico → PostgreSQL
  - Notificación Gmail + Google Sheets al completar

### 2. Extractor V2 — Inventario

- **Trigger:** Cron `0 14,19,23 * * *` UTC (10am · 3pm · 7pm AST)
- **Nodos:** 13
- **Funciones clave:**
  - Scraping de `https://charliesmotors.com/vehiculos/`
  - Extrae: marca, modelo, año, precio USD, motor, transmisión, tracción, combustible, condición, fotos
  - Upsert por `vehicle_id` → `inventario_charlies`
  - Auto-aprendizaje de catálogo (`auto_aprender_catalogo()`)

### 3. Media Generator — GIF y video por vehículo

- **Trigger:** Webhook interno (llamado por el Extractor)
- **Nodos:** 13
- **Funciones clave:**
  - Descarga fotos del vehículo
  - Genera GIF animado con FFmpeg
  - Genera video MP4 con logo overlay
  - Actualiza `media_status = 'completo'` en inventario

### 4. Trade-in Evaluador

- **Trigger:** Webhook interno (llamado por el Agente Principal en paso 3)
- **Nodos:** 17
- **Funciones clave:**
  - Recibe hasta 8 fotos del vehículo del cliente
  - Claude Vision analiza cada foto (ángulo, condición)
  - Genera evaluación consolidada en 3–5 párrafos
  - Devuelve estimado de valor en USD

### 5. Meta Health Check

- **Trigger:** Cron `0 4,10,16,22 * * *` UTC (cada 6h)
- **Nodos:** 12
- **Funciones clave:**
  - GET `/v22.0/936140748825047?fields=quality_rating,messaging_limit,name_status`
  - Detecta cambios: GREEN → YELLOW, tier downgrade
  - Alerta por Gmail si hay degradación
  - Log en `chm_meta_quality_log`

### 6. Resumen IA Diario

- **Trigger:** Cron `0 3 * * *` UTC (11pm AST)
- **Nodos:** 7
- **Funciones clave:**
  - Query de estadísticas del día (conversaciones, VIPs, handoffs, top vehículos)
  - Prompt a Claude Haiku → resumen ejecutivo 3–5 párrafos en español
  - Upsert en `chm_resumen_diario` (accesible desde el Dashboard)

---

## Operación diaria

### Ver el Dashboard

El dashboard operacional es un archivo HTML estático (`operacion/13_DASHBOARD_HTML.html`).
Requiere configurar el token antes de publicar:

```javascript
// En el archivo HTML, línea ~250:
const DASHBOARD_TOKEN = window.DASHBOARD_TOKEN || 'CAMBIAR_ANTES_DE_DEPLOY';
// Reemplazar 'CAMBIAR_ANTES_DE_DEPLOY' con el token real configurado
// en el nodo Webhook del workflow principal.
```

**Secciones del dashboard:**
- KPIs del día: conversaciones, tasa de cierre, score promedio, HOT_LEADs
- Tabla de conversaciones recientes (teléfono enmascarado)
- Top 10 vehículos consultados con barras de porcentaje
- Resumen IA del día (generado por Claude Haiku)
- Estado Meta Quality Rating en tiempo real
- Alertas activas

**Auto-refresh:** cada 30 segundos. Funciona offline con datos de demostración.

### Ver leads en Google Sheets

Hoja: `Leads CHM v2` en el Spreadsheet ID `1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ`

Cada fila representa un lead completado e incluye:
`fecha · hora · teléfono · nombre · vehículo · modo · metodo_pago · credito · nivel_lead · lead_score · handoff · duracion_min · codigo_referencia`

### Entender el Lead Scoring

El score va de 0 a 100 y se calcula en 5 componentes:

| Componente | Puntos máx | Qué mide |
|-----------|-----------|---------|
| Intención | 20 | Modo directo vs exploratorio, claridad del pedido |
| Datos | 25 | Nombre, cédula válida, provincia, nombre completo |
| Engagement | 20 | Velocidad de respuesta, respuestas a botones |
| Financiero | 20 | Contado vs financiamiento, ingresos, crédito, inicial |
| Trade-in | 15 | Si ofrece vehículo de intercambio (aumenta intención) |

**Niveles resultantes:**

| Nivel | Score | Acción recomendada |
|-------|-------|--------------------|
| 🔴 HOT_LEAD | ≥ 86 | Email inmediato al asesor · llamar en <1h |
| 🟠 CALIENTE | 61–85 | Seguimiento en el día |
| 🟡 TIBIO | 31–60 | Seguimiento esta semana |
| 🔵 FRÍO | < 31 | Nurturing pasivo |

**Nota:** El bonus de +15 por cliente recurrente solo aplica si `score_financiero ≥ 8`
(evita inflar scores de leads con historial crediticio problemático).

### Cómo hacer rollback en 5 minutos

Ver procedimiento completo en `operacion/11_PLAN_MIGRACION.md` sección "Procedimiento de Rollback".

Resumen ejecutivo:

```
1. Meta Business Suite → WhatsApp → Webhooks → cambiar URL a v1
   URL v1: https://realtygo-n8n.jk7rr3.easypanel.host/webhook/<path_v1>

2. n8n → Workflow v2 → Deactivate
   (Workflow v1 ID dx2UYPb09eRsIX0y debe estar importado pero inactivo)

3. Verificar con mensaje de prueba desde celular

4. Email a realtygo33@gmail.com con motivo y próximos pasos
```

**Criterios de rollback automático:**
- Quality Rating Meta cae a YELLOW o RED
- Tasa de cierre < 70% en ventana de 4h
- > 5 errores críticos en 24h
- Queja directa de cliente al asesor

---

## Mantenimiento

### Automático (sin intervención)

| Tarea | Frecuencia | Workflow responsable |
|-------|------------|---------------------|
| Actualizar inventario | 3×/día | Extractor V2 |
| Monitorear Quality Rating Meta | Cada 6h | Meta Health Check |
| Resumen IA diario | 23:00 AST | Resumen IA Diario |
| Limpieza de locks expirados | En cada mensaje | Función `adquirir_lock()` |

### Manual recomendado

```sql
-- Limpieza de memoria conversacional >90 días (mensual)
DELETE FROM n8n_chat_histories
WHERE created_at < NOW() - INTERVAL '90 days';

-- Limpieza de logs muy viejos >180 días (trimestral)
DELETE FROM chm_conversaciones_log
WHERE created_at < NOW() - INTERVAL '180 days';

-- Verificar que no hay locks zombies (semanal)
SELECT * FROM chm_message_locks
WHERE locked_at < NOW() - INTERVAL '5 minutes';
-- Si hay resultados: DELETE FROM chm_message_locks WHERE locked_at < NOW() - INTERVAL '5 minutes';
```

### Backup recomendado

```bash
# Correr desde el VPS — diariamente, idealmente en cron
docker exec realtygo_db-charlies pg_dump -U postgres realtygo \
  | gzip > ~/backups/realtygo_$(date +%Y%m%d).sql.gz

# Retención: 7 días locales + 30 días en almacenamiento externo
find ~/backups/ -name "*.sql.gz" -mtime +7 -delete
```

Complementar con snapshot diario de la VM en el panel de Hostinger.

---

## Costos esperados

| Componente | Costo mensual estimado | Notas |
|-----------|----------------------|-------|
| API Google Gemini (Flash Lite) | ~US$ 3/mes | ~15k conversaciones/mes |
| API Anthropic Claude (Haiku fallback + resumen) | ~US$ 2/mes | Fallback <5% del tráfico |
| VPS Hostinger KVM2 (8 GB RAM) | US$ 24/mes | Ya pagado (incluye n8n + DB) |
| WhatsApp Cloud API | US$ 0 | Tier gratuito hasta 1k convs/mes |
| Google Sheets / Gmail | US$ 0 | Incluido en Google Workspace |
| **Total operativo (APIs)** | **~US$ 5/mes** | Sin contar VPS (ya pagado) |

**Alerta de costo:** si el gasto de Gemini supera US$ 3/día, revisar si hay un loop
en el workflow (mensajes procesados múltiples veces) o un spike inusual de tráfico.

---

## Estructura del repositorio

```
chm-agent-v2/
├── docs/
│   ├── 00_CONTEXTO_CHM_V22.md          ← Contexto del negocio y cliente
│   ├── 00_BLUEPRINT_FINAL_V2.2.1.md    ← Blueprint técnico completo
│   ├── 01_SCHEMA_SQL_v2.1.sql          ← Schema PostgreSQL (8 tablas + funciones)
│   ├── 02_SYSTEM_PROMPT_CARLOS_v2.1.txt ← System prompt del agente
│   └── 03_CATALOGO_MAESTRO.sql         ← 137 modelos / 22 marcas
│
├── n8n-workflows/
│   ├── 00_ROLLBACK_SCHEMA.sql          ← Script de rollback del schema (emergencia)
│   ├── 04_CODIGO_NODOS.js              ← Código JS de los 9 nodos (referencia)
│   ├── 05_WORKFLOW_PRINCIPAL.json      ← Agente Carlos (50 nodos) ⭐
│   ├── 06_WORKFLOW_EXTRACTOR_V2.json   ← Extractor de inventario (13 nodos)
│   ├── 07_WORKFLOW_MEDIA_GENERATOR.json ← Generador GIF/video (13 nodos)
│   ├── 08_WORKFLOW_EVALUACION_TRADEIN.json ← Trade-in evaluador (17 nodos)
│   ├── 09_WORKFLOW_META_HEALTH_CHECK.json ← Monitor Meta (12 nodos)
│   ├── 10_QUERIES_SQL.sql              ← 12 queries auxiliares de reportes
│   └── 11_WORKFLOW_CRON_RESUMEN_IA.json ← Resumen IA diario (7 nodos)
│
├── operacion/
│   ├── 11_PLAN_MIGRACION.md            ← Plan DÍA 0-9 con rollback
│   ├── 12_SUITE_PRUEBAS.md             ← 50 escenarios de prueba (7 grupos)
│   ├── 13_DASHBOARD_HTML.html          ← Dashboard operacional dark mode
│   └── 14_DATOS_PRUEBA.sql             ← Datos sandbox (es_prueba=TRUE)
│
├── prompts/
│   ├── 01_PROMPT_FASE_1_FUNDACION.md
│   ├── 02_PROMPT_FASE_2_AGENTE.md
│   ├── 03_PROMPT_FASE_3_AUXILIARES.md
│   └── 04_PROMPT_FASE_4_OPERACION.md
│
├── PROGRESO.md                         ← Log de avance por fase
└── README.md                           ← Este archivo
```

---

## Decisiones técnicas relevantes

| Decisión | Alternativa descartada | Razón |
|----------|----------------------|-------|
| `memoryPostgresChat` | `memoryBufferWindow` | Persistencia entre reinicios de n8n |
| HTTP Request para WA | Nodo nativo n8n WA | Interactive buttons no funcionan en nodo nativo |
| Gemini 2.0 Flash Lite | GPT-4o Mini | Costo x3 menor, latencia comparable |
| Decisor 18 casos sin LLM | LLM para routing | Determinismo, costo cero en routing |
| `SplitInBatches output[1]` | `output[0]` | En n8n v1.123.21, output[0] = señal "done" (invertido) |
| `parseInt()` en COUNT Postgres | Comparación directa | COUNT() devuelve string; IF node falla con tipos mixtos |

---

## Roadmap

### v2.3 — LUMENIA Agent Customizable (Q3 2026)

- **Plataforma propia:** Multi-tenant, un agente por concesionaria con configuración independiente
- **Voice Notes:** Transcripción de audios vía Whisper API, respuestas por voz opcional
- **Takeover en vivo:** El asesor puede tomar control de la conversación desde el dashboard
- **Analytics avanzados:** Funnel visual, heatmap de preguntas, análisis de abandono
- **Multi-canal:** Instagram DM + Messenger además de WhatsApp

**Fecha objetivo:** evento Google Calendar "Retomar LUMENIA" — 2026-06-09

---

## Contacto y soporte

| Rol | Contacto |
|-----|---------|
| Asesor humano (notificaciones HOT_LEAD) | `realtygo33@gmail.com` |
| Instancia n8n | `https://realtygo-n8n.jk7rr3.easypanel.host` |
| Panel VPS | Hostinger KVM2 (acceso SSH + panel web) |
| Meta Business Suite | Gestión de WhatsApp Phone ID `936140748825047` |

---

*CHM Agent v2.2 — Carlos · Charlie's Motors · Santiago, RD · Mayo 2026*
*Desarrollado con Claude Code (Sonnet 4.6) + n8n + Gemini + PostgreSQL*
