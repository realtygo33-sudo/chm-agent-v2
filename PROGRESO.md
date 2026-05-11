# PROGRESO CHM AGENT V2.2

## Estado general
- Fase 0 (Setup): [x] ✅ 2026-05-02
- Fase 1 (Fundación — Extractor + Media Generator): [x] ✅ 2026-05-02 (COMPLETADA)
- Fase 2 (Agente Principal): [x] ✅ 2026-05-02 (COMPLETADA)
- Fase 3 (Auxiliares — Trade-in eval + Meta Health + Dashboard): [x] ✅ 2026-05-02 (COMPLETADA)
- Fase 4 (Operación — Pruebas + Migración + README): [x] ✅ 2026-05-02 (COMPLETADA)

---

## Decisiones técnicas confirmadas
- **DB name real:** `realtygo` (NO `db-charlies` — ese es el nombre del contenedor)
- **DB host:** `realtygo_db-charlies:5432`
- **WhatsApp:** HTTP Request nodes, NO el nodo nativo de n8n (problemas con interactive buttons)
- **Memory n8n:** `memoryPostgresChat` SIEMPRE, NUNCA `memoryBufferWindow`
- **LLM primario:** Gemini 3.1 Flash Lite | **Fallback:** Claude Haiku 4.5
- **JSON nodos:** De a UNO a la vez para evitar freezing en n8n
- **Modelo default:** Sonnet 4.6 | Escalación: Opus 4.7 | Trivial: Haiku 4.5
- **Catálogo real:** 137 modelos (22 marcas), NO 85
- **SplitInBatches v3 en n8n v1.123.21:** output[0] = señal "done", output[1] = items del batch (INVERSO a la doc)
- **HTTP Request v4.1:** NO forwardea campos de input — usar `$('NodoAnterior').item.json.campo` en el Code node siguiente
- **COUNT() de Postgres:** devuelve string → castear con `parseInt()` o usar `typeValidation: "loose"` en nodo IF

---

## Bugs encontrados y resueltos

| # | Bug | Causa | Fix |
|---|-----|-------|-----|
| 1 | URL inventario 404 | `/inventario` no existe | Cambiado a `https://charliesmotors.com/vehiculos/` |
| 2 | 0 URLs extraídas | Patrón regex buscaba `/vehiculo/` (sin ?) | Nuevo patrón: `/detalle-vehiculo/?id=\d+` |
| 3 | marca/modelo/anio NULL | H1 genérico "Detalle vehículo" capturado | Selector `h1[style*="margin-bottom"]` + fallbacks |
| 4 | vehicle_id NULL | HTTP Request v4 no forwardea `vehicle_url` | `$('Split Batches (5)').item.json.vehicle_url` + form action fallback |
| 5 | Upsert insertaba 0 | CTE WHERE matcheaba NULL = NULL (falso) | Guards explícitos: `$1 IS NOT NULL AND vehicle_id = $1` |
| 6 | Extractor en 394ms, 0 inserts | Split Batches output[0]/[1] invertidos en n8n v1.123.21 | Swap de conexiones: output[1] → Fetch Vehicle Detail |
| 7 | IF node "Wrong type: string" | COUNT() Postgres devuelve string, IF esperaba number | `parseInt($json.total_pendientes)` + `typeValidation: "loose"` |

---

## Auditoría post-Fase-4 (2026-05-03)

