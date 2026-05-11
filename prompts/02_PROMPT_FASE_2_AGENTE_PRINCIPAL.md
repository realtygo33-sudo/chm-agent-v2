# PROMPT FASE 2 — AGENTE PRINCIPAL (Workflow CHM Carlos)

**Modelo recomendado:** `Sonnet 4.6` para construcción base
**Modelo crítico:** `Opus 4.7` para 4 momentos específicos (ver abajo)
**Comando inicial:** `/clear` luego `/model sonnet`
**Duración estimada:** 3-4 horas (LA MÁS LARGA)
**Tokens estimados:** ~100k (margen 50%)
**Objetivo:** Workflow principal funcional con los 9 nodos Code, system prompt cargado, BD conectada, listo para pruebas.

---

## ⚠️ REGLA CRÍTICA DE MODELO

Cambia a **Opus 4.7** (`/model opus`) en estos 4 momentos exactos:

| Momento | Por qué Opus |
|---------|--------------|
| **2.1 — Análisis arquitectónico inicial** | Decisión de orden de nodos, manejo de concurrencia, separación de responsabilidades |
| **2.4 — Nodo "Decisor de Paso"** | Lógica determinística que reemplaza al LLM, debe ser perfecta |
| **2.6 — Nodo "Lead Scoring"** | Algoritmo 0-100 con ponderación, errores aquí distorsionan VIP/TIBIO/FRÍO |
| **2.9 — Debugging de bugs raros** | Si algo se rompe y Sonnet falla 2 veces |

Después de cada uno: `/model sonnet` de inmediato.

---

## INSTRUCCIONES PARA PEGAR EN CLAUDE CODE

