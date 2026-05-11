# 📋 CONTEXTO COMPLETO — PROYECTO CHM AGENT V2.2

**Para retomar en nuevo chat de Claude Opus 4.7**

**Fecha de creación:** 1 de mayo de 2026
**Owner:** Ramiro Hernández — RealtyGo / LUMENIA
**Status:** Entrega 1 completada (4 archivos), pendiente Entrega 2 y 3

---

## 🎯 INSTRUCCIONES PARA EL NUEVO CLAUDE

Cuando abras un chat nuevo:

1. Pega este documento completo como primer mensaje
2. Adjunta los 4 archivos generados de Entrega 1 (los tienes en Google Drive o local):
   - `00_BLUEPRINT_FINAL_V2.2.md`
   - `01_SCHEMA_SQL.sql`
   - `02_SYSTEM_PROMPT_CARLOS.txt`
   - `03_CATALOGO_MAESTRO.sql`
3. Dile: **"Retomemos el proyecto. Procede con la Entrega 2."**

---

## 👤 SOBRE EL USUARIO (RAMIRO)

- **Nombre:** Ramiro Hernández
- **Empresa:** RealtyGo (real estate, vehículos, seguros, legal/financiero)
- **Marca de IA:** LUMENIA
- **Ubicación:** Santiago de los Caballeros, República Dominicana
- **Comunicación preferida:** Directo, crítico, analítico. Sin validación vacía. Si una idea tiene fallo, decirlo de frente.
- **Idioma:** Español dominicano

## 🚗 EL PROYECTO

**Cliente:** Charlie's Motors
- Concesionario premium en Santiago, RD
- Av. Estrella Sadhalá #35, Cerros de Gurabo
- Lun-Sáb 8AM-6PM
- Web: charliesmotors.com
- Tel: 809-226-8364 / 809-430-3325

**Producto a construir:** Bot de WhatsApp v2.2 llamado "Carlos"
- Reemplaza al bot v1 actual que opera al ~75% de éxito
- Objetivo: llevarlo a >95% de éxito
- Recibe leads de campañas Meta Ads → WhatsApp Business
- Pre-califica clientes y los entrega al asesor humano

**Stack técnico:**
- n8n self-hosted en Hostinger VPS KVM2 (8GB RAM, 100GB disk, 15GB usados)
- PostgreSQL `db-charlies`
- WhatsApp Cloud API (Phone ID: 1091917837327456, WABA: 794979920327331)
- LLM principal: Gemini 3.1 Flash Lite
- LLM fallback: Claude Haiku 4.5
- URL n8n: https://realtygo-n8n.jk7rr3.easypanel.host
- Email asesor: realtygo33@gmail.com

---

## 📊 ESTADO ACTUAL DEL PROYECTO

### ✅ Completado (sesión actual)

1. **Análisis crítico exhaustivo** del bot v1 actual
2. **6 rondas de revisión iterativa** con Ramiro
3. **90 especificaciones definidas y validadas**
4. **4 archivos generados** (Entrega 1):
   - Blueprint maestro (~26KB)
   - Schema SQL completo (~31KB)
   - System Prompt de Carlos (~17KB)
   - Catálogo Maestro con 85 modelos (~27KB)
5. **Decisiones técnicas finalizadas:**
   - Modelo LLM: Gemini 3.1 Flash Lite + Claude Haiku fallback
   - Multimodal: audio + imagen
   - Dashboard básico Opción C en v2.2
   - Plataforma propia LUMENIA (Opción A) proyectada para v2.3
6. **Documento futuro guardado:** PROYECTO_FUTURO_LUMENIA_AGENT.md

### ⏳ Pendiente (próximas sesiones con Claude)

1. **Entrega 2:** 7 archivos técnicos
2. **Entrega 3:** 5 archivos de prompts para Claude Code
3. **Construcción real:** En Claude Code dividido en 4 fases

---

## 📋 LAS 90 ESPECIFICACIONES (RESUMEN)

