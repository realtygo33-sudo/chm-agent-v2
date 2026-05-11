# Reglas para Claude Code en este proyecto

## Comunicación
- Idioma: español dominicano para mensajes al usuario; inglés OK para
  comentarios técnicos en código.
- Estilo: directo, crítico, sin validación vacía.
- Si una decisión del Blueprint v2.2.1 está mal o es ineficiente, dilo
  ANTES de implementarlo, no lo arregles unilateralmente.

## Workflows n8n
- Escribe los nodos JSON de a UNO a la vez, NO el JSON completo de un
  solo golpe (evita freezing en n8n).
- Memory n8n: SIEMPRE memoryPostgresChat, NUNCA memoryBufferWindow.
- WhatsApp Cloud API: usa HTTP Request nodes, NO el nodo nativo de n8n
  para WhatsApp Business (problemas con interactive buttons).

## Reglas de seguridad CRÍTICAS
- NO modifiques el workflow v1 actual (ID: dx2UYPb09eRsIX0y).
- NO modifiques credenciales WhatsApp existentes.
- NO actives ningún workflow nuevo sin mi confirmación explícita.
- NO toques producción hasta Fase 4 con mi aprobación.

## Marco regulatorio
- República Dominicana: DGII, TSS, Ley 189-11.
- Pesos dominicanos (RD$) y dólares (USD) según contexto.

## Documentación
- Documenta cada decisión técnica en PROGRESO.md.
- Actualiza PROGRESO.md al final de cada sub-paso.

## Archivos del proyecto
- docs/ → contexto, blueprint, schema, system prompt, catálogo
- prompts/ → instrucciones de las 5 fases
- n8n-workflows/ → workflows JSON (se llena en Fase 1-3)
- operacion/ → suite de pruebas, plan de migración, dashboard (Fase 3-4)

## Modelo
- Default: Sonnet 4.6
- Escalación a Opus 4.7: solo cuando el prompt de la fase lo indique
  o cuando Sonnet falle 2 veces seguidas en la misma tarea.
- Tareas triviales (datos de prueba, listados): Haiku 4.5.
