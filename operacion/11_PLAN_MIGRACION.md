# Plan de Migración — CHM Agent v2.2
**Charlie's Motors · Santiago, República Dominicana**
Ventana: DÍA 0 → DÍA 9 (completar en ~10 días hábiles)

---

## Referencia rápida de infraestructura

| Parámetro | Valor |
|-----------|-------|
| n8n URL | `https://realtygo-n8n.jk7rr3.easypanel.host` |
| DB | `realtygo` en `realtygo_db-charlies:5432` |
| Workflow v1 (producción actual) | ID `dx2UYPb09eRsIX0y` — ⚠️ NO TOCAR |
| Workflow v2 Principal | ID a confirmar tras importación |
| Workflow Extractor V2 | ID `KVYcHGGbThYeCS3A` (inactivo) |
| WhatsApp Phone ID | `936140748825047` |
| Email asesor | `realtygo33@gmail.com` |
| VPS | Hostinger KVM2 — 8 GB RAM, 95.8 GB disco |
| Meta App ID | Verificar en Meta Business Suite |

---

## PRE-REQUISITOS (antes del DÍA 0)

Confirmar que cada ítem está listo antes de iniciar:

- [ ] Fases 1, 2 y 3 completadas y mergeadas
- [ ] `05_WORKFLOW_PRINCIPAL.json` importado en n8n (ID confirmado, **sin activar**)
- [ ] Las 5 credenciales asignadas al workflow v2:
  - [ ] `GEMINI_CRED_ID` → credencial Gemini 2.0 Flash
  - [ ] `ANTHROPIC_CRED_ID` → API key Claude (Haiku fallback)
  - [ ] `WA_BEARER_CRED_ID` → token WhatsApp Cloud API
  - [ ] `GMAIL_CRED_ID` → cuenta `realtygo33@gmail.com`
  - [ ] `GSHEETS_CRED_ID` → Google Sheets OAuth
- [ ] System prompt completo pegado en nodos n24 y n28 (AI Agent)
- [ ] `SPREADSHEET_ID_AQUI` reemplazado con ID real del Google Sheet
- [ ] `ANTHROPIC_API_KEY_AQUI` reemplazado en `08_WORKFLOW_EVALUACION_TRADEIN.json`
- [ ] `ANTHROPIC_API_KEY_AQUI` reemplazado en `11_WORKFLOW_CRON_RESUMEN_IA.json`
- [ ] `docs/03_CATALOGO_MAESTRO.sql` aplicado en DB `realtygo`
- [ ] Pestaña "Leads CHM v2" creada en Google Sheets ID `1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ`
- [ ] `14_DATOS_PRUEBA.sql` ejecutado y verificado (5/3/7/3/1)
- [ ] Backup VPS completado y verificado (ver DÍA 0 paso 1)

---

## DÍA 0 — Preparación y validación interna
**Objetivo:** Correr suite completa con datos de prueba. Cero tráfico real v2.

### Paso 0.1 — Backup completo

```bash
# En el VPS Hostinger vía SSH
# 1. Snapshot de la VM en panel Hostinger (botón "Create snapshot")
# 2. Dump de la base de datos
docker exec realtygo_db-charlies pg_dump -U postgres realtygo \
  > ~/backups/realtygo_$(date +%Y%m%d_%H%M).sql

# 3. Verificar que el dump no está vacío
wc -l ~/backups/realtygo_*.sql
# Esperado: >1000 líneas
```

- [ ] Snapshot VPS creado en panel Hostinger
- [ ] Dump SQL generado (`realtygo_YYYYMMDD_HHMM.sql`)
- [ ] Dump mayor a 1 000 líneas (verificado con `wc -l`)
- [ ] Archivo transferido a almacenamiento externo (Google Drive o similar)

### Paso 0.2 — Activar workflow v2 en n8n (sin tocar Meta)

1. Abrir `https://realtygo-n8n.jk7rr3.easypanel.host`
2. Ir al workflow v2 Principal → botón **"Activate"**
3. El webhook v2 queda en escucha, pero Meta todavía apunta a v1
4. Anotar la URL del webhook v2: `https://realtygo-n8n.jk7rr3.easypanel.host/webhook/<path_v2>`

- [ ] Workflow v2 activado (estado: verde)
- [ ] Workflow v1 ID `dx2UYPb09eRsIX0y` sigue activo (NO tocar)
- [ ] URL del webhook v2 anotada

### Paso 0.3 — Correr suite de pruebas Grupos A, B, C