### IDENTIDAD Y MODELOS LLM (1-7)
1. Bot se llama **Carlos** (a secas)
2. LLM primario: Gemini 3.1 Flash Lite
3. LLM fallback: Claude Haiku 4.5 (auto-switch si Gemini falla)
4. Multimodal: texto + audio + imagen
5. Tono: dominicano profesional, máx 3 líneas por mensaje
6. Manejo de jerga dominicana (manín, klk, guagua, yipeta, etc.)
7. Extracción robusta de cifras dominicanas (800 mil → 800000)

### FLUJO CONVERSACIONAL (8-26)
8. PASO 0: Bienvenida pregunta nombre
9. Si cliente abre con consulta directa, responder primero, capturar nombre después
10. PASO 1: Detección intención (directo, exploratorio, ambiguo, ubicación, handoff)
11. **Modo Directo:** 3 fotos + GIF + Video 20s + Card datos + 1 botón "¿Es este el que deseas?"
12. **Modo Exploratorio:** 3 cards consecutivas + bloque inferior con 3 botones
    - [Ver más opciones] [🏦 Quiero financiar uno] [🛒 Quiero comprar de contado]
13. Después de "Quiero financiar/comprar": pregunta "¿cuál te interesa más?"
14. Cuando se agotan opciones: 3 botones (comprar uno visto / financiar / agendar llamada)
15. PASO 3 — Trade-in: Sí/No
16. Trade-in fotos OPCIONALES con orden sugerido pero no obligatorio
17. Evaluación visual con reporte INTERNO al asesor (sin precios al cliente)
18. Límite 8 fotos en trade-in
19. PASO 4 — Método pago: CONTADO salta a paso 8, FINANCIAMIENTO continúa
20. PASOS 5-7B: Laboral, Ingresos, DataCrédito, Inicial (solo financiamiento)
21. PASO 8: Cédula + Provincia con mapeo sectores
22. **PASO 9: Cierre UN solo mensaje** (no 2) + botones [Más info] [Hablar con asesor]
23. Botón "Hablar con asesor" SOLO al final + horario preferido (Mañana/Tarde/Cualquiera)
24. Handoff por texto detectado por LLM (no regex)
25. NO captura tiempo de compra
26. NO captura VIN del trade-in

### CLIENTES RECURRENTES (27-29)
27. 3 tipos: Completado / Incompleto / Lejano (>6 meses)
28. Q&A para recurrentes con pregunta directa: responder primero, ofrecer continuar
29. Ventanas temporales: <30min continuar / 30min-6h preguntar / 6h-7d bienvenida / >7d lejano

### ARQUITECTURA Y BD (30-35)
30. Memoria PostgreSQL persistente
31. Tabla chm_leads_estado con paso actual + datos
32. Tabla chm_catalogo con auto-aprendizaje
33. Tabla chm_exploraciones para paginación
34. Catálogo maestro inicial 85 modelos con aliases
35. Búsqueda fuzzy con pg_trgm

### MEDIA Y EXTRACTOR (36-42)
36. Pre-generación de media en workflow separado
37. Por vehículo: 3 fotos + GIF (5 fotos) + Video MP4 20s
38. Storage: ~6 MB por vehículo, ~400 MB total
39. Extractor enriquecido (motor, transmisión, tracción, combustible, condición)
40. **Cron extractor: 10am, 3pm, 7pm** (3 veces al día)
41. Workflow Media Generator separado con queue y reintentos
42. Fallback: si falla GIF/Video, usa solo foto principal

### DASHBOARD V2.2 (43-47)
43. Dashboard HTML servido desde VPS, refresh 30s
44. Métricas: conversaciones activas, KPIs día, costos API, top consultados
45. Resumen IA diario por cron 11pm con Claude Haiku
46. Acceso por URL secreta (sin auth en v2.2)
47. NO takeover en vivo (eso para v2.3)

### SEGURIDAD Y ROBUSTEZ (48-56)
48. Rate limiting: máx 30 mensajes/min por sender_phone
49. Truncado: mensajes >500 caracteres
50. Try-catch robusto: JSON malformado → fallback Claude
51. Comandos reservados: /start, /reset, /help, "menu", "inicio"
52. Detección cliente confundido: 3+ preguntas similares → ofrecer asesor
53. Disclaimer privacidad una vez por cliente
54. Limpieza memoria PostgreSQL >90 días auto-delete
55. Campo es_prueba para excluir testers de analytics
56. Timeout post-cierre 48h