| # | Issue | Causa | Fix aplicado |
|---|-------|-------|--------------|
| C9 | Columna `inventario_charlies.disponible` faltante | Schema v2.1 sin columna usada por Q4/Q5/Q6 | `00_PATCH_POST_AUDIT.sql` aplicado: `ADD COLUMN disponible BOOLEAN DEFAULT TRUE` + índice parcial |
| C10 | `chm_leads_estado.datos_lead` JSONB sin DEFAULT/NOT NULL | Schema sin constraints | Patch: `SET DEFAULT '{}'::jsonb` + `SET NOT NULL` + índice GIN |
| C11 | `n13 PG: Rate Count` con cast string→number frágil | COUNT() devuelve string | Query reescrita: `SELECT COUNT(*)::integer AS msg_count` |
| C14 | Switch n32 con `fallbackOutput: "none"` | Sin ruta fallback | `fallbackOutput: 0` (ruta `text`) |
| C15 | 4 intenciones sin enum values | Descripciones genéricas | Tabla en system prompt enriquecida con `EMPLEADO/DUENO/INDEPENDIENTE`, `EXCELENTE/REGULAR/PROBLEMAS`, etc. |
| C16 | `liberar_lock($1, $2)` con 2 params, función toma 1 | Schema declara `liberar_lock(p_sender_phone VARCHAR)` | n17 + n47: query → `SELECT liberar_lock($1)` con array de 1 elemento |
| C6 | Placeholder `PEGAR_SYSTEM_PROMPT_AQUI` en n24/n28 | Pendiente Fase 2 | System prompt completo (18,857 chars) insertado en ambos nodos |
| A1.1 | Lazy match `\{[\s\S]*?\}` en cleanup de mensaje | Borraría llaves del texto | Cleanup ahora usa string-replace del bloque JSON extraído (no regex) |
| A1.2 | Lookups muertos `mensaje_carlos`/`response_message`/`mensaje` | Keys que el system prompt NO produce | 3 líneas eliminadas, lógica simplificada |
| A2 | `...item.datos_lead` spread sin parse defensivo | Si llega como string, spread no funciona | n45: parse defensivo con try/catch antes del spread |
| A3 | `datos.duracion_minutos` siempre 0 | Campo nunca calculado | n19: expone `created_at_ts`. n45: calcula `_duracion_min` vía `$('Code: Load Lead State')` |
| A4 | HTTP nodes sin timeout | Risk de hang infinito en WhatsApp API | 7 HTTP nodes (n16,n33,n37,n39,n40,n43,n44): `options.timeout: 15000` |
| A5 | Postgres nodes sin timeout | Risk de hang en queries lentas | 9 PG nodes: `options.connectionTimeout: 10` |

**Falsos positivos del audit:**
- C12 + C13: "lock leak en Skip/Status path" → el lock se adquiere DESPUÉS de esos IFs en n10, no hay leak.
- A1: "doble escape en regex markdown" → es escape JSON correcto (`\\s` en JSON → `\s` en JS).
- C15 (parcialmente): las 15 intenciones SÍ estaban listadas; valor agregado al enriquecer enum values.

**Pendientes del audit (NO aplicados):**
- [x] ~~C1–C8: Credenciales reales~~ → Asignadas 2026-05-05: Gemini (`L8Hq82g6EO0WOzhS`), Anthropic (`SdzDNTp2jxEcZrcY`), WA Bearer (`VjS0nBfyxa3gNj3C`, 7 nodos), Gmail (`5HSt1I4oP4X94GyA`), Sheets (`kQBpnMFdNNDEs5iS`), PG Memory (`mmfh11Zh1Hs0M63N`). SPREADSHEET_ID_AQUI → `1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ` ✅
- M1: Lead Scoring → ya implementado en n45, pendiente verificar persistencia a DB en UPSERT n46.
- M2: Recurrentes sin branch diferenciado → diseño pendiente.
- M3: Audio sin transcripción → implementación pendiente.
- **Sesión-timestamp en Lead Scoring** (Fase posterior): añadir `datos_lead.session_started_ts` al reactivar lead recurrente para que penalización -8pts por duración aplique a sesión actual, no a vida total del lead.

---