Enviar mensajes desde el número de prueba `18095550001` y `18095550002`
directamente a la URL webhook v2 (no a través de Meta todavía):

```bash
# Ejemplo de payload manual vía curl para escenario A1
curl -X POST https://realtygo-n8n.jk7rr3.easypanel.host/webhook/<path_v2> \
  -H "Content-Type: application/json" \
  -d '{"object":"whatsapp_business_account","entry":[{"id":"TEST","changes":[{"value":{"messaging_product":"whatsapp","statuses":[],"messages":[{"from":"18095550001","id":"wamid.TEST_A1","timestamp":"'$(date +%s)'","text":{"body":"Hola"},"type":"text"}]},"field":"messages"}]}]}'
```

Marcar cada escenario en `12_SUITE_PRUEBAS.md` con ✅ o ❌:

- [ ] Grupo A completo (5/5) — Bienvenida
- [ ] Grupo B completo (8/8) — Modo Directo
- [ ] Grupo C completo (8/8) — Modo Exploratorio
- [ ] **100% de los 24 críticos ⚠️ pasan** ← bloqueante

### Paso 0.4 — Validar integraciones

- [ ] Gmail: asesor recibió email de notificación HOT_LEAD en `realtygo33@gmail.com`
- [ ] Google Sheets: fila apareció en pestaña "Leads CHM v2"
- [ ] DB: `SELECT COUNT(*) FROM chm_leads_estado WHERE es_prueba = FALSE` no cambió
- [ ] DB: `SELECT COUNT(*) FROM chm_leads_estado WHERE es_prueba = TRUE` = 3 (más los de la suite)

**Decisión DÍA 0 → DÍA 1:**
- Todos los críticos ✅ → continuar
- Cualquier crítico ❌ → NO avanzar hasta resolver

---

## DÍA 1 — Prueba con tráfico interno controlado (10%)
**Objetivo:** Validar el flujo end-to-end con WhatsApp real, sin exponer a clientes reales.

### Estrategia de 10%

> Con un solo número de WhatsApp Business, no es posible hacer un split de tráfico transparente.
> El "10%" en este contexto = **testers internos únicos** (Ramiro + 1-2 personas de confianza).
> Los clientes reales siguen usando v1 hasta el DÍA 4.

### Paso 1.1 — Configurar webhook de prueba en Meta (número separado)

**Opción A (recomendada si hay número de prueba disponible):**
1. En Meta Business Suite → WhatsApp → Configuración del número de prueba
2. Cambiar webhook URL del número de prueba a la URL del webhook v2
3. Enviar mensajes desde los testers al número de PRUEBA de WA

**Opción B (si no hay número separado):**
1. Compartir la URL del webhook v2 directamente con testers internos
2. Los testers envían payloads simulados vía Postman/curl
3. NO cambiar nada en Meta hasta DÍA 4

- [ ] Estrategia definida (A o B) y documentada aquí: `__________`
- [ ] Al menos 2 testers internos confirmados

### Paso 1.2 — Ejecutar Grupos D, E, F, G de la suite

- [ ] Grupo D (6/6) — Trade-in
- [ ] Grupo E (8/8) — Validaciones (cédula, provincia, ingresos)
- [ ] Grupo F (6/6) — Recurrentes y memoria
- [ ] Grupo G (9/9) — Edge cases y robustez

### Paso 1.3 — Monitoreo cada 2h durante DÍA 1

```sql
-- Verificar errores en ejecuciones (correr en n8n o vía DB)
SELECT COUNT(*) AS leads_prueba,
       AVG(lead_score) AS score_promedio,
       COUNT(*) FILTER (WHERE handoff_activo) AS handoffs
FROM chm_leads_estado
WHERE created_at >= NOW() - INTERVAL '24 hours'
  AND es_prueba = FALSE;

-- Verificar que Quality Rating no cambió
SELECT quality_rating, created_at
FROM chm_meta_quality_log
ORDER BY created_at DESC LIMIT 5;
```

- [ ] 08:00 — revisión OK
- [ ] 10:00 — revisión OK
- [ ] 12:00 — revisión OK
- [ ] 14:00 — revisión OK
- [ ] 16:00 — revisión OK

**Criterio de rollback DÍA 1:** >2 errores críticos en 8h → ROLLBACK INMEDIATO (ver sección final)

---

## DÍA 2–3 — Rampa a 50%
**Objetivo:** Si DÍA 1 limpio, comenzar exposición real pero limitada.

### Paso 2.1 — Decisión de Go/No-Go