### NOTIFICACIONES (57-62)
57. Email a realtygo33@gmail.com para todos los leads completados
58. Email VIP destacado: 🔥 emoji + asunto urgente
59. Email con fotos de trade-in adjuntas
60. Email para "Agendar llamada" en exploratorio agotado
61. Email para handoff por texto
62. NO SMS — solo email

### GOOGLE SHEETS Y CRM (63-65)
63. Pestaña nueva: "Leads CHM v2"
64. 27 columnas finales (sin tiempo_compra, sin trade_in_vin)
65. Pilot CRM: mantener payload actual sin modificar

### MIGRACIÓN (66-69)
66. Webhook v2 separado del v1 actual
67. Soft launch: 10% → 50% → 100% del tráfico
68. Workflow v1 disponible 7 días post-switch para rollback
69. Pruebas en sandbox con números de prueba antes de producción

### CRONOGRAMA (70-75)
70. Fase 1: Preparación BD (Día 1)
71. Fase 2: Extractor enriquecido + Media Generator (Día 2-3)
72. Fase 3: Workflow principal + Workflow evaluación trade-in (Día 4-5)
73. Fase 4: Dashboard básico (Día 6)
74. Fase 5: Pruebas + soft launch + monitoreo (Día 7-9)
75. Total estimado: 7-10 días

### CORRECCIONES CRÍTICAS DEL ANÁLISIS (76-81)
76. Lock de concurrencia con PostgreSQL (chm_message_locks)
77. Vehículo de referencia desde imagen para "algo similar"
78. Workflow de evaluación con reintentos (Gemini → Claude → solo fotos)
79. Read tracking de mensajes (sent, delivered, read)
80. Google Maps location nativa cuando cliente pide dirección
81. Lead Scoring Dinámico 0-100

### LEAD SCORING Y EMAIL (82-85)
82. Reporte de scoring incluido en email del lead
83. Email consolidado por cliente (UN solo email con TODOS los reportes)
84. Sugerencias post-cierre (seguros, mantenimiento, garantía)
85. Comparativo de vehículos cuando cliente pide "cuál me conviene"

### PROTECCIÓN META Y CAMPAÑAS (86-90)
86. Solicitud de ubicación con captura de nombre + teléfono primero, después pregunta "¿vas a visitar?"
87. Workflow "Meta Health Check" cada 6h con alerta email si Quality Rating baja
88. Rate limiting global más estricto en horarios sensibles
89. Plan de contingencia documentado para suspensión Meta
90. Bot adaptado para alto volumen de Meta Ads (rate limiting global)

---

## 🏗️ ARQUITECTURA DE 4 CAPAS

```
CAPA 1 — ESTADO (PostgreSQL):
  • chm_leads_estado: paso actual + datos del lead
  • chm_catalogo: catálogo maestro con auto-aprendizaje
  • chm_exploraciones: tracking paginación
  • chm_trade_in_fotos: storage de fotos
  • chm_engagement_metrics: read tracking
  • chm_message_locks: concurrencia
  • chm_meta_quality_log: monitoreo Meta
  • chm_conversaciones_log: auditoría
  • inventario_charlies: stock enriquecido
  • n8n_chat_histories: memoria conversacional

CAPA 2 — NLU (Gemini 3.1 Flash Lite + fallback Claude):
  • Detecta intención
  • Extrae datos en JSON
  • Procesa multimodal (audio + imagen)
  • NO decide siguiente paso

CAPA 3 — LÓGICA DE NEGOCIO (n8n nodes determinísticos):
  • Decide siguiente paso del embudo
  • Valida cédula, nombre, provincia
  • Calcula Lead Score 0-100
  • Clasifica VIP/TIBIO/FRIO
  • Maneja concurrencia con locks

CAPA 4 — GENERACIÓN (templates + LLM controlado):
  • Mensajes con variables
  • Cards WhatsApp determinísticas
  • Botones interactivos
  • Pre-generación de GIF + Video
```

---

