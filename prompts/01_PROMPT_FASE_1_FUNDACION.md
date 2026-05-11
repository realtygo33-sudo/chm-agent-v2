# PROMPT FASE 1 — FUNDACIÓN (Extractor + Media Generator)

**Modelo recomendado:** `Sonnet 4.6` (default)
**Escalación a Opus:** Solo si hay bug raro de FFmpeg o pg_trgm
**Comando inicial:** `/clear` luego `/model sonnet`
**Duración estimada:** 1-2 horas
**Tokens estimados:** ~60k (margen 70%)
**Objetivo:** Base de datos lista + extractor enriquecido funcionando + media pre-generada.

---

## INSTRUCCIONES PARA PEGAR EN CLAUDE CODE

```
Retomamos el proyecto CHM Agent v2.2. Fase 1: FUNDACIÓN.

Recordatorio de stack:
- n8n self-hosted: https://realtygo-n8n.jk7rr3.easypanel.host
- PostgreSQL: db-charlies (en VPS Hostinger KVM2)
- WhatsApp Phone ID: 1091917837327456
- Workflow v1 actual ID: dx2UYPb09eRsIX0y (NO LO TOQUES)
- Web a scrapear: https://charliesmotors.com

OBJETIVOS DE ESTA FASE (en orden estricto):

═══════════════════════════════════════════════════
PASO 1 — APLICAR SCHEMA SQL
═══════════════════════════════════════════════════

1.1. Genera un script SQL de migración seguro:
     - Verifica si existe cada tabla con IF NOT EXISTS
     - Aplica 01_SCHEMA_SQL.sql en orden:
       a) ALTER inventario_charlies (+15 columnas)
       b) CREATE de las 8 tablas chm_*
       c) Funciones SQL (locks, fuzzy search, auto-aprendizaje)
       d) Vistas (4)
       e) Triggers
       f) Índices GIN pg_trgm
     - Genera ROLLBACK paralelo por si falla

1.2. Aplica 03_CATALOGO_MAESTRO.sql (85 modelos con aliases).

1.3. Verifica con queries de control:
     - SELECT count(*) FROM chm_catalogo;  -- debe ser 85
     - Lista de tablas chm_*: debe ser 8
     - Verifica extensión pg_trgm activa

1.4. Documenta en PROGRESO.md el resultado.

═══════════════════════════════════════════════════
PASO 2 — WORKFLOW: EXTRACTOR ENRIQUECIDO V2
═══════════════════════════════════════════════════

Construye 06_WORKFLOW_EXTRACTOR_V2.json con estos requisitos:

- Trigger: Cron 3 veces/día → 10am, 3pm, 7pm (zona AST/RD)
- Source: scraping de charliesmotors.com con Cheerio
- Por cada vehículo extrae:
  • Datos básicos: marca, modelo, año, precio, kilometraje
  • Datos enriquecidos: motor, transmisión, tracción, combustible, condición
  • URLs de fotos (todas)
  • URL de detalle
- Auto-aprendizaje:
  • Si detecta marca/modelo NO presente en chm_catalogo → INSERT con flag pendiente_revision = true
  • Match fuzzy con pg_trgm contra chm_catalogo (similitud > 0.6)
- Upsert a inventario_charlies por VIN o por (marca+modelo+año+precio)
- Log de cambios: nuevos vehículos, vehículos vendidos, cambios de precio
- Manejo de errores: si falla scraping, NO borra inventario existente

Entrega:
- JSON del workflow importable
- Lista de credenciales n8n requeridas (HTTP, Postgres)
- Una nota de qué probar manualmente antes de activar el cron

═══════════════════════════════════════════════════
PASO 3 — WORKFLOW: MEDIA GENERATOR
═══════════════════════════════════════════════════

Construye 07_WORKFLOW_MEDIA_GENERATOR.json:

- Trigger: webhook interno disparado por el Extractor cuando hay
  vehículo nuevo o sin media generada
- Por cada vehículo nuevo:
  • Descarga las primeras 5 fotos
  • Genera GIF animado (5 fotos, 1.2s por foto, loop infinito) con FFmpeg
  • Genera Video MP4 de 20s (5 fotos × 4s con fade entre cada una,
    1080p, sin audio, h264)
  • Sube a storage en VPS: /var/charlies-media/vehiculos/{vehicle_id}/
  • Actualiza inventario_charlies SET media_status='ready',
    gif_url=..., video_url=..., foto_principal_url=...
- Sistema de queue: máx 3 vehículos en paralelo (FFmpeg consume CPU)
- Reintentos: 3 intentos con backoff 30s/2min/10min
- Fallback: si falla GIF o Video, marca media_status='partial'
  y deja foto_principal_url como mínimo viable
- Storage estimado: ~6 MB/vehículo, ~400 MB total (verifica espacio
  antes de ejecutar — alerta si <2 GB libres en /var/)

Entrega:
- JSON del workflow
- Comando bash para verificar FFmpeg en el contenedor
- Estructura de carpetas que va a crear
- Cálculo real del storage post-generación de los 85 modelos

═══════════════════════════════════════════════════
PASO 4 — VALIDACIÓN FASE 1
═══════════════════════════════════════════════════

Antes de cerrar la fase:

4.1. Ejecuta el Extractor manualmente UNA vez.
4.2. Verifica que se llene inventario_charlies con datos enriquecidos.
4.3. Dispara el Media Generator para 3 vehículos de prueba.
4.4. Verifica que GIF + Video se generen correctamente.
4.5. Actualiza PROGRESO.md con:
     - Tiempo real de extracción
     - Tiempo real de generación de media por vehículo
     - Storage usado real
     - Cualquier bug encontrado y cómo se resolvió

REGLAS DURANTE ESTA FASE:

- NO modifiques el workflow v1 (dx2UYPb09eRsIX0y).
- NO cambies credenciales WhatsApp.
- Si encuentras algo en 01_SCHEMA_SQL.sql o 03_CATALOGO_MAESTRO.sql
  que esté mal o sea ineficiente, DILO antes de aplicarlo. No lo
  modifiques unilateralmente.
- Si FFmpeg no está en el contenedor, dame el comando exacto para
  instalarlo en EasyPanel — no asumas.
- Cada workflow JSON debe ser importable directo en n8n sin edición
  manual de IDs.

Cuando termines los 4 pasos, responde con:

A. ✅/❌ por cada uno de los 4 pasos.
B. Tiempos reales medidos.
C. Storage actual del VPS antes y después.
D. Bugs encontrados y resoluciones.
E. Lista de pendientes para Fase 2 (si los hay).

NO avances a Fase 2 sin mi confirmación explícita.

Procede.
```

---

## CUÁNDO ESCALAR A OPUS 4.7

Cambia a `/model opus` SOLO si:
- pg_trgm da error y Sonnet no logra resolverlo en 2 intentos.
- FFmpeg crashea con codecs raros y el debugging trivial no funciona.
- El extractor genera duplicados y no detecta por qué.

Después de resolver: `/model sonnet` para ahorrar tokens.

## CHECKLIST DE CIERRE DE FASE 1

- [ ] Las 8 tablas `chm_*` existen en `db-charlies`.
- [ ] `chm_catalogo` tiene 85 filas.
- [ ] Extracción manual completó sin error.
- [ ] `inventario_charlies` tiene las +15 columnas pobladas en al menos 5 vehículos.
- [ ] 3 vehículos tienen GIF + Video generados.
- [ ] PROGRESO.md actualizado.
- [ ] `/cost` muestra que NO te volaste el presupuesto.

Cuando los 7 estén marcados → pasa al Prompt Fase 2.