| Métrica | Umbral OK | Valor real | Estado |
|---------|-----------|-----------|--------|
| Errores críticos DÍA 1 | ≤ 2 | `___` | `___` |
| Quality Rating Meta | GREEN | `___` | `___` |
| Conversaciones completadas | ≥ 70% | `___` | `___` |
| Score promedio leads | ≥ 40/100 | `___` | `___` |

Si todas las filas = OK → avanzar. Si alguna falla → esperar 24h más en DÍA 1.

### Paso 2.2 — Cambio parcial de webhook en Meta (50%)

> Si Meta no soporta split nativo de webhook, el "50%" se logra así:
> - Hora pico AM (08:00–13:00): enviar clientes reales a v2 via número compartido manualmente
> - Hora pico PM (13:00–18:00): monitoreo continuo
> - El webhook de Meta sigue apuntando a v1; los testers prueban v2 en paralelo

**Cuando el equipo tenga confianza suficiente**, y solo con aprobación explícita de Ramiro:
1. Ir a Meta Business Suite → WhatsApp → Configuración → Webhooks
2. Cambiar la URL del webhook al endpoint v2
3. Verificar que los mensajes llegan a v2 (revisar logs n8n en tiempo real)

- [ ] Aprobación de Ramiro documentada (fecha/hora): `__________`
- [ ] Webhook Meta actualizado a v2
- [ ] 3 mensajes reales procesados correctamente por v2

### Paso 2.3 — Monitoreo de costos API

```bash
# Verificar gasto Gemini en Google Cloud Console
# Límite de alerta: US$ 3/día

# Verificar gasto Anthropic en console.anthropic.com
# Límite de alerta: US$ 1/día (solo fallback)
```

- [ ] Costo Gemini DÍA 2 < $3
- [ ] Costo Gemini DÍA 3 < $3
- [ ] Feedback del asesor recibido y documentado

### Paso 2.4 — Feedback del asesor humano

El asesor (`realtygo33@gmail.com`) revisa:
- ¿Los emails de HOT_LEAD son útiles? ¿Faltan datos?
- ¿El Lead Scoring refleja la realidad? (¿Leads VIP realmente son VIP?)
- ¿Las tarjetas de vehículo se ven bien en WhatsApp?
- ¿Hay preguntas de clientes que el bot no sabe responder?

Documentar aquí: `__________`

---

## DÍA 4–5 — 100% del tráfico
**Objetivo:** Cutover definitivo. v2 atiende a todos los clientes.

### Paso 4.1 — Cutover completo del webhook Meta

> Este es el momento de mayor riesgo. Tener el procedimiento de rollback impreso o visible.

1. Notificar al asesor: "Vamos a cambiar al bot nuevo en los próximos minutos"
2. Esperar ventana de baja actividad (recomendado: 13:00–15:00 hora dominicana)
3. En Meta Business Suite → WhatsApp → Configuración → Webhooks:
   - Cambiar URL: `https://realtygo-n8n.jk7rr3.easypanel.host/webhook/<path_v2>`
   - Verificar el token (debe coincidir con el configurado en el nodo Webhook v2)
4. Enviar mensaje de prueba desde un celular personal
5. Verificar en n8n que la ejecución del workflow v2 se dispara

- [ ] Hora del cutover anotada: `__________`
- [ ] Mensaje de prueba procesado correctamente
- [ ] Ejecución visible en n8n (logs en tiempo real)
- [ ] Workflow v1 ID `dx2UYPb09eRsIX0y` permanece **importado pero desactivado**

### Paso 4.2 — Monitoreo intensivo DÍA 4–5 (cada hora)

```sql
-- Dashboard rápido en la DB
SELECT
    COUNT(*)                                                         AS total_hoy,
    COUNT(*) FILTER (WHERE completado)                               AS completados,
    ROUND(100.0 * COUNT(*) FILTER (WHERE completado) / COUNT(*), 1) AS tasa_cierre,
    AVG(lead_score)::INT                                             AS score_prom,
    COUNT(*) FILTER (WHERE nivel_lead = 'HOT_LEAD')                  AS hot_leads,
    COUNT(*) FILTER (WHERE handoff_activo)                           AS handoffs
FROM chm_leads_estado
WHERE created_at >= CURRENT_DATE
  AND es_prueba = FALSE;
```

- [ ] Tasa de cierre ≥ 70%
- [ ] Sin Quality Rating YELLOW en `chm_meta_quality_log`
- [ ] Costos API dentro de límites
- [ ] Asesor no reporta quejas de clientes

