# 🏎️ CHARLIE'S MOTORS V2.2 — BLUEPRINT FINAL DEFINITIVO

**Versión:** 2.2.1 (revisión crítica pre-construcción)
**Fecha:** 1 de mayo de 2026
**Autor:** Ramiro Hernández (RealtyGo / LUMENIA) + Claude Opus 4.7
**Bot:** Carlos — Asesor Virtual de Charlie's Motors
**Origen del tráfico:** Campañas Meta Ads → WhatsApp Business
**Total de especificaciones:** 90

---

## 📝 CHANGELOG v2.2.1 vs v2.2

Revisión crítica antes de iniciar Fase 1 en Claude Code. Se corrigieron
desalineaciones entre Blueprint, Schema y System Prompt:

- **FIX 1 (Schema):** idempotencia — todos los CREATE INDEX/TRIGGER ahora son rerunable
- **FIX 2 (Schema):** `resolver_modelo()` ahora hace fuzzy matching case-insensitive
- **FIX 3 (Schema):** `resolver_modelo()` no devuelve duplicados (`UNION + DISTINCT ON`)
- **FIX 4 (System Prompt):** enum de intenciones consistente — `trade_in_fotos` agregado al enum
- **FIX 5 (Blueprint):** sección Google Sheets actualizada — nombres reales del schema (31 cols, no 27)
- **FIX 9 (Schema):** `adquirir_lock()` ahora respeta el parámetro `p_timeout_seconds`
- **ADD (Schema):** CHECK constraints en `clasificacion`, `nivel_lead`, `lead_score`, `quality_rating`, `direccion`
- **ADD (Schema):** columna `duracion_minutos` GENERATED para Google Sheets
- **ADD (Schema):** notas explícitas sobre timezone para crons (AST = UTC-4)
- **ADD (Blueprint):** clarificación de redundancia `clasificacion` (legacy 3 niveles) vs `nivel_lead` (granular 4 niveles)

Los archivos afectados son `01_SCHEMA_SQL.sql` (v2.1) y `02_SYSTEM_PROMPT_CARLOS.txt` (v2.1).
El catálogo `03_CATALOGO_MAESTRO.sql` no requiere cambios técnicos pero contiene
137 modelos en lugar de los 85 declarados originalmente (más cobertura, no es bug).

## 🔧 INFRAESTRUCTURA REAL CONFIRMADA (2026-05-01)

Datos verificados durante el setup del proyecto en VS Code/Claude Code.
Estos valores son los reales de producción y deben usarse en TODOS los workflows:

### Base de datos PostgreSQL

| Parámetro | Valor real |
|-----------|------------|
| **Database name** | `realtygo` ⚠️ (NO `db-charlies` — ese es solo el nombre del contenedor en EasyPanel) |
| **Internal Host** | `realtygo_db-charlies` |
| **Internal Port** | `5432` |
| **User** | `postgres` |
| **EasyPanel project** | `realtygo` |
| **EasyPanel service** | `db-charlies` (postgres) |

### Google Sheets

| Parámetro | Valor real |
|-----------|------------|
| **Spreadsheet ID** | `1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ` |
| **URL** | `https://docs.google.com/spreadsheets/d/1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ/edit` |
| **Pestaña v2 (NUEVA, vacía)** | `Leads CHM v2` ✅ Creada el 2026-05-01 |
| **Pestaña v1 (NO TOCAR)** | `Leads Charlies Motors` (66 filas de pruebas internas) |
| **Pestaña Resumen v1** | `📊 Resumen` |

### WhatsApp Cloud API

| Parámetro | Valor real |
|-----------|------------|
| **Phone Number ID** | `936140748825047` |
| **NO modificar credenciales en Fase 1** | ⚠️ Solo Fase 2 toca esto |

### n8n self-hosted

| Parámetro | Valor real |
|-----------|------------|
| **URL** | `https://realtygo-n8n.jk7rr3.easypanel.host` |
| **EasyPanel admin** | `https://jk7rr3.easypanel.host/` |
| **VPS** | Hostinger KVM2 (8GB RAM, 95.8GB disk, 12.7% usado al 2026-05-01) |

### Backups

| Parámetro | Estado |
|-----------|--------|
| **Backup automático configurado** | ✅ Diario 2am AST, retention 7, Local Disk |
| **Primer backup manual ejecutado** | ✅ 2026-05-01 — `Backup database` exitoso |
| **Pendiente post-go-live** | Configurar Storage externo (Backblaze B2 gratis 10GB) |

