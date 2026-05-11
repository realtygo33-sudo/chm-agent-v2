# PROMPT FASE 0 v2 — SETUP Y ONBOARDING (con doble chequeo)

**Modelo recomendado:** Sonnet 4.6 (default)
**Comando inicial:** `/model sonnet` (ya hecho)
**Duración estimada:** 25-35 min
**Tokens estimados:** ~18k
**Objetivo:** Que Claude Code lea, entienda, valide y confirme el proyecto antes de tocar código.

---

## CHANGELOG v2 vs v1

- **ADD:** Path actualizado a la nueva ubicación en SSD
- **ADD:** Nombre real del database (`realtygo`) explícito desde el inicio
- **ADD:** Sheet ID correcto explícito desde el inicio
- **ADD:** Clarificación de que v1 NO está en producción real
- **ADD:** Validación de los 11 issues conocidos en el resumen A-F
- **ADD:** Confirmación de los 5 workflows (estaban esparcidos en el blueprint)

---

## INSTRUCCIONES PARA PEGAR EN CLAUDE CODE

```
Hola. Soy Ramiro Hernández, CEO de RealtyGo / LUMENIA en Santiago, RD.

Vamos a construir el proyecto CHM Agent v2.2 — un bot de WhatsApp llamado
"Carlos" para Charlie's Motors (concesionario premium en Santiago).

═══════════════════════════════════════════════════
CONTEXTO TÉCNICO REAL (verificado el 2026-05-01)
═══════════════════════════════════════════════════

Working directory:
  /c/dev/Documents/CLAUDIO_N8N _WORKFLOW BUILDER/chm-agent-v2

PostgreSQL (importante — corrige info errónea del blueprint v2.0):
  - Database name REAL: "realtygo" (NO "db-charlies")
  - "db-charlies" es solo el nombre del contenedor en EasyPanel
  - Internal Host: realtygo_db-charlies
  - Internal Port: 5432
  - User: postgres
  - Password: en EasyPanel → realtygo → db-charlies → Credentials

Google Sheets:
  - Spreadsheet ID: 1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ
  - Pestaña v2 (vacía, lista para headers): "Leads CHM v2"
  - Pestañas v1 (NO TOCAR): "Leads Charlies Motors" + "📊 Resumen"

WhatsApp Cloud API:
  - Phone Number ID: 936140748825047
  - NO modificar credenciales en Fase 0 ni Fase 1

n8n self-hosted:
  - URL: https://realtygo-n8n.jk7rr3.easypanel.host
  - Workflow v1 actual ID: dx2UYPb09eRsIX0y → NO TOCAR

Backups:
  - Automático configurado: diario 2am AST, retention 7, Local Disk
  - Primer backup manual ejecutado el 2026-05-01 ✅

Estado del v1:
  ⚠️ IMPORTANTE: Los 66 leads en "Leads Charlies Motors" son DATA DE PRUEBA
  INTERNA, NO clientes reales. El v1 NO está procesando tráfico real. Esto
  da más libertad técnica para la migración. Aún así: NO modificar el
  workflow v1 ni sus credenciales sin confirmación explícita.

═══════════════════════════════════════════════════
PROTOCOLO DE FASE 0 (lectura + validación + resumen)
═══════════════════════════════════════════════════

ANTES DE ESCRIBIR UNA SOLA LÍNEA DE CÓDIGO, ejecuta este protocolo:

PASO 1 — LECTURA COMPLETA DE 5 ARCHIVOS

Lee los siguientes 5 archivos en orden y en su totalidad:

  1. docs/CONTEXTO_CHM_V22.md
  2. docs/00_BLUEPRINT_FINAL_V2.2.1.md
  3. docs/01_SCHEMA_SQL_v2.1.sql
  4. docs/02_SYSTEM_PROMPT_CARLOS_v2.1.txt
  5. docs/03_CATALOGO_MAESTRO.sql

NOTA: el Blueprint v2.2.1 ya incluye un changelog con 11 fixes vs v2.0
y una sección "INFRAESTRUCTURA REAL CONFIRMADA". Lee ambas con atención.

PASO 2 — CREAR PROGRESO.md

Crea el archivo PROGRESO.md en la raíz del proyecto (chm-agent-v2/)
con esta estructura:

  # PROGRESO CHM AGENT V2.2

  ## Estado general
  - Fase 0 (Setup): [ ]
  - Fase 1 (Fundación — Extractor + Media Generator): [ ]
  - Fase 2 (Agente Principal): [ ]
  - Fase 3 (Auxiliares — Trade-in eval + Meta Health + Dashboard): [ ]
  - Fase 4 (Operación — Pruebas + Migración + README): [ ]

  ## Decisiones técnicas confirmadas
  - Database PostgreSQL: "realtygo" (no "db-charlies")
  - Google Sheets ID: 1IWibhTHD90RCOhvyHoUGemGH2t3sJ2puU1xK8-2k-zQ
  - Pestaña v2: "Leads CHM v2" (vacía al inicio)
  - V1 no está en producción real (data de prueba interna)

  ## Bugs encontrados y resueltos
  (vacío al inicio)

  ## Pendientes críticos
  (vacío al inicio)

  ## Pendientes post-go-live
  - Configurar Storage externo (Backblaze B2) para backups
  - Deprecar columna `clasificacion` cuando Pilot CRM se actualice (v2.3)
  - Recalibrar Lead Scoring (suma teórica máxima 210 antes de cap a 100)

PASO 3 — RESPONDER CON RESUMEN ESTRUCTURADO

Una vez leído todo, responde EXACTAMENTE con esta estructura
(sin agregar código todavía):

  A. Resumen en 5 bullets de qué es el proyecto.

  B. Las 4 capas de la arquitectura, una línea cada una.

  C. Los pasos del flujo conversacional, una línea cada uno.
     (El blueprint los lista como: PASO 0, 1, 2A, 2B, 3, 4, 5-7B, 8, 9.
      Cuenta cuántos pasos individuales son y enuméralos.)

  D. Las 8 tablas PostgreSQL nuevas con su propósito en una línea cada una.

  E. Los 5 workflows n8n a construir:
     1. Workflow Principal (webhook v2 + agente Carlos)
     2. Workflow Extractor Enriquecido (cron 10am/3pm/7pm)
     3. Workflow Media Generator (GIF + Video con FFmpeg)
     4. Workflow Evaluación Trade-in (LLM Vision + reportes)
     5. Workflow Meta Health Check (cron 6h)

     Confirma que entiendes el rol de cada uno.

  F. VALIDACIÓN DE LOS 11 ISSUES CONOCIDOS EN ENTREGA 1 v2.1
     El changelog del Blueprint v2.2.1 lista 11 fixes aplicados al schema
     y system prompt. Por cada uno, confirma si lo encontraste verificado
     en los archivos que leíste:

     1. Idempotencia del schema (CREATE INDEX IF NOT EXISTS) — ¿verificado?
     2. resolver_modelo() case-insensitive — ¿verificado?
     3. resolver_modelo() sin duplicados — ¿verificado?
     4. Enum de intenciones con trade_in_fotos incluido — ¿verificado?
     5. Sheets actualizado a 31 columnas — ¿verificado?
     6. Catálogo con 137 modelos (no 85) — ¿verificado?
     7. CHECK constraints en clasificacion/nivel_lead — ¿verificado?
     8. duracion_minutos GENERATED — ¿verificado?
     9. adquirir_lock() respeta p_timeout_seconds — ¿verificado?
     10. Notas de timezone para crons (AST = UTC-4) — ¿verificado?
     11. Sección "INFRAESTRUCTURA REAL CONFIRMADA" en el blueprint
         con database "realtygo" y Sheet ID 1IWi... — ¿verificado?

     Si alguno NO lo encuentras, AVÍSAME — los archivos pueden estar mal.

  G. DUDAS TÉCNICAS antes de arrancar Fase 1 (máximo 3).
     Si no tienes dudas, di: "Sin dudas, listo para Fase 1".

PASO 4 — RESTRICCIONES ABSOLUTAS

  - NO toques ningún archivo todavía (excepto crear PROGRESO.md)
  - NO escribas código de workflows
  - NO crees JSON de n8n
  - NO te conectes al database aún
  - NO toques el workflow v1 (ID: dx2UYPb09eRsIX0y)
  - NO modifiques credenciales WhatsApp
  - Solo: lectura + PROGRESO.md + resumen estructurado A-G

PASO 5 — ESPERAR CONFIRMACIÓN

Espera mi confirmación explícita "PROCEDE FASE 1" para continuar.
No avances sin esa frase exacta.

═══════════════════════════════════════════════════
REGLAS DE COMUNICACIÓN PARA TODO EL PROYECTO
═══════════════════════════════════════════════════

- Directo, crítico, sin validación vacía
- Si una decisión que tomé tiene fallo, dilo de frente con la alternativa
- Tablas para comparaciones, listas para pasos, prosa para análisis,
  bloques de código para JSON/SQL/JS
- Marco dominicano en todo (DGII, TSS, RD$, jerga local cuando aplique)
- Si Sonnet falla 2 veces en lo mismo, te diré "/model opus" — no lo
  cambies tú solo
- Si encuentras inconsistencias entre los archivos leídos, AVÍSAME ANTES
  de avanzar — no las arregles unilateralmente
- Si encuentras información en los archivos que contradice el contexto
  técnico real que te di arriba (database name, Sheet ID, etc), confía
  en el contexto real — los archivos pueden tener legados sin actualizar

Procede.
```

