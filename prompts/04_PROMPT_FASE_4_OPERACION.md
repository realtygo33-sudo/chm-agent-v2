# PROMPT FASE 4 — OPERACIÓN (Pruebas + Soft Launch + README)

**Modelo recomendado:** `Sonnet 4.6` (Haiku 4.5 para tareas triviales)
**Escalación a Opus:** Casi nunca. Solo si bug en producción no se resuelve.
**Comando inicial:** `/clear` luego `/model sonnet`
**Duración estimada:** 1 hora setup + monitoreo continuo
**Tokens estimados:** ~50k (margen 75%)
**Objetivo:** Suite de pruebas + plan migración día por día + README + soft launch.

---

## INSTRUCCIONES PARA PEGAR EN CLAUDE CODE

```
Retomamos CHM Agent v2.2. Fase 4: OPERACIÓN.

Confirma:
- Fases 1, 2 y 3 cerradas
- Workflows importados pero NO activos
- Backup del VPS y db-charlies hecho recientemente
- Pestaña "Leads CHM v2" creada en Google Sheets

═══════════════════════════════════════════════════
PASO 4.1 — SUITE DE PRUEBAS (Sonnet)
═══════════════════════════════════════════════════

Genera 12_SUITE_PRUEBAS.md con 45+ escenarios divididos en 7 grupos:

GRUPO A — Bienvenida y captura de nombre (5)
- A1. Cliente nuevo dice "Hola"
- A2. Cliente nuevo manda audio "klk manín"
- A3. Cliente abre con consulta directa "¿tienen Coolray?"
- A4. Cliente manda solo emoji
- A5. Cliente manda imagen sin texto

GRUPO B — Modo Directo (8)
- B1. Pide modelo exacto que existe en stock
- B2. Pide modelo exacto que NO existe
- B3. Pide marca+modelo+año específico
- B4. Pide "algo similar a [foto]"
- B5. Dice "no es ese" tras ver el directo
- B6. Pide otro color disponible
- B7. Pregunta precio mientras ve directo
- B8. Pregunta financiamiento mientras ve directo

GRUPO C — Modo Exploratorio (8)
- C1. "Algo bueno" sin más datos
- C2. "Yipeta familiar"
- C3. "Carro pequeño económico"
- C4. Presupuesto sin marca: "tengo 1 millón"
- C5. Pide "ver más opciones" 3 veces seguidas
- C6. Se agotan opciones sin elegir
- C7. Cambia de criterio en medio del flujo
- C8. Pide comparativo de 2 vehículos vistos

GRUPO D — Trade-in (6)
- D1. Sí trade-in + 3 fotos
- D2. Sí trade-in + 8 fotos (límite máximo)
- D3. Sí trade-in + 9 fotos (rechazar la 9na)
- D4. Sí trade-in sin fotos (opcional)
- D5. No trade-in
- D6. Cambia de "Sí" a "No" después

GRUPO E — Financiamiento y validaciones (8)
- E1. Cédula formato correcto válido
- E2. Cédula formato correcto inválido (dígito verificador)
- E3. Cédula formato incorrecto
- E4. Provincia conocida exacta
- E5. Sector que mapea a provincia (Gurabo→Santiago)
- E6. Provincia desconocida
- E7. Ingresos 800 mil → 800000
- E8. Ingresos "ochocientos mil pesos" en audio

GRUPO F — Recurrentes y memoria (6)
- F1. Cliente vuelve <30min: continuar donde quedó
- F2. Cliente vuelve 30min-6h: preguntar continuar
- F3. Cliente vuelve 6h-7d: bienvenida nueva
- F4. Cliente vuelve >7d (lejano): reset parcial
- F5. Cliente vuelve >6 meses: reset completo
- F6. Cliente recurrente con consulta directa

GRUPO G — Edge cases y robustez (6+)
- G1. 30 mensajes/min (rate limit)
- G2. Mensaje >500 chars (truncado)
- G3. JSON malformado del LLM (fallback Claude)
- G4. Gemini API down (fallback Claude Haiku)
- G5. Cliente confundido 3 preguntas similares
- G6. /reset comando reservado
- G7+. Pide ubicación → Google Maps location nativa
- G8. Handoff por texto detectado por LLM
- G9. Cliente abusa con insultos (rate limit + bloqueo opcional)

Por cada escenario:
- Input exacto a enviar (mensaje WhatsApp o payload)
- Output esperado del bot
- Estado esperado en chm_leads_estado
- Pasos para verificar

Marca con ⚠️ los críticos (bloqueantes para go-live).

═══════════════════════════════════════════════════
PASO 4.2 — DATOS DE PRUEBA (Haiku 4.5 ok)
═══════════════════════════════════════════════════

[Cambia a /model haiku para esto, es trabajo barato]

Genera SQL para poblar tablas con datos sandbox:
- 5 vehículos de prueba en inventario_charlies con media completa
- 3 leads en chm_leads_estado en distintos pasos
- 2 conversaciones en chm_conversaciones_log
- Marcar es_prueba=true en todas las filas

Esto es para correr la suite SIN contaminar analytics reales.

[Volver a /model sonnet]

═══════════════════════════════════════════════════
PASO 4.3 — PLAN DE MIGRACIÓN DÍA POR DÍA (Sonnet)
═══════════════════════════════════════════════════

Genera 11_PLAN_MIGRACION.md:

DÍA 0 (preparación)
- Backup completo VPS + db-charlies
- Activar workflow v2 SIN apuntarlo en Meta todavía
- Correr suite de pruebas grupos A, B, C
- Validar 100% de críticos

DÍA 1 (10% tráfico)
- En Meta Business, dejar webhook v1 activo
- Crear segundo número WhatsApp Business de prueba (si aplica)
  o redirigir 10% via lógica interna en webhook
- Monitorear Quality Rating cada 2h
- Si hay >2 errores críticos → ROLLBACK INMEDIATO

DÍA 2-3 (50% tráfico)
- Si DÍA 1 limpio, subir a 50%
- Monitorear costos API (alerta a $3/día)
- Revisar Lead Scoring vs realidad (asesor da feedback)

DÍA 4-5 (100% tráfico)
- Cambiar webhook Meta de v1 a v2 al 100%
- Workflow v1 sigue importado pero desactivado
- Mantener disponible para rollback 7 días

DÍA 6 (estabilización)
- Activar Cron Meta Health Check
- Activar Cron Resumen IA Diario
- Compartir URL Dashboard con asesor

DÍA 7-9 (cierre)
- Métricas reales vs esperadas (tabla de impacto)
- Feedback del asesor humano
- Si todo OK → eliminar workflow v1
- Si hay problemas residuales → debugging

CRITERIOS DE ROLLBACK (si CUALQUIERA se cumple):
- Quality Rating cae a YELLOW
- Tasa de cierre <70%
- >5 errores críticos en 24h
- Cliente reporta problema grave por WhatsApp

PROCEDIMIENTO ROLLBACK (5 minutos máx):
1. Cambiar webhook Meta de v2 a v1
2. Verificar mensajes entrantes en v1 nuevamente
3. Email a Ramiro
4. Análisis post-mortem antes de reintentar

═══════════════════════════════════════════════════
PASO 4.4 — README FINAL (Sonnet)
═══════════════════════════════════════════════════

Genera README.md en la raíz del proyecto:

# CHM Agent v2.2 — Carlos

## Resumen
- Bot WhatsApp para Charlie's Motors
- Stack: n8n + PostgreSQL + Gemini/Claude + WhatsApp Cloud API
- Tasa esperada: >95% de éxito conversacional

## Arquitectura
[diagrama de las 4 capas en ASCII art]

## Setup desde cero
- Requisitos
- Variables de entorno
- Orden de aplicación de archivos
- Comandos exactos

## Workflows activos
- Principal (webhook v2)
- Extractor (cron 10am/3pm/7pm)
- Media Generator (webhook interno)
- Trade-in Eval (webhook interno)
- Meta Health Check (cron 6h)
- Resumen IA Diario (cron 23:00)

## Operación
- Cómo ver el dashboard
- Cómo ver leads en Google Sheets
- Cómo entender Lead Scoring
- Cómo hacer rollback en 5 min

## Mantenimiento
- Limpieza memoria PostgreSQL >90 días (auto)
- Backup recomendado diario
- Monitoreo Meta cada 6h (auto)

## Costos esperados
- API Gemini: ~$3/mes
- API Claude (fallback): ~$2/mes
- VPS Hostinger KVM2: $24/mes (ya pagado)
- Total operación: ~$5/mes

## Roadmap
- v2.3 (Q3 2026): Plataforma propia LUMENIA, Voice Notes,
  Multi-tenant, takeover en vivo.

═══════════════════════════════════════════════════
PASO 4.5 — VALIDACIÓN FINAL Y GO-LIVE (Sonnet)
═══════════════════════════════════════════════════

Antes del go-live, ejecuta:

CHECKLIST FINAL:
- [ ] Suite de pruebas: 100% de críticos pasan
- [ ] Backup VPS verificado (puedes restaurarlo)
- [ ] Backup db-charlies verificado
- [ ] Workflow v1 sigue funcional como rollback
- [ ] Dashboard accesible
- [ ] Cron Meta Health Check programado
- [ ] Email asesor (realtygo33@gmail.com) recibe pruebas correctamente
- [ ] Google Sheets "Leads CHM v2" recibe filas de prueba
- [ ] Pilot CRM recibe payload de prueba
- [ ] Catálogo maestro auto-aprende un modelo de prueba
- [ ] Lead Scoring devuelve VIP/TIBIO/FRÍO consistente
- [ ] Costo de la suite de pruebas <$1
- [ ] PROGRESO.md actualizado

Si TODO ✅ → Reporta GO-LIVE READY.
Si hay UN solo ❌ crítico → reporta NO-GO con lista de bloqueantes.

═══════════════════════════════════════════════════
ENTREGA FINAL DE FASE 4
═══════════════════════════════════════════════════

A. ✅/❌ de cada paso 4.1 → 4.5
B. Resultado del checklist final completo
C. Costo total acumulado del proyecto en Claude Code (/cost)
D. Tiempo total real invertido vs estimado (7-10 días)
E. 3 lecciones aprendidas
F. 3 mejoras sugeridas para v2.3

Procede.
```