## 📦 ENTREGAS PLANIFICADAS

### ✅ ENTREGA 1 — COMPLETADA (4 archivos)

1. **`00_BLUEPRINT_FINAL_V2.2.md`** (~26 KB, 600 líneas)
   - Documento maestro completo
   - 90 especificaciones detalladas
   - Flujo conversacional completo
   - Arquitectura de 4 capas
   - Plan de migración día por día
   - KPIs esperados
   - Riesgos y mitigaciones

2. **`01_SCHEMA_SQL.sql`** (~31 KB, 500 líneas)
   - 8 tablas nuevas (chm_*)
   - ALTER de inventario_charlies (+15 columnas)
   - 6 funciones SQL (locks, búsqueda, fuzzy, auto-aprendizaje)
   - 4 vistas (dashboard, conversión, top vehículos, engagement)
   - Triggers automáticos
   - Índices GIN pg_trgm para búsqueda fuzzy

3. **`02_SYSTEM_PROMPT_CARLOS.txt`** (~17 KB, 500 líneas)
   - Identidad de Carlos
   - Tono dominicano profesional
   - Jerga dominicana (entender pero no usar)
   - Extracción de cifras dominicanas
   - Reglas de financiamiento (NUNCA "te financiamos", SIEMPRE "bancos aliados")
   - Validaciones (cédula RD, nombre, provincia)
   - Multimodal (audio + imagen)
   - 10 ejemplos de respuesta
   - Formato JSON output obligatorio

4. **`03_CATALOGO_MAESTRO.sql`** (~27 KB, 150 líneas)
   - 85 modelos con aliases
   - Marcas: Kia(12), Toyota(12), Mazda(9), BMW(10), Mercedes(8), Lexus(7),
     Geely(8), Jetour(7), Forthing(3), Bestune(3), Hyundai(7), Honda(6),
     Tesla(4), BYD(6), Ford(7), Volvo(3), Porsche(4), Maserati(3), JAC(3),
     Peugeot(5), Nissan(6), Chevrolet(4)

### ⏳ ENTREGA 2 — PENDIENTE (7 archivos)

5. **`04_CODIGO_NODOS.js`** — Código JS de 9 nodos n8n principales
6. **`05_WORKFLOW_PRINCIPAL.json`** — Workflow completo importable
7. **`06_WORKFLOW_EXTRACTOR_V2.json`** — Extractor enriquecido (10am/3pm/7pm)
8. **`07_WORKFLOW_MEDIA_GENERATOR.json`** — Generador GIF + Video con FFmpeg
9. **`08_WORKFLOW_EVALUACION_TRADEIN.json`** — Evaluación visual con reintentos
10. **`09_WORKFLOW_META_HEALTH_CHECK.json`** — Monitoreo Meta cada 6h
11. **`10_QUERIES_SQL.sql`** — Todas las queries SQL que usan los nodos

### ⏳ ENTREGA 3 — PENDIENTE (5 archivos para Claude Code)

12. **`14_PROMPT_FASE_1_FUNDACION.md`** — Extractor + Media Generator
13. **`15_PROMPT_FASE_2_AGENTE_PRINCIPAL.md`** — Workflow principal completo
14. **`16_PROMPT_FASE_3_AUXILIARES.md`** — Trade-in eval + Meta health + Dashboard
15. **`17_PROMPT_FASE_4_OPERACION.md`** — Pruebas + migración + README
16. **`18_GUIA_USO_CLAUDE_CODE.md`** — Configuración modelo, comandos, gestión sesiones

### ⏳ ENTREGA 4 — Operación (3 archivos finales)

17. **`11_PLAN_MIGRACION.md`** — Plan día por día con soft launch
18. **`12_SUITE_PRUEBAS.md`** — 45+ escenarios de prueba
19. **`13_DASHBOARD_HTML.html`** — Dashboard básico v2.2

---

## 🤖 ESTRATEGIA DE CONSTRUCCIÓN EN CLAUDE CODE

### Decisión definitiva: 4 prompts separados (NO un solo prompt)

**Razón:** El proyecto excede 200K tokens si se hace de un golpe. La calidad baja drásticamente después del 70% de contexto (context rot).