---

## QUÉ ESPERAR DE CLAUDE CODE EN ESTA FASE

1. Lectura de los 5 archivos (visible como "Reading file..." en su panel)
2. Creación de `PROGRESO.md` (probablemente te pida confirmación con "Allow"/"Yes")
3. Resumen estructurado A-G con validación de los 11 issues
4. 0 a 3 dudas técnicas legítimas

## VALIDACIÓN POST-RESPUESTA (qué chequear tú)

Cuando Claude Code responda, valida estos puntos antes de decir "PROCEDE FASE 1":

| Sección | Qué validar |
|---------|-------------|
| **A** | Que entiende el negocio (concesionario, WhatsApp, Meta Ads, lead qualification) |
| **B** | 4 capas: WhatsApp → n8n + Carlos → PostgreSQL → integraciones (Sheets/Email/Pilot) |
| **C** | Cuenta los pasos correctamente (10-12 dependiendo de cómo separe 2A/2B y 5/6/7) |
| **D** | Las 8 tablas con propósito claro (no se confunde entre `chm_leads_estado` y `inventario_charlies`) |
| **E** | Confirma los 5 workflows con su trigger y rol |
| **F** | Los 11 issues marcados como "verificado" en los archivos |
| **G** | Las dudas que tenga deben ser sustantivas (storage, FFmpeg, credenciales API) y no triviales |

## CRITERIOS DE NO-GO PARA FASE 1

NO digas "PROCEDE FASE 1" si:

- Claude Code no leyó los archivos (responde sin citar contenido específico)
- Confunde el database name (dice "db-charlies" en lugar de "realtygo")
- Confunde el Sheet ID
- Algún issue del 1-11 NO está verificado en los archivos
- Responde con menos de 3 puntos en alguna sección
- Pide tocar el workflow v1 sin permiso

Si hay NO-GO: corrige el malentendido en mensajes follow-up. Si Claude Code
sigue confundido después de 2 correcciones, considera `/model opus` para Fase 0.

## CRITERIOS DE GO PARA FASE 1

Di "PROCEDE FASE 1" cuando:

- ✅ Las 7 secciones A-G están completas
- ✅ Los 11 issues están verificados
- ✅ Las dudas (si las hay) están resueltas
- ✅ El árbol del proyecto está intacto (no creó archivos extra sin permiso)
- ✅ `PROGRESO.md` existe en la raíz

---

**FIN DEL PROMPT FASE 0 v2**
