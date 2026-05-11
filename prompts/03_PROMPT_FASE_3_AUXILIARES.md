# PROMPT FASE 3 — AUXILIARES (Trade-in eval + Meta Health + Dashboard)

**Modelo recomendado:** `Sonnet 4.6`
**Escalación a Opus:** Solo en sistema de reintentos Trade-in y parsing Meta Graph API
**Comando inicial:** `/clear` luego `/model sonnet`
**Duración estimada:** 2 horas
**Tokens estimados:** ~70k (margen 65%)
**Objetivo:** 3 workflows auxiliares + Dashboard HTML básico funcionando.

---

## INSTRUCCIONES PARA PEGAR EN CLAUDE CODE

```
Retomamos CHM Agent v2.2. Fase 3: WORKFLOWS AUXILIARES.

Confirma antes de empezar:
- Fase 2 cerrada (workflow principal importado en n8n)
- Webhook v2 NO está activo todavía (lo activamos en Fase 4)

═══════════════════════════════════════════════════
PASO 3.1 — WORKFLOW EVALUACIÓN TRADE-IN ⚠️ OPUS PARCIAL
═══════════════════════════════════════════════════

Construye 08_WORKFLOW_EVALUACION_TRADEIN.json:

Trigger: webhook interno disparado por workflow principal
cuando cliente sube fotos trade-in.

Lógica:
1. Recibe array de fotos (1-8 max) + datos del cliente
2. Guarda fotos en VPS: /var/charlies-media/tradein/{lead_id}/
3. Inserta filas en chm_trade_in_fotos
4. LLM Vision evaluation:
   - Primario: Gemini 3.1 Flash Lite multimodal
   - Fallback 1: Claude Haiku 4.5 Vision
   - Fallback 2: solo guarda fotos sin análisis
5. Reporte INTERNO al asesor (NO al cliente):
   - Estado general: bueno/regular/golpeado
   - Detalles visibles: golpes, abolladuras, óxido, llantas, interior
   - Año aparente vs declarado
   - Kilometraje aparente vs declarado
   - Sugerencia interna: rango aproximado de aceptación
6. NUNCA enviar precio ni evaluación al cliente
   (esto lo maneja el asesor cuando llame)

[⚠️ AQUÍ Ramiro va a cambiar a /model opus]

7. Sistema de reintentos crítico:
   - Cada LLM con 3 intentos, backoff 5s/15s/45s
   - Si todos los intentos fallan → marcar trade_in_eval='failed',
     enviar foto sin reporte al asesor con flag "EVALUAR MANUALMENTE"
   - Logs detallados en chm_conversaciones_log

[Volver a /model sonnet después de los reintentos]

8. Email al asesor con:
   - Reporte de scoring del lead (de Fase 2)
   - Reporte de evaluación trade-in
   - Fotos adjuntas inline
   - Asunto unificado con el lead principal
   (NO mandar dos emails separados — UN solo email consolidado)

═══════════════════════════════════════════════════
PASO 3.2 — WORKFLOW META HEALTH CHECK ⚠️ OPUS PARCIAL
═══════════════════════════════════════════════════

Construye 09_WORKFLOW_META_HEALTH_CHECK.json:

Trigger: Cron cada 6h (00:00, 06:00, 12:00, 18:00 AST)

Lógica:
1. Llama Meta Graph API:
   GET /v22.0/{phone_id}?fields=quality_rating,messaging_limit
   con WhatsApp Business Account ID 794979920327331
   y Phone ID 1091917837327456

[⚠️ AQUÍ /model opus para parsing inicial]

2. Parsea respuesta. Estados posibles:
   - GREEN (high quality)
   - YELLOW (medium quality)
   - RED (low quality) ← ALERTA
   - Messaging limit tier (TIER_50, TIER_250, TIER_1K, TIER_10K, TIER_100K, UNLIMITED)

[Volver a /model sonnet]

3. Inserta fila en chm_meta_quality_log con:
   timestamp, quality_rating, messaging_limit, raw_response

4. Lógica de alertas:
   - Si quality_rating cambió de GREEN → YELLOW: email informativo
   - Si quality_rating es RED: email URGENTE con plan contingencia
   - Si messaging_limit bajó de tier: email informativo
   - NO enviar email si todo sigue igual

5. Email URGENTE cuando RED:
   Asunto: 🚨 META QUALITY RATING RED — CHM
   Cuerpo: estado actual + últimas 24h de cambios + plan
   contingencia (link al doc en Drive)
   Destino: realtygo33@gmail.com

═══════════════════════════════════════════════════
PASO 3.3 — DASHBOARD HTML (Sonnet)
═══════════════════════════════════════════════════

Construye 13_DASHBOARD_HTML.html:

Servido desde el VPS en URL secreta:
https://realtygo-n8n.jk7rr3.easypanel.host/dashboard-chm-{token-aleatorio}

Stack: HTML + Tailwind CDN + JS vanilla (auto-refresh 30s)
NO uses React. NO uses build steps. UN solo archivo HTML.

Endpoint backend: workflow n8n que expone GET /webhook/chm-dashboard-data
(devuelve JSON con todas las métricas)

Secciones del dashboard:

1. Header
   - Logo Charlie's Motors
   - Timestamp última actualización
   - Quality Rating Meta actual (badge verde/amarillo/rojo)

2. KPIs del día (4 tarjetas grandes)
   - Conversaciones activas
   - Leads completados hoy
   - Leads VIP del día
   - Costo API hoy (USD)

3. Conversaciones activas (tabla)
   - Sender phone (parcialmente oculto: 809-***-3456)
   - Nombre cliente
   - Paso actual
   - Tiempo en el paso
   - Lead score actual
   - Última actividad

4. Vehículos más consultados (top 10 últimos 7 días)
   - Marca + modelo + año
   - Veces consultado
   - Tasa de conversión a lead completado

5. Resumen IA diario (texto)
   - Generado por cron 11pm con Claude Haiku
   - 3-5 párrafos analizando el día
   - Insights y recomendaciones

6. Alertas activas
   - Errores en workflows últimas 24h
   - Quality Rating < GREEN
   - Storage VPS si <5GB libres

Diseño:
- Dark mode por defecto
- Tipografía: Inter o sistema
- Colores: navy (#0A0E1A) + accent (#2563FF)
- Border-radius 12px
- Sin emojis decorativos en KPIs (números limpios)
- Responsive básico (mobile: cards apiladas)

NO auth en v2.2 (URL secreta basta).
v2.3 traerá auth real con plataforma LUMENIA.

═══════════════════════════════════════════════════
PASO 3.4 — CRON RESUMEN IA DIARIO (Sonnet)
═══════════════════════════════════════════════════

Workflow separado dentro del mismo JSON o aparte:

- Trigger: Cron 23:00 AST cada día
- Query a chm_conversaciones_log + chm_leads_estado del día
- Resumen con Claude Haiku 4.5 (NO Opus, es resumen barato)
- Insertar resultado en tabla nueva chm_resumen_diario
  (si no existe, créala con CREATE TABLE IF NOT EXISTS)
- Dashboard la lee y la muestra

═══════════════════════════════════════════════════
ENTREGA FINAL DE FASE 3
═══════════════════════════════════════════════════

Reporta:

A. ✅/❌ de cada paso 3.1 → 3.4
B. URLs de webhooks creados
C. URL secreta del dashboard (genera el token aleatorio)
D. Comando para servir el HTML estático en el VPS
   (nginx config, ruta exacta, permisos)
E. /cost y /context al cierre
F. Pendientes para Fase 4

REGLAS:
- NO actives ningún cron todavía. Solo crea los workflows.
- El dashboard debe funcionar OFFLINE (con datos mock) si los
  webhooks aún no responden, para poder probarlo aislado.
- Si Meta Graph API tiene cambios desde lo que sabes,
  AVÍSAME ANTES de implementar — no asumas el endpoint.

NO avances a Fase 4 sin mi confirmación explícita.

Procede.
```

---

## CUÁNDO ESCALAR/DESESCALAR EL MODELO

```
INICIO         → /model sonnet
PASO 3.1 (7)   → /model opus       (sistema de reintentos)
PASO 3.1 (8)   → /model sonnet
PASO 3.2 (2)   → /model opus       (parsing Meta Graph API)
PASO 3.2 (3-5) → /model sonnet
PASO 3.3-3.4   → /model sonnet
CIERRE         → /cost
```

## CHECKLIST DE CIERRE DE FASE 3

- [ ] `08_WORKFLOW_EVALUACION_TRADEIN.json` importable.
- [ ] `09_WORKFLOW_META_HEALTH_CHECK.json` importable.
- [ ] `13_DASHBOARD_HTML.html` renderiza con datos mock.
- [ ] Webhook `/chm-dashboard-data` devuelve JSON válido.
- [ ] Token URL dashboard guardado en lugar seguro.
- [ ] Cron resumen IA diario configurado (NO activado).
- [ ] PROGRESO.md actualizado.

Cuando los 7 estén marcados → pasa al Prompt Fase 4.