## Pendientes críticos
- [x] ~~FFmpeg instalado~~ → v6.1.1 en contenedor n8n ✅
- [x] ~~inventario_charlies existe~~ → Confirmado en DB realtygo ✅
- [x] ~~Aplicar `docs/01_SCHEMA_SQL_v2.1.sql`~~ → Schema aplicado. Columna `datos_lead JSONB NOT NULL DEFAULT '{}'` agregada y verificada 2026-05-02 ✅
- [x] ~~Aplicar `docs/03_CATALOGO_MAESTRO.sql` en la DB realtygo~~ → 168 filas activas (137 seed + 31 auto-aprendidas por Extractor) ✅ 2026-05-05
- [x] ~~Crear credencial `realtygo_postgres`~~ → ID: `mmfh11Zh1Hs0M63N` ✅
- [x] ~~Importar `06_WORKFLOW_EXTRACTOR_V2.json`~~ → ID: `KVYcHGGbThYeCS3A` ✅
- [x] ~~Importar `07_WORKFLOW_MEDIA_GENERATOR.json`~~ → ID: `WyhEc1QubF3V7CMs` ✅
- [x] ~~Verificar URL del inventario~~ → `https://charliesmotors.com/vehiculos/` ✅
- [x] ~~Extractor ejecutado y verificado~~ → 75 vehículos, todos los campos ✅
- [ ] Crear pestaña "Leads CHM v2" en Google Sheets (ID: 1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ)
- [ ] Media Generator probado con vehículos reales (pendiente activación manual)

---

## Log de sub-pasos completados

### Fase 0 — Setup
- [x] Lectura completa: CONTEXTO_CHM_V22.md
- [x] Lectura completa: 00_BLUEPRINT_FINAL_V2.2.1.md
- [x] Lectura completa: 01_SCHEMA_SQL_v2.1.sql
- [x] Lectura completa: 02_SYSTEM_PROMPT_CARLOS_v2.1.txt
- [x] Lectura completa: 03_CATALOGO_MAESTRO.sql
- [x] PROGRESO.md creado
- [x] Resumen A-G entregado
- [x] 11 issues validados ✅

### Fase 2 — Agente Principal ✅ COMPLETADA 2026-05-02
- [x] `04_CODIGO_NODOS.js` generado — 9 implementaciones JS (N1-N9)
- [x] `05_WORKFLOW_PRINCIPAL.json` generado — **50 nodos**, active: false
  - Entry/Routing: Webhook GET/POST, Parse & Route, Skip/Status/Lock/Rate guards
  - AI Stack: Gemini 2.0 Flash Lite + Claude Haiku 4.5 fallback + memoryPostgres
  - Decisor de Paso: 18 casos determinísticos (sin LLM en routing)
  - Route Classifier → Switch 6 salidas (text/vehicle/explore/datos/location/handoff)
  - Response Branches: vehicle cards, explore pagination, cédula validator, location, handoff
  - Post-processing: Lead Scoring (100pts, 5 componentes) → CTE UPSERT → Release Lock → Gmail → GSheets
  - Credentials pending: GEMINI_CRED_ID, ANTHROPIC_CRED_ID, WA_BEARER_CRED_ID, GMAIL_CRED_ID, GSHEETS_CRED_ID
  - System prompt pending: pegar `docs/02_SYSTEM_PROMPT_CARLOS_v2.1.txt` en n24 y n28

**Pendientes post-importación:**
- [ ] Importar `05_WORKFLOW_PRINCIPAL.json` en n8n (NO activar)
- [ ] Asignar las 5 credenciales faltantes
- [ ] Pegar system prompt completo en AI Agent (Gemini) n24 y AI Agent (Haiku fallback) n28
- [ ] Actualizar SPREADSHEET_ID_AQUI con el ID real del Google Sheet
- [ ] `10_QUERIES_SQL.sql` pendiente (queries auxiliares de reportes)

---

