# GUÍA MAESTRA — USO DE CLAUDE CODE PARA CHM AGENT V2.2

**Versión:** 1.0 — 1 mayo 2026
**Owner:** Ramiro Hernández — RealtyGo / LUMENIA

---

## ORDEN DE EJECUCIÓN

```
1. 00_PROMPT_FASE_0_SETUP.md         → 20-30 min  → Sonnet
2. 01_PROMPT_FASE_1_FUNDACION.md     → 1-2 h      → Sonnet (+Opus si bug raro)
3. 02_PROMPT_FASE_2_AGENTE_PRINCIPAL → 3-4 h      → Sonnet + Opus en 4 momentos
4. 03_PROMPT_FASE_3_AUXILIARES.md    → 2 h        → Sonnet (+Opus parcial)
5. 04_PROMPT_FASE_4_OPERACION.md     → 1 h + soft launch → Sonnet (+Haiku puntual)
```

Total: 7-10 horas distribuidas en 5 sesiones (Fase 0 corta + 4 fases técnicas).

---

## REGLA DE ORO DEL MODELO

```
DEFAULT:    Sonnet 4.6   (claude-sonnet-4-6)
ESCALACIÓN: Opus 4.7     (claude-opus-4-7)   — solo cuando lo indique el prompt
BARATO:     Haiku 4.5    (claude-haiku-4-5)  — solo para tareas triviales
```

**Si Sonnet falla 2 veces en lo mismo → /model opus → resuelve → /model sonnet.**

---

## CONFIGURACIÓN INICIAL DE CLAUDE CODE

Antes de la Fase 0, en tu terminal:

```bash
# Verifica que estás en el directorio correcto
cd "/e/DESPTO/Documents/CLAUDIO_N8N_WORKFLOW BUILDER"
pwd

# Inicia Claude Code
claude

# Verifica modelo
/model
# Debe mostrar Sonnet 4.6 (default). Si no:
/model sonnet
```

---

## ARCHIVO CLAUDE.md (en la raíz del proyecto)

Si no existe, créalo con este contenido antes de empezar Fase 0:

```markdown
# Reglas para Claude Code en este proyecto

- Idioma: español dominicano para mensajes al usuario; inglés OK para
  comentarios técnicos en código.
- Estilo: directo, crítico, sin validación vacía.
- Workflows JSON: escribe los nodos de a UNO a la vez, NO el JSON
  completo de un solo golpe (evita freezing en n8n).
- Memory n8n: SIEMPRE memoryPostgresChat, NUNCA memoryBufferWindow.
- WhatsApp Cloud API: usa HTTP Request nodes, NO el nodo nativo
  de n8n para WhatsApp Business (problemas con interactive buttons).
- Marco regulatorio: República Dominicana (DGII, TSS, Ley 189-11).
- NO modifiques el workflow v1 actual (ID dx2UYPb09eRsIX0y).
- NO modifiques credenciales WhatsApp existentes.
- Documenta cada decisión técnica en PROGRESO.md.
- Si algo del Blueprint v2.2 está mal o es ineficiente, dilo
  ANTES de implementarlo, no lo arregles unilateralmente.
```

---

## COMANDOS CLAVE

| Comando | Uso |
|---------|-----|
| `/model` | Ver modelo actual |
| `/model sonnet` | Cambiar a Sonnet 4.6 (default) |
| `/model opus` | Cambiar a Opus 4.7 (cuando lo indique el prompt) |
| `/model haiku` | Cambiar a Haiku 4.5 (tareas triviales) |
| `/clear` | Limpiar contexto entre fases (CRÍTICO entre fases) |
| `/compact` | Compactar manualmente cuando llegues a 70% |
| `/cost` | Ver costo de la sesión actual |
| `/context` | Ver % de tokens usados |

---

## CUÁNDO USAR `/clear`

**SIEMPRE entre fases.** El context rot baja la calidad después del 70%.

```
Fin de Fase 0 → /clear → Pega Prompt Fase 1
Fin de Fase 1 → /clear → Pega Prompt Fase 2
Fin de Fase 2 → /clear → Pega Prompt Fase 3
Fin de Fase 3 → /clear → Pega Prompt Fase 4
```

Antes de hacer `/clear`, asegúrate de que `PROGRESO.md` está actualizado
— ese archivo es la memoria persistente entre sesiones.

---

## DURANTE CADA SESIÓN

Verifica `/context` cada vez que termines un sub-paso grande:

| % usado | Acción |
|---------|--------|
| <50% | Continuar normal |
| 50-70% | Continuar pero acotar respuestas largas |
| 70-85% | `/compact` y continuar |
| >85% | Cierra el sub-paso, `/clear` y retoma con resumen del PROGRESO.md |

---

## PRESUPUESTO ESPERADO

| Fase | Costo estimado USD |
|------|---------------------|
| Fase 0 | $0.50 - $1.50 |
| Fase 1 | $3 - $6 |
| Fase 2 | $8 - $15 (Opus en 4 momentos infla) |
| Fase 3 | $4 - $8 |
| Fase 4 | $2 - $4 |
| **TOTAL** | **$17 - $35** |

Si pasas de $40, algo va mal. Avisa por WhatsApp y revisamos.

---

## ARCHIVOS QUE DEBE TENER EL PROYECTO

Antes de empezar Fase 0, en `/e/DESPTO/Documents/CLAUDIO_N8N_WORKFLOW BUILDER/`:

```
CONTEXTO_CHM_V22.md                  ← contexto del proyecto
00_BLUEPRINT_FINAL_V2.2.md           ← Entrega 1
01_SCHEMA_SQL.sql                    ← Entrega 1
02_SYSTEM_PROMPT_CARLOS.txt          ← Entrega 1
03_CATALOGO_MAESTRO.sql              ← Entrega 1
CLAUDE.md                            ← reglas para Claude Code
00_PROMPT_FASE_0_SETUP.md            ← este pack
01_PROMPT_FASE_1_FUNDACION.md        ← este pack
02_PROMPT_FASE_2_AGENTE_PRINCIPAL.md ← este pack
03_PROMPT_FASE_3_AUXILIARES.md       ← este pack
04_PROMPT_FASE_4_OPERACION.md        ← este pack
GUIA_USO_CLAUDE_CODE.md              ← este archivo
```

Lo que se va generando durante el proyecto:

```
PROGRESO.md                          ← se llena en Fase 0
04_CODIGO_NODOS.js                   ← Fase 2
05_WORKFLOW_PRINCIPAL.json           ← Fase 2
06_WORKFLOW_EXTRACTOR_V2.json        ← Fase 1
07_WORKFLOW_MEDIA_GENERATOR.json     ← Fase 1
08_WORKFLOW_EVALUACION_TRADEIN.json  ← Fase 3
09_WORKFLOW_META_HEALTH_CHECK.json   ← Fase 3
10_QUERIES_SQL.sql                   ← Fase 2
11_PLAN_MIGRACION.md                 ← Fase 4
12_SUITE_PRUEBAS.md                  ← Fase 4
13_DASHBOARD_HTML.html               ← Fase 3
README.md                            ← Fase 4
```

---

## QUÉ HACER SI ALGO SALE MAL

| Síntoma | Acción |
|---------|--------|
| Claude Code se queda colgado generando JSON grande | `Ctrl+C`, pídelo en chunks de 1 nodo |
| Claude inventa una credencial | Detenlo, dale tú la real, regenera |
| Claude modifica el v1 sin permiso | Rollback Git inmediato, recordar regla |
| Costo subiendo rápido | `/cost`, `/clear`, retomar con prompt más acotado |
| Context >90% sin terminar el paso | `/compact`, si no funciona `/clear` y retomar con resumen de PROGRESO.md |
| Workflow no importa en n8n | Pide a Claude que valide el JSON con `jq` antes de entregártelo |
| FFmpeg da error | `/model opus`, resuelve, `/model sonnet` |

---

## CHECKLIST GLOBAL DEL PROYECTO

- [ ] Backup VPS hecho
- [ ] Backup db-charlies hecho
- [ ] Pestaña "Leads CHM v2" creada en Google Sheets
- [ ] Los 4 archivos de Entrega 1 en el directorio
- [ ] Los 5 prompts de fases en el directorio
- [ ] CLAUDE.md creado
- [ ] FASE 0 completada
- [ ] FASE 1 completada
- [ ] FASE 2 completada
- [ ] FASE 3 completada
- [ ] FASE 4 completada
- [ ] Soft launch DÍA 1 (10%)
- [ ] Soft launch DÍA 2-3 (50%)
- [ ] Go-live DÍA 4-5 (100%)
- [ ] Estabilización DÍA 6
- [ ] Cierre DÍA 7-9
- [ ] v1 eliminado (después de 7 días estables)

---

**FIN DE LA GUÍA. Procede con Prompt Fase 0.**