### Estado del v1 actual

⚠️ **IMPORTANTE:** Los 66 leads en `Leads Charlies Motors` son **datos de prueba interna** generados por Ramiro y su equipo, **NO son clientes reales**. El bot v1 NO está procesando tráfico real de producción. Esto da más libertad técnica para la migración a v2.2.

---

## 🎯 OBJETIVO DEL PROYECTO

Llevar el agente WhatsApp de Charlie's Motors del **~75% de éxito actual** al **>95%** mediante:

1. Rediseño del flujo conversacional con 2 modos (directo + exploratorio)
2. Arquitectura de 4 capas (estado, NLU, lógica, generación)
3. Memoria persistente PostgreSQL
4. Cards interactivas WhatsApp con foto + GIF + Video
5. Sistema multimodal (audio + imagen)
6. Evaluación visual de trade-in con IA
7. Lead scoring dinámico 0-100
8. Sistema de clientes recurrentes
9. Read tracking para analytics
10. Monitoreo proactivo de Quality Rating de Meta
11. Dashboard básico de operación

---

## 📋 RESUMEN DE 90 ESPECIFICACIONES

### IDENTIDAD Y MODELOS LLM (1-7)
1. Bot se llama **Carlos** (asesor virtual de Charlie's Motors)
2. Cerebro primario: **Gemini 3.1 Flash Lite**
3. Cerebro fallback: **Claude Haiku 4.5** (auto-switch si Gemini falla)
4. Multimodal: texto + audio (mantener) + imagen (vehículo + trade-in)
5. Tono: dominicano profesional, máx 3 líneas por mensaje
6. Manejo de jerga dominicana (manín, klk, guagua, yipeta, etc.)
7. Extracción robusta de cifras dominicanas

### FLUJO CONVERSACIONAL (8-26)
8. **Paso 0:** Bienvenida con Carlos, pregunta nombre
9. Si cliente abre con consulta directa, responder consulta primero, capturar nombre después
10. **Paso 1:** Detección de intención (6 categorías: directo, exploratorio, ambiguo/typo, ubicación, handoff, saludo)
11. **Modo Directo:** 3 fotos + GIF + Video 20s + Card datos + url_web + botón "¿Es este el que deseas?"
12. **Modo Exploratorio:** 3 cards consecutivas + bloque inferior con 3 botones
13. Después de "Quiero financiar/comprar" en exploratorio: pregunta "¿cuál te interesa más?"
14. Cuando se agotan opciones: 3 botones (comprar uno visto / financiar / agendar llamada)
15. **Paso 3 — Trade-in:** Sí/No con sub-flujo
16. Trade-in fotos OPCIONALES con orden sugerido pero no obligatorio
17. Evaluación visual con reporte INTERNO al asesor (sin precios al cliente)
18. Límite 8 fotos en trade-in
19. **Paso 4 — Método de pago:** Contado salta a paso 8, Financiamiento continúa
20. **Pasos 5-7B:** Laboral, Ingresos, DataCrédito, Inicial (solo financiamiento)
21. **Paso 8:** Cédula + Provincia con mapeo sectores
22. **Paso 9:** Cierre institucional UN solo mensaje + botones [Más info] [Hablar con asesor]
23. Botón "Hablar con asesor" SOLO al final + horario preferido
24. Handoff por texto detectado por LLM (no regex)
25. NO captura tiempo de compra
26. NO captura VIN del trade-in

### CLIENTES RECURRENTES (27-29)
27. 3 tipos: Completado / Incompleto / Lejano (>6 meses)
28. Q&A para recurrentes con pregunta directa: responder primero, ofrecer continuar
29. Ventanas temporales: <30min, 30min-6h, 6h-7d, >7d

### ARQUITECTURA Y BD (30-35)
30. Memoria PostgreSQL persistente
31. Tabla `chm_leads_estado` con paso actual + datos
32. Tabla `chm_catalogo` con auto-aprendizaje
33. Tabla `chm_exploraciones` para paginación
34. Catálogo maestro inicial ~80 modelos con aliases
35. Búsqueda fuzzy con pg_trgm

### MEDIA Y EXTRACTOR (36-42)
36. Pre-generación de media en workflow separado
37. Por vehículo: 3 fotos + GIF (5 fotos) + Video MP4 20s
38. Storage: ~6 MB por vehículo, ~400 MB total
39. Extractor enriquecido con marca, modelo, año, motor, transmisión, tracción, combustible
40. **Cron extractor: 10am, 3pm, 7pm** (3 veces al día)
41. Workflow Media Generator con queue y reintentos
42. Fallback: si falla GIF/Video, usa solo foto principal

### DASHBOARD V2.2 (43-47)
43. Dashboard HTML servido desde VPS, refresh 30s
44. Métricas: conversaciones activas, KPIs día, costos API, top consultados
45. Resumen IA diario por cron 11pm con Claude Haiku
46. Acceso por URL secreta (sin auth en v2.2)
47. NO takeover en vivo (eso para v2.3)

### SEGURIDAD Y ROBUSTEZ (48-56)
48. Rate limiting: máx 30 mensajes/min por sender_phone
49. Truncado: mensajes >500 caracteres se cortan (log completo)
50. Try-catch robusto: JSON malformado → fallback Claude
51. Comandos reservados: /start, /reset, /help → reset paso 1
52. Detección cliente confundido: 3+ preguntas similares → ofrecer asesor
53. Disclaimer privacidad una vez por cliente
54. Limpieza memoria PostgreSQL >90 días auto-delete
55. Campo `es_prueba` para excluir testers de analytics
56. Timeout post-cierre 48h

### NOTIFICACIONES (57-62)
57. Email a `realtygo33@gmail.com` para todos los leads completados
58. Email VIP destacado: 🔥 emoji + asunto urgente
59. Email con fotos de trade-in adjuntas
60. Email para "Agendar llamada" en exploratorio agotado
61. Email para handoff por texto
62. NO SMS — solo email

### GOOGLE SHEETS Y CRM (63-65)
63. Pestaña nueva: "Leads CHM v2"
64. 31 columnas finales (sin tiempo_compra, sin trade_in_vin; ver tabla detallada abajo)
65. Pilot CRM: mantener payload actual sin modificar

### MIGRACIÓN (66-69)
66. Webhook v2 separado del v1 actual
67. Soft launch: 10% → 50% → 100% del tráfico
68. Workflow v1 disponible 7 días post-switch para rollback
69. Pruebas en sandbox con números de prueba antes de producción

### CRONOGRAMA (70-75)
70. Fase 1: Preparación BD (Día 1)
71. Fase 2: Extractor enriquecido + Media Generator (Día 2-3)
72. Fase 3: Workflow principal + workflow evaluación trade-in (Día 4-5)
73. Fase 4: Dashboard básico (Día 6)
74. Fase 5: Pruebas + soft launch + monitoreo (Día 7-9)
75. Total estimado: 7-10 días

### CORRECCIONES CRÍTICAS DEL ANÁLISIS FINAL (76-81)
76. Lock de concurrencia con PostgreSQL (chm_message_locks)
77. Vehículo de referencia desde imagen para "algo similar"
78. Workflow de evaluación con reintentos (Gemini → Claude → solo fotos)
79. Read tracking de mensajes (sent, delivered, read)
80. Google Maps location nativa cuando cliente pide dirección
81. Lead Scoring Dinámico 0-100

### LEAD SCORING Y EMAIL CONSOLIDADO (82-85)
82. Reporte de scoring incluido en email del lead
83. Email consolidado por cliente (UN solo email con TODOS los reportes)
84. Sugerencias post-cierre (seguros, mantenimiento, garantía)
85. Comparativo de vehículos cuando cliente pide "cuál me conviene"

### PROTECCIÓN META Y CAMPAÑAS ADS (86-90)
86. Solicitud de ubicación con captura de nombre + teléfono primero, después pregunta "¿vas a visitar?"
87. Workflow "Meta Health Check" cada 6h con alerta email si Quality Rating baja
88. Rate limiting global más estricto en horarios sensibles
89. Plan de contingencia documentado para suspensión Meta
90. Bot adaptado para alto volumen de Meta Ads (rate limiting global 100 msg/min)

---

## 🏗️ ARQUITECTURA DE 4 CAPAS

```
┌─────────────────────────────────────────────────────────────┐
│  CAPA 1: ESTADO (PostgreSQL)                                │
│  • chm_leads_estado: paso actual + datos del lead           │
│  • chm_catalogo: catálogo maestro con auto-aprendizaje      │
│  • chm_exploraciones: tracking paginación exploratoria      │
│  • chm_trade_in_fotos: storage de fotos del trade-in        │
│  • chm_engagement_metrics: read tracking                    │
│  • chm_message_locks: concurrencia                          │
│  • chm_meta_quality_log: monitoreo Meta                     │
│  • inventario_charlies: stock enriquecido                   │
│  • n8n_chat_histories: memoria conversacional               │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│  CAPA 2: NLU (Gemini 3.1 Flash Lite + fallback Claude)     │
│  • Detecta intención (consulta directa, exploratorio,       │
│    handoff, recurrente, trade-in, etc.)                     │
│  • Extrae datos en JSON estructurado                        │
│  • Procesa multimodal (audio + imagen)                      │
│  • NO decide siguiente paso (eso lo hace n8n)               │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│  CAPA 3: LÓGICA DE NEGOCIO (n8n nodes determinísticos)      │
│  • Decide siguiente paso del embudo                         │
│  • Valida cédula, nombre, provincia                         │
│  • Calcula Lead Score 0-100                                 │
│  • Clasifica VIP/TIBIO/FRÍO                                 │
│  • Detecta handoff humano                                   │
│  • Limpia tags antes de enviar                              │
│  • Maneja concurrencia con locks                            │
└─────────────────────────────────────────────────────────────┘
                            ↓
┌─────────────────────────────────────────────────────────────┐
│  CAPA 4: GENERACIÓN (templates + LLM controlado)            │
│  • Mensajes con variables {nombre}, {modelo}, etc.          │
│  • Cards de WhatsApp determinísticas                        │
│  • Botones interactivos pre-definidos                       │
│  • Pre-generación de GIF + Video en cron                    │
└─────────────────────────────────────────────────────────────┘
```

---

## 🗺️ FLUJO CONVERSACIONAL COMPLETO

### PASO 0: Bienvenida

**Trigger:** Primer mensaje del cliente o sesión expirada (>48h sin actividad post-cierre)

**Lógica de bienvenida:**

```
SI cliente NUEVO:
   "¡Hola! Soy Carlos, tu asesor virtual de Charlie's Motors 🚗

    Para ayudarte mejor, ¿cuál es tu nombre?"

SI cliente NUEVO + abre con consulta directa:
   [Procesar consulta primero]
   "Por cierto, ¿cuál es tu nombre? Para personalizar la atención."

SI cliente RECURRENTE_COMPLETADO:
   "¡Hola de nuevo, {nombre}! 👋
    En tu última consulta te interesó el {vehiculo} (referencia: {codigo}).
    ¿En qué te puedo ayudar hoy?"
   [🔄 Seguir consulta] [🆕 Nueva consulta] [👤 Hablar con asesor]

SI cliente RECURRENTE_INCOMPLETO:
   "¡Hola de nuevo, {nombre}! 👋
    En nuestra conversación anterior estábamos viendo el {vehiculo},
    pero no llegamos a terminar. ¿Continuamos o prefieres empezar algo nuevo?"
   [▶️ Continuar] [🆕 Nueva consulta] [👤 Hablar con asesor]

SI cliente RECURRENTE_LEJANO (>6 meses):
   "¡Hola de nuevo, {nombre}! 👋
    Ha pasado un tiempo ({X meses}). Tu consulta anterior fue sobre
    el {vehiculo}. ¿Sigue siendo de tu interés o buscas otra cosa?"
   [✅ Sigo interesado] [🆕 Busco otra cosa]
```

---

### PASO 1: Detección de Intención

LLM clasifica el mensaje del cliente en 6 categorías:

```
1. SALUDO_NOMBRE         → guardar nombre, ir a Paso 2
2. CONSULTA_DIRECTA      → vehículo específico, ir a modo directo
3. CONSULTA_EXPLORATORIA → criterio (precio/tipo/etc), ir a modo exploratorio
4. AMBIGUO/TYPO          → confirmar
5. SOLICITUD_UBICACION   → flujo especial de ubicación
6. HANDOFF_HUMANO        → activar handoff
```

---

### PASO 2A: Modo Directo (vehículo específico)

**Cuando el cliente menciona modelo + año específico:**

```
1. Bot envía 3 fotos consecutivas del vehículo
2. Bot envía GIF animado (5 fotos con movimiento)
3. Bot envía video MP4 de 20 segundos
4. Bot envía CARD con datos:

   🚗 Kia Sportage 2026
   💰 Precio: USD $32,990
   🔧 Motor 2.0L | Automática | 4x4
   🔗 Ver ficha completa: charliesmotors.com/...

   [¿Es este el que deseas?]
```

Si tap "¿Es este el que deseas?":
- Sistema registra `vehiculo_interes`
- → PASO 3 (trade-in)

---

### PASO 2B: Modo Exploratorio (búsqueda por criterio)

**Cliente dice:** "Tienen vehículos menos de 25k" / "Qué SUV tienen" / "Algo eléctrico"

```
1. LLM extrae filtros: {precio_max, precio_min, segmento, combustible, traccion}
2. Función SQL buscar_inventario_exploratorio() devuelve top 3
3. Sistema registra IDs en chm_exploraciones
4. Bot envía 3 cards consecutivas con:

   🚗 Kia Soluto 2024 - USD $19,500
   🔧 1.4L | Manual | Delantera
   [Quiero este auto]

5. Después de las 3 cards, bloque inferior:

   "¿Quieres ver más opciones?"
   [👀 Ver más opciones] [🏦 Quiero financiar uno] [🛒 Quiero comprar de contado]
```

**Si tap "Ver más opciones":**
- Sistema busca siguientes 3 con `excluir_ids = vehiculos_vistos`
- Si no quedan más → ofrece "Agendar llamada con asesor"

**Si tap "Quiero financiar/comprar":**
- Bot: "¿Cuál de los que viste te interesa más?"
- Botones con nombres de los últimos 3 mostrados
- Cliente elige → registra vehiculo_interes
- → PASO 3 (trade-in)

**Cuando se agotan TODAS las opciones:**

```
"Pedro, esas son todas las opciones que tenemos en inventario que
coinciden con tu búsqueda."

"¿Te interesa alguna de las que viste?"
[🛒 Quiero comprar uno que vi] [🏦 Precalificar en el banco]
[📞 Agendar llamada con asesor]
```

**Si tap "Agendar llamada":**
- Bot pide nombre + teléfono (si no los tiene)
- Bot confirma "Un asesor te llamará al {tel} lo antes posible. ⚡"
- Email automático al asesor con histórico de búsqueda

---

### PASO 3: Trade-in con evaluación visual opcional

```
Bot: "¿Tienes algún vehículo para dar como parte de pago?"
[Sí, tengo uno] [No, solo compra]
```

**Si "Sí, tengo uno":**

```
Bot: "¡Perfecto! Compárteme la marca, modelo y año de tu vehículo."

Cliente: "Toyota Corolla 2018"

Bot: "Excelente. ¿Te gustaría enviarme algunas fotos del vehículo?

      📸 Esto nos permite hacer una pre-evaluación visual y que el
      asesor llegue con una tasación más precisa.

      💡 Las fotos ideales son: frente, lateral, trasera, interior,
      tablero (con km) y motor. Pero con las que puedas mandar está bien."

[📸 Enviar fotos] [⏭️ Continuar sin fotos]
```

**Si tap "Enviar fotos":**

```
Bot: "Perfecto. Mándame las fotos por aquí mismo. Cuando termines,
      escribe 'listo' o presiona el botón."
[✅ Ya envié todas]

[Cliente envía 1-8 fotos]

Bot: "¡Recibí X fotos! El asesor las revisará junto con tu información
      cuando te contacte."

[En paralelo: Workflow Evaluación Trade-in (asíncrono)]
   - Intento 1: Gemini Vision genera reporte
   - Si falla → Intento 2: Claude Haiku Vision
   - Si falla → Email al asesor con fotos sin reporte automático

→ PASO 4
```

**Si tap "Continuar sin fotos":**

```
Bot: "Sin problema. El asesor podrá tasarlo directamente cuando lo veas con él."
→ PASO 4
```

**Si "No, solo compra":**

```
→ PASO 4
```

---

### PASO 4: Método de pago

```
Bot: "¿Cómo planeas pagarlo, {nombre}?"
[💵 Pago de contado] [🏦 Financiamiento]
```

**Si CONTADO:**
- Salta directo a PASO 8 (datos personales)
- Clasificación VIP automática

**Si FINANCIAMIENTO:**
- Continúa a PASO 5

---

### PASOS 5-7B: Pre-calificación (solo si financiamiento)

```
PASO 5 — Situación laboral:
  [👔 Empleado] [🏢 Dueño negocio] [💼 Independiente]

PASO 6 — Ingresos mensuales (lista interactiva):
  • Menos de RD$30,000
  • RD$30,000 - 50,000
  • RD$50,000 - 80,000
  • Más de RD$80,000

PASO 7 — DataCrédito:
  [✅ Excelente] [⚠️ Regular] [❌ Con problemas]

PASO 7B — Inicial disponible:
  Bot: "¡Entendido! ¿Con cuánto dispones para la inicial?
        Puedes indicarme el monto en pesos o el porcentaje."
  [Respuesta libre — LLM extrae]
```

---

### PASO 8: Datos personales

```
Bot: "¡Casi terminamos, {nombre}! Para enviar tu solicitud al asesor,
      ¿podrías compartirme tu cédula y provincia?

      (Opcional, pero ayuda a agilizar)"
```

Validaciones:
- Cédula: 11 dígitos, no secuencias obvias
- Provincia: mapeo automático sectores → provincia

---

### PASO 9: Cierre Institucional (UN solo mensaje)

```
"¡Listo, Marcos! Hemos completado tu pre-calificación 🎉

Código de referencia: CM-7842
Un asesor te contactará en menos de 2 horas.

¡Cuadramos pronto! 🚗"

[ℹ️ Más información] [📞 Hablar con asesor]
```

**Si tap "Hablar con asesor":**

```
Bot: "Por supuesto. ¿En qué horario prefieres que te llame?"
[🌅 Mañana] [☀️ Tarde] [🕐 Cualquier hora]

Bot: "¡Listo, Marcos! Un asesor te llamará al {tel} en horario de {horario}. ⚡"

[Email al asesor con horario preferido]
```

**En paralelo (siempre):**
- Email consolidado al asesor con todo (datos + scoring + reporte trade-in + conversación)
- Update Pilot CRM
- Update Google Sheets

---

### Sugerencias post-cierre (después del PASO 9)

```
Bot: "🎁 Mientras esperas la llamada, te puede interesar:
      - Información de seguros para tu Sportage
      - Servicio de mantenimiento incluido
      - Opciones de garantía extendida

      ¿Quieres que te envíe info de algo?"

[🛡️ Seguros] [🔧 Mantenimiento] [📋 Garantía] [No, gracias]
```

---

## 🎯 LEAD SCORING DINÁMICO 0-100

### Algoritmo

```javascript
function calcularScore(lead, eventos) {
  let score = 0;

  // SEÑALES POSITIVAS
  if (lead.modo_inicial === 'directo' && lead.vehiculo_anio) score += 20;
  if (lead.consulta_directa_inicial) score += 15;
  if (lead.fotos_trade_in_enviadas > 0) score += 25;
  if (lead.tiempo_respuesta_promedio < 30) score += 10;
  if (lead.duracion_minutos < 5 && lead.completado) score += 20;
  if (lead.metodo_pago === 'CONTADO') score += 30;
  if (lead.es_recurrente_completado) score += 40;
  if (lead.inicial_porcentaje >= 30) score += 20;
  if (lead.credito === 'EXCELENTE') score += 15;
  if (lead.ingresos === 'mas_80k') score += 15;

  // SEÑALES NEGATIVAS
  if (eventos.abandono_a_mitad) score -= 30;
  if (eventos.preguntas_repetidas >= 3) score -= 15;
  if (eventos.solicito_asesor_inmediato) score -= 10;
  if (lead.duracion_minutos > 20) score -= 10;
  if (lead.intentos_clarif >= 2) score -= 10;

  return Math.max(0, Math.min(100, score));
}
```

### Niveles

| Score | Nivel | Color | Acción |
|-------|-------|-------|--------|
| 86-100 | HOT_LEAD | 🔥 | Alerta inmediata al asesor |
| 61-85 | CALIENTE | 🟠 | Priorizar en cola |
| 31-60 | TIBIO | 🟡 | Seguimiento estándar |
| 0-30 | FRIO | 🟢 | Info general |

---

## 📍 SOLICITUD DE UBICACIÓN

```
Cliente: "¿Dónde están?" / "Dame la dirección"

SI bot YA tiene nombre + teléfono:
   → Saltar a envío de pin

SI bot NO tiene los datos:
   Bot: "¡Claro! Antes de enviarte la ubicación, ¿me regalas tu
         nombre completo? Así si necesitas algo te ayudamos mejor."
   [Cliente da nombre]

Bot envía:
   📍 Pin Google Maps nativo:
      lat: 19.4500, lng: -70.6986
      "Charlie's Motors - Av. Estrella Sadhalá #35,
       Cerros de Gurabo, Santiago"

Bot: "Estamos en Av. Estrella Sadhalá #35, Cerros de Gurabo, Santiago.
      Horario: Lun-Sáb 8AM-6PM."

Bot: "¿Vas a venir a visitarnos?"
[✅ Sí, voy a pasar] [📅 Otro día] [Solo quería saber]

Si "Sí, voy a pasar":
   Bot: "¡Perfecto, {nombre}! Avisamos al equipo para que te
         atiendan cuando llegues."
   → Email al asesor: "🚶 VISITA AGENDADA: {nombre}"
   → Marca interes_visita=TRUE
```

---

## 🛡️ PROTECCIÓN META — META HEALTH CHECK

### Workflow separado cada 6 horas

```
Schedule: 0 */6 * * * (cada 6h)
   ↓
HTTP GET → Meta Graph API:
   /v21.0/{phone_id}?fields=quality_rating,messaging_limit_tier
   ↓
Parse respuesta
   ↓
INSERT chm_meta_quality_log (snapshot del momento)
   ↓
SI quality_rating bajó (GREEN→YELLOW o YELLOW→RED):
   → Email URGENTE a realtygo33@gmail.com
   ↓
SI quality_rating = RED:
   → Email CRÍTICO + reducir rate limiting global a 50%
```

### Email de alerta

```
ASUNTO: 🚨 ALERTA: Quality Rating de WhatsApp Charlie's Motors bajó

El número 1-849-915-3325 cambió de calidad:
Anterior:    🟢 GREEN
Actual:      🟡 YELLOW

POSIBLES CAUSAS:
- Clientes están bloqueando el número
- Clientes están reportando como spam
- Volumen alto de mensajes sin respuesta

ACCIONES INMEDIATAS:
1. Revisar conversaciones de las últimas 48h
2. Pausar campañas Meta Ads si están agresivas
3. Verificar si hay bug en el bot

Si llega a 🔴 RED, Meta limitará envíos.
Plan de contingencia: ver chm-agent-v2/docs/PLAN_CONTINGENCIA.md
```

---

## 📊 GOOGLE SHEETS — 31 COLUMNAS (corregido en v2.2.1)

Nombres alineados con el schema real (`chm_leads_estado`):

| # | Columna Sheet | Columna BD origen | Notas |
|---|---------------|-------------------|-------|
| 1 | fecha_hora | created_at | timestamp ISO RD |
| 2 | sender_phone | sender_phone | PK |
| 3 | nombre | nombre | |
| 4 | cedula | cedula | |
| 5 | provincia | provincia | |
| 6 | modo_inicial | modo_inicial | directo/exploratorio |
| 7 | vehiculo_interes | vehiculo_interes | |
| 8 | motor | inventario_charlies.motor | JOIN por vehiculo_id |
| 9 | transmision | inventario_charlies.transmision | JOIN |
| 10 | trade_in | trade_in | SI/NO |
| 11 | trade_in_marca | trade_in_marca | |
| 12 | trade_in_modelo | trade_in_modelo | |
| 13 | trade_in_anio | trade_in_anio | |
| 14 | trade_in_fotos_count | trade_in_fotos_count | |
| 15 | metodo_pago | metodo_pago | CONTADO/FINANCIAMIENTO |
| 16 | situacion_laboral | situacion_laboral | |
| 17 | ingresos | ingresos | |
| 18 | credito | credito | |
| 19 | inicial_monto | inicial_monto | |
| 20 | inicial_porcentaje | inicial_porcentaje | |
| 21 | clasificacion | clasificacion | VIP/TIBIO/FRIO (legacy) |
| 22 | nivel_lead | nivel_lead | HOT_LEAD/CALIENTE/TIBIO/FRIO |
| 23 | lead_score | lead_score | 0-100 |
| 24 | codigo_referencia | codigo_referencia | CM-XXXX |
| 25 | es_recurrente | es_recurrente | |
| 26 | conversaciones_previas | conversaciones_previas | |
| 27 | vehiculos_explorados | chm_exploraciones.vehiculos_vistos | array_length |
| 28 | timestamp_inicio | created_at | alias para Sheet |
| 29 | timestamp_completado | completado_at | alias para Sheet |
| 30 | duracion_minutos | duracion_minutos | columna GENERATED nueva |
| 31 | handoff_activo | handoff_activo | boolean |

**Nota sobre `clasificacion` vs `nivel_lead`:** mantenemos ambos por
compatibilidad con Pilot CRM. `nivel_lead` es la clasificación oficial
nueva (4 niveles, basada en Lead Score 0-100). `clasificacion` (3 niveles)
queda como legacy hasta que Pilot CRM se actualice en v2.3.

---

## 📧 EMAIL CONSOLIDADO POR CLIENTE

Cuando un cliente completa el flujo, **UN solo email** al asesor con:

1. Datos del lead (nombre, teléfono, cédula, provincia)
2. Lead Scoring (score numérico + desglose)
3. Vehículo de interés
4. Trade-in con reporte visual + fotos adjuntas
5. Capacidad financiera (ingresos, crédito, inicial, método pago)
6. Historial del cliente (recurrente, compras previas)
7. Resumen IA de la conversación
8. Acción recomendada
9. Enlaces (conversación completa, vehículo en sitio)

Ver `04_CODIGO_NODOS.js` para template HTML completo del email.

---

## 🎬 PRE-GENERACIÓN DE MEDIA

### Workflow separado: "CHM Media Generator"

```
Trigger: Schedule cada 4h (después de cada extractor)
   ↓
Query: SELECT * FROM inventario_charlies WHERE media_status='pendiente'
   ↓
Loop sobre cada vehículo (max 5 paralelos):
   ↓
1. Scrape página de detalle → extraer 5 URLs de fotos
2. Descargar fotos a /tmp/{vehicle_id}/
3. FFmpeg: generar GIF
   ffmpeg -framerate 0.5 -i img%d.jpg -vf "scale=600:-1" output.gif
4. FFmpeg: generar Video MP4 con transiciones
   ffmpeg -framerate 0.25 -i img%d.jpg -vf "scale=720:-1" output.mp4
5. Mover a /media/inventario/{vehicle_id}/
6. UPDATE inventario_charlies SET
     media_status='completo',
     gif_path='/media/.../output.gif',
     video_path='/media/.../output.mp4'

Si falla 3 veces:
   media_status='error', usar fallback (foto principal)
```

---

## 🎯 PLAN DE MIGRACIÓN

### Cronograma de 7-10 días

| Día | Fase | Tareas | Riesgo |
|-----|------|--------|--------|
| 1 | Preparación BD | Backups + SQL nuevo + catálogo | Bajo |
| 2 | Extractor v2 | Workflow enriquecido + primer run | Bajo |
| 3 | Media Generator | Workflow + generación 80 vehículos | Bajo |
| 4 | Workflow principal | Construcción + integración | Medio |
| 5 | Workflows auxiliares | Trade-in eval + Meta Health | Medio |
| 6 | Dashboard | HTML + queries | Bajo |
| 7 | Pruebas internas | 45 escenarios | Bajo |
| 8 | Soft launch 10% | Routing porcentual | Medio |
| 9 | Soft launch 50% → 100% | Monitoreo | Medio |
| 10 | Cierre + optimización | Eliminar v1 | Bajo |

---

## 📈 IMPACTO ESPERADO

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

## ⚠️ RIESGOS Y MITIGACIONES

| Riesgo | Probabilidad | Mitigación |
|--------|--------------|------------|
| Meta suspende número | 10-15%/año | Meta Health Check + plan contingencia |
| Costos API escalan | Baja | Alerta a $100/mes |
| Catálogo desactualizado | Media | Auto-aprendizaje extractor |
| Media no se genera | Media | Workflow separado + fallback |
| Cliente abusa | Media | Rate limiting estricto |
| Caída Gemini API | Baja | Fallback Claude Haiku |

---

## 📁 ESTRUCTURA DE ARCHIVOS

```
chm-agent-v2/
├── docs/
│   ├── 00_BLUEPRINT_FINAL_V2.2.md  ← este documento
│   ├── 01_SCHEMA_SQL.sql
│   ├── 02_SYSTEM_PROMPT_CARLOS.txt
│   └── 03_CATALOGO_MAESTRO.sql
├── n8n-workflows/
│   ├── 04_CODIGO_NODOS.js
│   ├── 05_WORKFLOW_PRINCIPAL.json
│   ├── 06_WORKFLOW_EXTRACTOR_V2.json
│   ├── 07_WORKFLOW_MEDIA_GENERATOR.json
│   ├── 08_WORKFLOW_EVALUACION_TRADEIN.json
│   ├── 09_WORKFLOW_META_HEALTH_CHECK.json
│   └── 10_QUERIES_SQL.sql
├── operacion/
│   ├── 11_PLAN_MIGRACION.md
│   ├── 12_SUITE_PRUEBAS.md
│   ├── 13_DASHBOARD_HTML.html
│   ├── 14_DATOS_PRUEBA.sql
│   └── 15_PLAN_CONTINGENCIA.md
└── 16_PROMPT_CLAUDE_CODE.md
```

---

**FIN DEL BLUEPRINT — Sistema validado, listo para construcción.**