### Estructura de las 4 fases

```
SESIÓN 1: Fundación (Fase 1) — 1-2 horas
├─ Setup inicial (lee docs, crea PROGRESO.md)
├─ Construye Extractor v2 enriquecido
└─ Construye Media Generator
Tokens estimados: ~60k. Margen: 70%.

SESIÓN 2: Core del Agente (Fase 2) — 3-4 horas (LA MÁS LARGA)
├─ Construye Workflow Principal CHM Agent v2
├─ Configura los 9 nodos Code
└─ Pega system prompt en AI Agent
Tokens estimados: ~100k. Margen: 50%.

SESIÓN 3: Workflows Auxiliares (Fase 3) — 2 horas
├─ Construye Workflow Evaluación Trade-in
├─ Construye Workflow Meta Health Check
└─ Construye Dashboard HTML
Tokens estimados: ~70k. Margen: 65%.

SESIÓN 4: Operación y Pruebas (Fase 4) — 1 hora
├─ Suite de pruebas
├─ Datos de prueba
├─ Plan de migración detallado
└─ README final
Tokens estimados: ~50k. Margen: 75%.

TOTAL: 7-10 horas distribuidas en 4 sesiones
```

### Configuración de modelo en Claude Code

**Decisión definitiva:**
- **Modelo principal:** Sonnet 4.6 (claude-sonnet-4-6)
- **Modelo escalación:** Opus 4.7 (claude-opus-4-7)
- **Modelo validación:** Haiku 4.5 (claude-haiku-4-5)

**Uso de Opus 4.7 por fase:**

| Fase | Uso de Opus | Momentos específicos |
|------|-------------|----------------------|
| Fase 1 | ~5% | Solo si hay bug raro |
| **Fase 2** | **~25%** | **Análisis arquitectónico inicial, Decisor de Paso, Lead Scoring, debugging complejo** |
| Fase 3 | ~10% | Sistema de reintentos Trade-in, parsing Meta Graph API |
| Fase 4 | <5% | Casi cero, Sonnet basta |

**Comandos clave:**
```bash
/model            # Ver modelo actual
/model opus       # Cambiar a Opus 4.7
/model sonnet     # Volver a Sonnet 4.6 (default)
/model haiku      # Cambiar a Haiku 4.5
/clear            # Limpiar contexto entre fases
/compact          # Compactar manualmente
/cost             # Ver costo de la sesión
/context          # Ver uso de tokens
```

**Regla de oro:** Si Sonnet falla 2 veces seguidas en la misma tarea → cambiar a Opus → resolver → volver a Sonnet.

---

## 🛡️ DECISIONES IMPORTANTES TOMADAS

### Sobre LLMs
- ✅ Gemini 3.1 Flash Lite (más barato, más rápido, mejor calidad que 2.5 Flash)
- ✅ Claude Haiku 4.5 como fallback automático
- ❌ NO usar OpenAI ni otros (mantenerse en ecosistema Google + Anthropic)

### Sobre Multimodal
- ✅ Audio: mantener (ya existe en v1)
- ✅ Imagen: agregar con casos limitados (vehículo + trade-in)
- ❌ NO video (caso de uso casi nulo)
- ❌ NO documentos PDF (v2.3)
- ❌ NO Voice Notes de Carlos (v2.3 — proyecto futuro documentado)

### Sobre Dashboard
- ✅ Opción C básica HTML en v2.2 (rápido, simple, sin auth)
- ✅ Opción A propia LUMENIA proyectada para v2.3 (multi-tenant vendible)
- ❌ NO usar Chatwoot (Frankenstein, marca diluida)

### Sobre Trade-in
- ✅ Evaluación visual con IA, reporte INTERNO al asesor
- ✅ Reporte tipo: "lo que se ve" (golpes, abolladuras, kilometraje, gomas)
- ✅ NO precios al cliente (asesor verbal cuando llame)
- ✅ Fotos OPCIONALES, máximo 8
- ✅ Email al asesor con fotos adjuntas