### Fase 1 — Fundación ✅ COMPLETADA 2026-05-02
- [x] `00_ROLLBACK_SCHEMA.sql` generado (script de emergencia)
- [x] Schema SQL v2.1 listo (01_SCHEMA_SQL_v2.1.sql + 03_CATALOGO_MAESTRO.sql) — pendiente aplicar
- [x] `06_WORKFLOW_EXTRACTOR_V2.json` generado e importado (13 nodos)
- [x] `07_WORKFLOW_MEDIA_GENERATOR.json` generado e importado (13 nodos)
- [x] Credencial `realtygo_postgres` creada y verificada (ID: mmfh11Zh1Hs0M63N)
- [x] URL inventario corregida → `https://charliesmotors.com/vehiculos/`
- [x] 7 bugs del Extractor diagnosticados y resueltos
- [x] Extractor ejecutado exitosamente → **75 vehículos** en DB con todos los campos:
  - marca ✅ | modelo ✅ | anio ✅ | precio_usd ✅ | vehicle_id ✅
  - motor ✅ | transmision ✅ | traccion ✅ | combustible ✅ | condicion ✅
  - fotos_extra ✅ (75/75 con fotos)

---

## Archivos generados
| Fase | Archivo | Estado |
|------|---------|--------|
| 0 | PROGRESO.md | ✅ |
| 1 | n8n-workflows/00_ROLLBACK_SCHEMA.sql | ✅ |
| 1 | n8n-workflows/06_WORKFLOW_EXTRACTOR_V2.json | ✅ |
| 1 | n8n-workflows/07_WORKFLOW_MEDIA_GENERATOR.json | ✅ |
| 2 | n8n-workflows/04_CODIGO_NODOS.js | ✅ |
| 2 | n8n-workflows/05_WORKFLOW_PRINCIPAL.json | ✅ 50 nodos |
| 2 | n8n-workflows/10_QUERIES_SQL.sql | ✅ 12 queries (Q1-Q12) |
| 3 | n8n-workflows/08_WORKFLOW_EVALUACION_TRADEIN.json | ✅ 17 nodos |
| 3 | n8n-workflows/09_WORKFLOW_META_HEALTH_CHECK.json | ✅ 12 nodos |
| 3 | n8n-workflows/11_WORKFLOW_CRON_RESUMEN_IA.json | ✅ 7 nodos |
| 3 | operacion/13_DASHBOARD_HTML.html | ✅ 525 líneas, token configurable |
| 4 | operacion/11_PLAN_MIGRACION.md | ✅ DÍA 0-9, rollback 5min, criterios R1-R6 |
| 4 | operacion/12_SUITE_PRUEBAS.md | ✅ 50 escenarios, 7 grupos, 24 críticos |
| 4 | operacion/14_DATOS_PRUEBA.sql | ✅ 5 vehículos, 3 leads, 7 msgs, 3 fotos trade-in |
| 4 | README.md | ✅ Arquitectura ASCII, setup completo, operación, costos |
| 4 | operacion/15_REPORTE_GOLIVE.md | ✅ Veredicto CONDICIONAL · A-F entregados |

---

## Infraestructura (referencia rápida)
| Parámetro | Valor |
|-----------|-------|
| n8n URL | https://realtygo-n8n.jk7rr3.easypanel.host |
| DB name | realtygo |
| DB host | realtygo_db-charlies:5432 |
| WhatsApp Phone ID | 936140748825047 |
| Workflow v1 ID | dx2UYPb09eRsIX0y ⚠️ NO TOCAR |
| Workflow Extractor V2 ID | KVYcHGGbThYeCS3A (inactivo) |
| Workflow Media Generator ID | WyhEc1QubF3V7CMs (inactivo) |
| Workflow Trade-in Eval ID | 5xldmbjOOuR7FBsm (inactivo) |
| Workflow Meta Health Check ID | xKVHgICuimqbDAsj (inactivo) |
| Workflow Cron Resumen IA ID | qDnYGfocXJQgoIzV (inactivo) |
| Workflow Principal v2 ID | MkbbyCUccrh0hpQP (inactivo) |
| Credential Postgres ID | mmfh11Zh1Hs0M63N |
| Sheets ID | 1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ |
| Email asesor | realtygo33@gmail.com |
| VPS | Hostinger KVM2 — 8GB RAM, 95.8GB disk |