```
Retomamos el proyecto CHM Agent v2.2. Fase 2: AGENTE PRINCIPAL.

Esta es LA FASE CRÍTICA. Aquí construimos el workflow que reemplaza
al bot v1 actual (que opera al ~75% de éxito). Objetivo: >95%.

═══════════════════════════════════════════════════
PASO 2.0 — VERIFICACIÓN PRE-CONSTRUCCIÓN
═══════════════════════════════════════════════════

Antes de empezar, valida:
- Fase 1 cerrada (Extractor + Media Generator funcionando)
- inventario_charlies tiene datos enriquecidos
- Las 8 tablas chm_* existen
- chm_catalogo tiene 85 modelos

Si algo falta, DETENTE y avísame.

═══════════════════════════════════════════════════
PASO 2.1 — ANÁLISIS ARQUITECTÓNICO INICIAL ⚠️ OPUS
═══════════════════════════════════════════════════

[Ramiro va a cambiar a /model opus AQUÍ antes de mandarte este paso]

Antes de generar nada, produce:

A. Diagrama en pseudocódigo del flujo del workflow principal
   desde webhook entrante hasta envío de respuesta WhatsApp,
   con los 9 nodos Code en orden y sus inputs/outputs.

B. Tabla de los 9 nodos Code con:
   - Nombre del nodo
   - Responsabilidad única
   - Input esperado
   - Output esperado
   - Tablas SQL que toca

C. Análisis de concurrencia: cómo se usa chm_message_locks para
   evitar race conditions cuando el mismo cliente manda 3
   mensajes en 2 segundos.

D. Análisis crítico: ¿hay algo del Blueprint v2.2 que NO se
   pueda implementar limpio en n8n? Si lo hay, dilo ahora.

NO escribas código todavía. Solo el análisis.

═══════════════════════════════════════════════════
PASO 2.2 — ESTRUCTURA BASE DEL WORKFLOW (Sonnet)
═══════════════════════════════════════════════════

[Volver a /model sonnet]

Genera 05_WORKFLOW_PRINCIPAL.json con:

- Webhook v2: /webhook/whatsapp-charlies-motors-v2
  (separado del v1 — NO toques el v1)
- Webhook verifier para Meta (GET con hub.challenge)
- Splitter por tipo: text / audio / image / interactive
- Rate limiter: máx 30 mensajes/min por sender_phone
  (consulta chm_message_locks)
- Truncado: si message > 500 chars, recorta y avisa
- Comandos reservados handler: /start, /reset, /help, "menu", "inicio"

Aún sin lógica de pasos. Solo el "esqueleto" del workflow.

═══════════════════════════════════════════════════
PASO 2.3 — CONFIGURACIÓN DEL AI AGENT NODE (Sonnet)
═══════════════════════════════════════════════════

- Nodo "AI Agent" con Gemini 3.1 Flash Lite como primario.
- Pega el contenido de 02_SYSTEM_PROMPT_CARLOS.txt en el system prompt.
- Memory: memoryPostgresChat conectado a n8n_chat_histories
  (NO uses memoryBufferWindow — fue uno de los bugs del v1).
- Output: JSON estructurado obligatorio (intencion, datos_extraidos,
  confianza, observaciones).
- Fallback automático: si Gemini falla 2 veces consecutivas,
  switch a Claude Haiku 4.5.
- Multimodal: soporta text + audio (transcripción) + imagen.

═══════════════════════════════════════════════════
PASO 2.4 — NODO "DECISOR DE PASO" ⚠️ OPUS
═══════════════════════════════════════════════════

[Ramiro va a cambiar a /model opus AQUÍ]

Este nodo es CRÍTICO. Reemplaza la lógica que en v1 hacía el LLM
(y por eso fallaba).

Reglas:
- Input: estado actual del lead (paso, datos), output del AI Agent
  (intención, datos extraídos), tipo de mensaje.
- Output: SIGUIENTE_PASO determinístico + acción a ejecutar.

Casos a cubrir:
1. Cliente nuevo → PASO 0 (bienvenida + nombre)
2. Cliente abre con consulta directa → responder + capturar nombre después
3. Cliente recurrente <30min → continuar donde quedó
4. Cliente recurrente 30min-6h → preguntar si continuar
5. Cliente recurrente 6h-7d → bienvenida nueva
6. Cliente recurrente >7d → "lejano", reset parcial
7. Cliente >6 meses → reset completo
8. Cliente en PASO 2A (directo) y dice "no es ese" → volver a PASO 1
9. Cliente en PASO 2B (exploratorio) y pide "ver más" → paginar
10. Cliente en PASO 2B y se agotan opciones → 3 botones de salida
11. Cliente en PASO 3 (trade-in) y dice "Sí" sin fotos → opcionalmente fotos
12. Cliente en PASO 4 elige "Contado" → saltar a PASO 8
13. Cliente en PASO 4 elige "Financiamiento" → continuar 5-7B
14. Cliente pide "hablar con asesor" en cualquier paso → handoff
15. Cliente pide ubicación → enviar Google Maps + capturar nombre/tel
16. Cliente confundido (3+ preguntas similares) → ofrecer asesor
17. Cliente en post-cierre <48h → sugerencias (seguros/mantenimiento/garantía)
18. Comando reservado /reset → limpiar estado, volver a PASO 0

Genera el código JS del nodo Code completo, con tabla de transiciones.

═══════════════════════════════════════════════════
PASO 2.5 — NODOS DE NEGOCIO (Sonnet)
═══════════════════════════════════════════════════

[Volver a /model sonnet]

Construye los nodos restantes:

- Nodo "Validador Cédula RD": valida formato XXX-XXXXXXX-X y
  algoritmo de dígito verificador dominicano.
- Nodo "Mapeo Provincia/Sector":
  • Gurabo, Cerros de Gurabo → Santiago
  • Pekín, La Otra Banda → Santiago
  • Tabla completa en 10_QUERIES_SQL.sql
- Nodo "Búsqueda Vehículo":
  • Match exacto por marca+modelo+año
  • Match fuzzy con pg_trgm si no hay exacto (similitud >0.6)
  • Si ambigüedad → top 3 candidatos al cliente
- Nodo "Paginación Exploratoria":
  • Lee chm_exploraciones por sender_phone
  • Devuelve next batch de 3 vehículos
  • Marca cuando se agotan opciones

═══════════════════════════════════════════════════
PASO 2.6 — NODO "LEAD SCORING DINÁMICO" ⚠️ OPUS
═══════════════════════════════════════════════════

[Cambiar a /model opus AQUÍ]

Algoritmo 0-100 con ponderación:

Componentes (suman 100):
- Intención (0-20): directo=20, exploratorio=12, ambiguo=5
- Datos completos (0-25): cédula+nombre+provincia+ingresos+laboral
- Engagement (0-20): respuestas rápidas, sin abandono, lectura mensajes
- Capacidad financiera (0-20): inicial vs precio, ingresos vs cuota
- Trade-in (0-15): tiene=15, sin=0

Clasificación final:
- 80-100 → VIP 🔥 (email destacado urgente)
- 50-79 → TIBIO (email normal)
- 0-49 → FRÍO (email simple)

Genera el código JS del nodo Code con la fórmula explícita y casos
de prueba (5 perfiles ejemplo con scoring esperado).

═══════════════════════════════════════════════════
PASO 2.7 — GENERADORES DE OUTPUT WHATSAPP (Sonnet)
═══════════════════════════════════════════════════

[Volver a /model sonnet]

- Nodo "Cards Builder Directo":
  3 fotos + GIF + Video 20s + Card datos + 1 botón "¿Es este?"
- Nodo "Cards Builder Exploratorio":
  3 cards consecutivas + bloque inferior con 3 botones
- Nodo "Botones Finales":
  [Más info] [Hablar con asesor] + horario preferido (Mañana/Tarde/Cualquiera)
- Nodo "Google Maps Location":
  Envío nativo location WhatsApp para Av. Estrella Sadhalá #35
- Todos generan JSON Meta Cloud API válido — usa HTTP Request, NO
  el nodo de WhatsApp Business Cloud (en v1 ese tuvo problemas con
  interactive buttons).

═══════════════════════════════════════════════════
PASO 2.8 — NOTIFICACIONES Y CRM (Sonnet)
═══════════════════════════════════════════════════

- Email a realtygo33@gmail.com:
  • UN solo email consolidado por lead (NO uno por evento)
  • Asunto urgente con 🔥 si VIP
  • Adjunta fotos trade-in si hubo
  • Incluye reporte de Lead Scoring
- Google Sheets append a pestaña "Leads CHM v2" (27 columnas)
- Pilot CRM payload: mantener el del v1 sin cambios
- Read tracking: actualiza chm_engagement_metrics con sent/delivered/read

═══════════════════════════════════════════════════
PASO 2.9 — INTEGRACIÓN Y PRUEBAS (Sonnet → Opus si bugs)
═══════════════════════════════════════════════════

- Integra todos los nodos en 05_WORKFLOW_PRINCIPAL.json final.
- Genera 04_CODIGO_NODOS.js con el código JS de los 9 nodos
  separado en secciones, comentado.
- Genera 10_QUERIES_SQL.sql con TODAS las queries que usan los nodos.
- Importa el workflow en n8n y verifica que cargue sin errores.
- NO lo actives todavía. Lo activamos en Fase 4.

═══════════════════════════════════════════════════
ENTREGA FINAL DE FASE 2
═══════════════════════════════════════════════════

Reporta:

A. ✅/❌ de cada paso 2.0 → 2.9
B. Tabla de los 9 nodos con su LOC (líneas de código)
C. Cualquier especificación del Blueprint que no se pudo cumplir
   y por qué (si las hay)
D. Lista de credenciales n8n necesarias
E. Comandos /cost y /context al cierre
F. 3 escenarios de prueba que recomiendas correr antes de Fase 3

NO avances a Fase 3 sin mi confirmación explícita.

Procede.
```