### Sobre Botones
- ✅ Botón "Hablar con asesor" SOLO al final del flujo
- ✅ Eliminar botones intermedios "Hablar con asesor"
- ✅ Horario preferido al final: Mañana / Tarde / Cualquier hora
- ✅ Cierre institucional UN solo mensaje (no 2)

### Sobre Meta Protection
- ✅ Workflow Meta Health Check cada 6h
- ✅ Email alerta si Quality Rating baja
- ✅ Plan de contingencia documentado
- ❌ NO SMS (solo email)
- ❌ NO dashboard alert visual de Quality Rating
- ❌ NO opt-out automático

---

## ⚠️ RIESGOS DOCUMENTADOS

| Riesgo | Probabilidad | Mitigación |
|--------|--------------|------------|
| Meta suspende número | 10-15%/año | Meta Health Check + plan contingencia |
| Costos API escalan | Baja | Alerta a $100/mes |
| Catálogo desactualizado | Media | Auto-aprendizaje extractor |
| Media no se genera | Media | Workflow separado + fallback foto principal |
| Cliente abusa | Media | Rate limiting estricto |
| Caída Gemini API | Baja | Fallback Claude Haiku automático |
| Concurrencia mensajes | Real | Lock PostgreSQL chm_message_locks |

### Sobre Meta WhatsApp
**Razones por las que pueden suspender el número:**
- Quality Rating bajo (causa #1)
- Mensajes proactivos sin template (NO aplica, no usamos templates)
- Tasa alta de Block/Report
- Volumen anormal en poco tiempo
- Contenido prohibido (financiamiento sin claridad → mitigado con "bancos aliados")

**Tu cuenta está verificada.** Riesgo bajo.

---

## 📍 INFRAESTRUCTURA Y CREDENCIALES

### VPS Hostinger
- KVM2, 8GB RAM, 100GB disco (15GB usados)
- EasyPanel + Docker
- n8n self-hosted

### URLs y endpoints
- n8n: https://realtygo-n8n.jk7rr3.easypanel.host
- Webhook v1 actual: /webhook/whatsapp-charlies-motors
- Webhook v2 nuevo: /webhook/whatsapp-charlies-motors-v2
- Charlie's Motors web: https://charliesmotors.com

### IDs y credenciales
- WhatsApp Phone ID: 1091917837327456
- WABA ID: 794979920327331
- Workflow v1 ID: dx2UYPb09eRsIX0y
- Email asesor: realtygo33@gmail.com
- DB: db-charlies (PostgreSQL en VPS)

### Directorio de trabajo Claude Code
- `/e/DESPTO/Documents/CLAUDIO_N8N_WORKFLOW BUILDER`

---

## 💬 ESTILO DE COMUNICACIÓN DE RAMIRO

**Preferencias confirmadas:**
- Directo, crítico, analítico
- Sin validación vacía
- Si una idea tiene fallo, decirlo de frente
- Tablas para comparaciones
- Listas para pasos discretos
- Prosa para análisis
- Bloques de código para JSON/SQL
- Sin emojis decorativos excesivos
- Marco dominicano (DGII, TSS, RD$)
- Optimizar costos siempre

**Frases que Ramiro usa:**
- "USA", "PROCEDE", "GENERA"
- Preguntas directas tipo "¿qué crees?"
- Pide "análisis crítico" frecuentemente
- Quiere ver pros/contras antes de decidir

---

## 🎬 PRÓXIMOS PASOS INMEDIATOS

**Cuando retomes el chat nuevo, dile a Claude:**

```
Hola Claude. Retomemos el proyecto CHM Agent v2.2.

Adjunto:
1. Este documento de contexto completo (CONTEXTO_CHM_V22.md)
2. Los 4 archivos de Entrega 1 (Blueprint, Schema SQL, System Prompt, Catálogo)

Status: Entrega 1 completada. Pendiente Entrega 2 (workflows técnicos)
y Entrega 3 (prompts para Claude Code).

Procede con la Entrega 2: 7 archivos técnicos
(workflows JSON, código JS de nodos, queries SQL).
```

Claude leerá el contexto + los 4 archivos y arrancará la Entrega 2 inmediatamente.

---

## 📚 PROYECTOS PARALELOS DOCUMENTADOS

### 1. LUMENIA Agent Customizable (v2.3 futuro)
- Plataforma SaaS multi-tenant
- Bot WhatsApp customizable por cliente
- Verticales: dental, talleres, restaurantes, salones, real estate, legal, retail
- Stack: Next.js + Hono + PostgreSQL + Clerk + Socket.IO
- Pricing: $49 / $99 / $199 / $599 USD/mes
- Documento: PROYECTO_FUTURO_LUMENIA_AGENT.md (ya generado)

### 2. Voice Notes de Carlos (v2.3 futuro)
- Carlos responde con notas de voz generadas por IA
- ElevenLabs Pro $99/mes (calidad premium español dominicano)
- A/B testing texto vs voz
- Voice cloning posible (clonar voz de Charlie's dueño)

### 3. Plataforma propia LUMENIA Dashboard (v2.3)
- Reemplaza dashboard básico v2.2
- Multi-tenant, vendible a otros clientes con bots
- Ver progreso CHM v2.2 estable primero

---

## 🔄 ITERACIONES Y RECORDATORIOS

**Recordatorio de Ramiro para sí mismo:**
- 6 de mayo de 2026, 9:00 AM: Retomar proyecto LUMENIA Agent Customizable
- Crear evento en Google Calendar
- Guardar PROYECTO_FUTURO_LUMENIA_AGENT.md en Drive

**Acción pendiente antes de empezar a construir:**
1. Backup completo del VPS y db-charlies
2. Crear pestaña "Leads CHM v2" en Google Sheet existente
3. Decidir si enriquecer Pilot CRM (recomendación: dejarlo igual)

---

## 📊 IMPACTO ESPERADO POST-IMPLEMENTACIÓN

| Métrica | v1 actual | v2.2 esperado |
|---------|-----------|---------------|
| Tasa de éxito conversación | ~75% | 92-95% |
| Tasa de cierre completo | ~60% | 85%+ |
| Loops de bienvenida | 10-15% | <2% |
| Tags filtradas al cliente | 5% | 0% |
| Tiempo promedio cierre | 4-6 min | 3-4 min |
| Leads VIP/día | baseline | +30% |
| Calidad UX | 4/10 | 9/10 |
| Costo API mensual | ~$2 | ~$5 |

---

## ⚙️ PROBLEMAS RESUELTOS DEL V1

El bot v1 actual fallaba por:
1. ❌ Memoria RAM (memoryBufferWindow → cambiar a memoryPostgresChat)
2. ❌ Query SQL débil (ILIKE '%X%')
3. ❌ Prompt saturado de 380 líneas con 9 protocolos superpuestos
4. ❌ Sin catálogo maestro
5. ❌ LLM hace toda la lógica
6. ❌ Sin estado persistente
7. ❌ Tags filtradas al cliente

**Todos resueltos en v2.2 con la arquitectura de 4 capas.**

---

## 🎯 FLUJO RESUMIDO DE 11 PASOS

```
PASO 0: Bienvenida (Carlos pregunta nombre, salvo consulta directa)
PASO 1: Detección intención (5 categorías: saludo/directa/exploratoria/ambiguo/ubicación/handoff)
PASO 2A Directo: 3 fotos+GIF+Video+Card+botón "¿Es este?"
PASO 2B Exploratorio: 3 cards paginadas + 3 botones bloque inferior
PASO 3: Trade-in [Sí/No] + sub-flujo fotos opcionales
PASO 4: Método pago [Contado→salta a 8 / Financiamiento→continúa]
PASOS 5-7B: Laboral, Ingresos, DataCrédito, Inicial (solo financiamiento)
PASO 8: Cédula+Provincia con mapeo sectores (Gurabo→Santiago, etc)
PASO 9: Cierre UN solo mensaje + CM-XXXX + botones finales
Post-cierre: sugerencias [Seguros][Mantenimiento][Garantía]
```

---

**FIN DEL CONTEXTO**

Este documento contiene TODO lo necesario para que un Claude nuevo retome
el proyecto exactamente donde quedó, sin perder ninguna decisión, especificación
o detalle técnico.

Total de tokens estimados de este documento: ~12,000