---

## CUÁNDO ESCALAR/DESESCALAR EL MODELO

```
INICIO   → /model sonnet
PASO 4.2 → /model haiku   (datos de prueba, trabajo barato)
PASO 4.3 → /model sonnet
PASO 4.4 → /model sonnet
PASO 4.5 → /model sonnet
CIERRE   → /cost
```

## CHECKLIST DE CIERRE DE FASE 4

- [ ] `12_SUITE_PRUEBAS.md` con 45+ escenarios.
- [ ] SQL de datos de prueba ejecutado en sandbox.
- [ ] `11_PLAN_MIGRACION.md` día por día.
- [ ] `README.md` completo en raíz.
- [ ] GO-LIVE READY reportado.
- [ ] Soft launch DÍA 1 (10%) ejecutado y monitoreado.

Cuando los 6 estén marcados y el DÍA 9 cierre limpio → proyecto v2.2 entregado.

---

## POST-GO-LIVE

A los 7 días post-100%:
- [ ] Tabla impacto v1 vs v2.2 real
- [ ] Feedback asesor humano formalizado
- [ ] Decisión: eliminar v1 o mantener una semana más
- [ ] Crear evento Google Calendar 6 mayo 2026 9:00 AM:
      "Retomar proyecto LUMENIA Agent Customizable v2.3"