---

## DÍA 6 — Estabilización y activación de crons
**Objetivo:** Activar automatizaciones secundarias; compartir dashboard.

### Paso 6.1 — Activar workflows de soporte

En n8n, activar uno a uno (esperar 2 min entre cada uno):

1. **Extractor V2** (ID `KVYcHGGbThYeCS3A`) — cron 10am/3pm/7pm AST
   - [ ] Activado
   - [ ] Primera ejecución manual exitosa (verificar `SELECT COUNT(*) FROM inventario_charlies`)

2. **Media Generator** (ID `WyhEc1QubF3V7CMs`) — webhook interno
   - [ ] Activado
   - [ ] Prueba con 1 vehículo real

3. **Trade-in Eval** — webhook interno
   - [ ] Activado

4. **Meta Health Check** (`09_WORKFLOW_META_HEALTH_CHECK.json`)
   - [ ] Importado si aún no está
   - [ ] Activado (cron cada 6h UTC)
   - [ ] Primera ejecución manual: verificar que llega Quality Rating GREEN

5. **Cron Resumen IA Diario** (`11_WORKFLOW_CRON_RESUMEN_IA.json`)
   - [ ] Importado si aún no está
   - [ ] Activado (cron 03:00 UTC = 23:00 AST)
   - [ ] `ANTHROPIC_API_KEY_AQUI` reemplazado con key real

### Paso 6.2 — Compartir dashboard con asesor

1. Configurar `DASHBOARD_TOKEN` real en `13_DASHBOARD_HTML.html` (reemplazar `CAMBIAR_ANTES_DE_DEPLOY`)
2. Subir el HTML a un servidor accesible (opción simple: GitHub Pages o EasyPanel static)
3. Enviar URL al asesor con instrucciones de uso

- [ ] Token configurado (NO publicar el token en ningún repo)
- [ ] Dashboard accesible desde celular del asesor
- [ ] Auto-refresh de 30s confirmado

---

## DÍA 7–9 — Cierre y evaluación
**Objetivo:** Confirmar éxito, limpiar v1, documentar lecciones.

### Paso 7.1 — Tabla de impacto v1 vs v2

Completar con datos reales del período post-cutover:

| Métrica | v1 (referencia) | v2.2 (real) | Delta |
|---------|----------------|-------------|-------|
| Tasa de cierre conversacional | — | `___` % | — |
| Score promedio de leads | — | `___` / 100 | — |
| HOT_LEADS por día | — | `___` | — |
| Handoffs que convirtieron | — | `___` % | — |
| Tiempo promedio de conversación | — | `___` min | — |
| Costo API por lead | — | US$ `___` | — |
| Vehículos actualizados/día | — | `___` | — |

### Paso 7.2 — Feedback formal del asesor

Reunión breve (30 min) o formulario con preguntas:
1. ¿Los leads que llegan son más calificados que antes?
2. ¿Las notificaciones por email son accionables?
3. ¿Hay tipos de preguntas que el bot no responde bien?
4. ¿El Dashboard es útil en el día a día?
5. Nota general del bot: ____/10

Feedback documentado: `__________`

### Paso 7.3 — Decisión final sobre workflow v1

- **Si métricas OK y sin incidentes:** eliminar workflow v1 ID `dx2UYPb09eRsIX0y`
  ```
  n8n → Workflows → seleccionar v1 → Delete
  ```
- **Si hay problemas residuales:** mantener v1 desactivado 1 semana más y resolver

- [ ] Decisión tomada: `[ ] Eliminado  [ ] Mantenido hasta ____`
- [ ] Si eliminado: confirmación en n8n que no aparece en la lista

### Paso 7.4 — Limpieza de datos de prueba

```sql
-- Ejecutar el bloque CLEANUP FINAL de operacion/14_DATOS_PRUEBA.sql
BEGIN;
DELETE FROM chm_trade_in_fotos    WHERE sender_phone IN ('18095550001','18095550002','18095550003');
DELETE FROM chm_exploraciones     WHERE sender_phone IN ('18095550001','18095550002','18095550003');
DELETE FROM chm_conversaciones_log WHERE sender_phone IN ('18095550001','18095550002','18095550003');
DELETE FROM chm_message_locks     WHERE sender_phone IN ('18095550001','18095550002','18095550003');
DELETE FROM chm_leads_estado      WHERE sender_phone IN ('18095550001','18095550002','18095550003');
DELETE FROM inventario_charlies   WHERE vehicle_id LIKE 'TEST%';
COMMIT;
SELECT 'Cleanup completado' AS estado;
```