---

## CUÁNDO ESCALAR/DESESCALAR EL MODELO

```
INICIO       → /model sonnet
PASO 2.1     → /model opus       (análisis arquitectónico)
PASO 2.2-2.3 → /model sonnet
PASO 2.4     → /model opus       (Decisor de Paso)
PASO 2.5     → /model sonnet
PASO 2.6     → /model opus       (Lead Scoring)
PASO 2.7-2.8 → /model sonnet
PASO 2.9     → /model sonnet (o /model opus si hay bug raro)
CIERRE       → /cost
```

## CHECKLIST DE CIERRE DE FASE 2

- [ ] `05_WORKFLOW_PRINCIPAL.json` importa limpio en n8n.
- [ ] `04_CODIGO_NODOS.js` tiene los 9 nodos comentados.
- [ ] `10_QUERIES_SQL.sql` tiene todas las queries usadas.
- [ ] Memory configurada como `memoryPostgresChat` (NO buffer).
- [ ] Fallback Gemini → Claude Haiku probado.
- [ ] Decisor de Paso cubre los 18 casos.
- [ ] Lead Scoring testeado con 5 perfiles ejemplo.
- [ ] PROGRESO.md actualizado.
- [ ] `/cost` registrado.

Cuando los 9 estén marcados → pasa al Prompt Fase 3.