- [ ] Datos de prueba eliminados
- [ ] `SELECT COUNT(*) FROM chm_leads_estado WHERE es_prueba = TRUE` = 0

### Paso 7.5 — Evento de seguimiento LUMENIA

Crear en Google Calendar:
- **Fecha:** 2026-06-09 (5 semanas post-launch) o 2026-08-10 para Q3
- **Título:** "Retomar proyecto LUMENIA Agent Customizable v2.3"
- **Descripción:** Resultados CHM v2.2 · Feedback asesor · Roadmap: voice notes, multi-tenant, takeover en vivo

- [ ] Evento creado

---

## CRITERIOS DE ROLLBACK

> Ejecutar rollback si **cualquiera** de las siguientes condiciones se cumple:

| # | Condición | Umbral | Cómo detectar |
|---|-----------|--------|---------------|
| R1 | Quality Rating Meta cae | A YELLOW o RED | `chm_meta_quality_log` o email de Meta Health Check |
| R2 | Tasa de cierre cae | < 70% en cualquier ventana de 4h | Query de monitoreo sección DÍA 4 |
| R3 | Errores críticos acumulados | > 5 en 24h | Logs de ejecución en n8n |
| R4 | Queja directa de cliente | Cualquiera | Asesor reporta por WhatsApp o email |
| R5 | Fallo de credencial | Cualquier API caída >15 min | Ejecución fallida en n8n + email `continueOnFail` |
| R6 | Costo API dispara | > US$ 5/día | Alertas en Google Cloud Console / Anthropic |

---

## PROCEDIMIENTO DE ROLLBACK — 5 MINUTOS MÁXIMO

> Imprimir o tener visible este bloque antes de cada fase crítica.

```
CRONÓMETRO: 00:00 — INICIO ROLLBACK
────────────────────────────────────────────────────────
PASO 1 [00:00 → 01:30] — Cambiar webhook en Meta
  1. Abrir Meta Business Suite en el teléfono o computador
  2. WhatsApp → Configuración → Webhooks
  3. Cambiar URL al endpoint del workflow v1:
     https://realtygo-n8n.jk7rr3.easypanel.host/webhook/<path_v1>
  4. Guardar

PASO 2 [01:30 → 02:30] — Verificar que v1 recibe tráfico
  1. Enviar mensaje de prueba desde celular personal
  2. Confirmar que n8n ejecuta el workflow v1 (no v2)
  3. Confirmar que el cliente recibe respuesta

PASO 3 [02:30 → 03:30] — Desactivar v2 en n8n
  1. n8n → workflow v2 Principal → Deactivate
  2. El workflow v1 ID dx2UYPb09eRsIX0y sigue activo

PASO 4 [03:30 → 04:30] — Notificar
  1. Email a realtygo33@gmail.com:
     Asunto: "Rollback CHM v2 → v1 ejecutado [FECHA HORA]"
     Cuerpo: motivo, pasos realizados, próxima acción
  2. Documentar el incidente en PROGRESO.md

PASO 5 [04:30 → 05:00] — Confirmar estabilidad
  1. Enviar 3 mensajes de prueba y verificar respuestas normales
  2. Registrar hora de fin de rollback

TIEMPO TOTAL OBJETIVO: < 5 minutos
────────────────────────────────────────────────────────
POST-ROLLBACK: Análisis antes de reintentar migración
  - ¿Cuál fue la causa raíz?
  - ¿Qué fix se necesita?
  - ¿Cuándo se reintenta? (mínimo 24h después del fix)
```

---

## LOG DE INCIDENTES

| Fecha | Tipo | Descripción | Resolución | Duración |
|-------|------|-------------|-----------|---------|
| — | — | — | — | — |

---

## FIRMAS DE APROBACIÓN POR FASE

| Fase | Responsable | Fecha/Hora | Aprobación |
|------|-------------|-----------|-----------|
| DÍA 0 — Suite interna 100% | Ramiro | `__________` | `[ ]` |
| DÍA 1 — Go/No-Go soft launch | Ramiro | `__________` | `[ ]` |
| DÍA 2 — Webhook Meta a 50% | Ramiro | `__________` | `[ ]` |
| DÍA 4 — Cutover 100% | Ramiro | `__________` | `[ ]` |
| DÍA 7 — Eliminar v1 | Ramiro | `__________` | `[ ]` |
