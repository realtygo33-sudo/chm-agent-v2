-- ═══════════════════════════════════════════════════════════════════════════
-- CHM AGENT v2.2 — QUERIES DE REPORTE Y OPERACIÓN
-- Archivo: 10_QUERIES_SQL.sql
-- Base de datos: realtygo (PostgreSQL)
-- Generado: 2026-05-02
--
-- SECCIONES:
--   A. PREREQUISITO: columna datos_lead (schema gap)
--   B. LEADS POR ESTADO (Q1–Q3)
--   C. CONVERSIONES POR MODELO DE VEHÍCULO (Q4–Q6)
--   D. MÉTRICAS DE ENGAGEMENT (Q7–Q9)
--   E. LEADS VIP SIN SEGUIMIENTO EN 24H (Q10–Q11)
--   F. MANTENIMIENTO (Q12)
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- A. PREREQUISITO — columna datos_lead
-- ─────────────────────────────────────────────────────────────────────────
-- El workflow 05_WORKFLOW_PRINCIPAL.json guarda datos no estructurados
-- (vehiculos_vistos, filtros_exploratorios, intentos_clarif, etc.)
-- en datos_lead JSONB. Esta columna NO está en el schema v2.1 actual.
-- EJECUTAR UNA VEZ antes de importar el workflow principal.
-- ═══════════════════════════════════════════════════════════════════════════

ALTER TABLE chm_leads_estado
    ADD COLUMN IF NOT EXISTS datos_lead JSONB NOT NULL DEFAULT '{}';

COMMENT ON COLUMN chm_leads_estado.datos_lead IS
    'Blob JSON de datos extraídos por el AI (vehiculos_vistos, filtros, intentos_clarif, etc.). '
    'Complementa las columnas estructuradas; se merge con || en cada interacción.';

CREATE INDEX IF NOT EXISTS idx_leads_datos_lead ON chm_leads_estado USING GIN (datos_lead);


-- ═══════════════════════════════════════════════════════════════════════════
-- B. LEADS POR ESTADO
-- ═══════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────────────────
-- Q1: Resumen ejecutivo diario
-- Uso: Widget principal del dashboard. Ejecutar en cron diario (7am AST).
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    -- Conteos por nivel de score
    COUNT(*)                                                                AS total_leads,
    COUNT(*) FILTER (WHERE nivel_lead = 'HOT_LEAD')                        AS hot_leads,
    COUNT(*) FILTER (WHERE nivel_lead = 'CALIENTE')                        AS calientes,
    COUNT(*) FILTER (WHERE nivel_lead = 'TIBIO')                           AS tibios,
    COUNT(*) FILTER (WHERE nivel_lead = 'FRIO')                            AS frios,

    -- Estado operativo
    COUNT(*) FILTER (WHERE completado = TRUE)                              AS completados,
    COUNT(*) FILTER (WHERE handoff_activo = TRUE AND completado = FALSE)   AS handoffs_pendientes,
    COUNT(*) FILTER (WHERE completado = FALSE AND handoff_activo = FALSE)  AS en_proceso,

    -- Score y calidad
    ROUND(AVG(lead_score), 1)                                              AS score_promedio,
    ROUND(AVG(lead_score) FILTER (WHERE nivel_lead IN ('HOT_LEAD','CALIENTE')), 1) AS score_promedio_vip,

    -- Ventana temporal: hoy, ayer, esta semana
    COUNT(*) FILTER (WHERE DATE(created_at AT TIME ZONE 'America/Santo_Domingo') = CURRENT_DATE)
                                                                           AS leads_hoy,
    COUNT(*) FILTER (WHERE DATE(created_at AT TIME ZONE 'America/Santo_Domingo') = CURRENT_DATE - 1)
                                                                           AS leads_ayer,
    COUNT(*) FILTER (WHERE created_at >= DATE_TRUNC('week', NOW() AT TIME ZONE 'America/Santo_Domingo'))
                                                                           AS leads_esta_semana,

    -- Tasa de conversión global (leads completados / total)
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE completado = TRUE) / NULLIF(COUNT(*), 0),
        2
    )                                                                      AS tasa_conversion_pct

FROM chm_leads_estado
WHERE es_prueba = FALSE;


-- ─────────────────────────────────────────────────────────────────────────
-- Q2: Embudo por paso_actual
-- Uso: Ver dónde se atoran los leads en el flujo.
--      paso 0=bienvenida, 1=intención, 2=búsqueda, 3=trade-in,
--      4=pago, 5-7=prequalificación, 8-9=datos+cierre
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    paso_actual,
    CASE paso_actual
        WHEN 0 THEN 'Bienvenida / Nombre'
        WHEN 1 THEN 'Detección de intención'
        WHEN 2 THEN 'Búsqueda de vehículo'
        WHEN 3 THEN 'Trade-in'
        WHEN 4 THEN 'Método de pago'
        WHEN 5 THEN 'Situación laboral'
        WHEN 6 THEN 'Ingresos'
        WHEN 7 THEN 'Crédito / Inicial'
        WHEN 8 THEN 'Datos personales'
        WHEN 9 THEN 'Cierre'
        ELSE   'Paso ' || paso_actual
    END                                                         AS descripcion_paso,
    COUNT(*)                                                    AS leads_en_paso,
    COUNT(*) FILTER (WHERE modo_inicial = 'directo')            AS modo_directo,
    COUNT(*) FILTER (WHERE modo_inicial = 'exploratorio')       AS modo_exploratorio,
    ROUND(AVG(lead_score), 1)                                   AS score_promedio,
    -- Tiempo promedio que llevan en este paso
    ROUND(
        AVG(EXTRACT(EPOCH FROM (NOW() - updated_at)) / 60)::NUMERIC, 0
    )                                                           AS min_sin_avanzar_promedio,
    -- Cuántos llevan más de 1h sin avanzar (posibles abandonos)
    COUNT(*) FILTER (
        WHERE completado = FALSE
          AND updated_at < NOW() - INTERVAL '1 hour'
    )                                                           AS potenciales_abandono

FROM chm_leads_estado
WHERE completado = FALSE
  AND es_prueba  = FALSE
GROUP BY paso_actual
ORDER BY paso_actual;


-- ─────────────────────────────────────────────────────────────────────────
-- Q3: Tendencia semanal de los últimos 30 días
-- Uso: Gráfico de línea en dashboard para ver crecimiento.
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    DATE_TRUNC('week', created_at AT TIME ZONE 'America/Santo_Domingo')::DATE AS semana_inicio,
    COUNT(*)                                                    AS total_leads,
    COUNT(*) FILTER (WHERE nivel_lead IN ('HOT_LEAD','CALIENTE')) AS leads_vip,
    COUNT(*) FILTER (WHERE completado = TRUE)                   AS completados,
    ROUND(AVG(lead_score), 1)                                   AS score_promedio,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE completado = TRUE) / NULLIF(COUNT(*), 0),
        2
    )                                                           AS tasa_conversion_pct,
    COUNT(*) FILTER (WHERE modo_inicial = 'directo')            AS consultas_directas,
    COUNT(*) FILTER (WHERE modo_inicial = 'exploratorio')       AS consultas_exploratorias

FROM chm_leads_estado
WHERE created_at >= NOW() - INTERVAL '30 days'
  AND es_prueba = FALSE
GROUP BY DATE_TRUNC('week', created_at AT TIME ZONE 'America/Santo_Domingo')
ORDER BY semana_inicio DESC;


-- ═══════════════════════════════════════════════════════════════════════════
-- C. CONVERSIONES POR MODELO DE VEHÍCULO
-- ═══════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────────────────
-- Q4: Top modelos consultados — demanda vs stock
-- Uso: Identificar modelos con alta demanda y verificar si hay inventario.
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    l.vehiculo_interes,
    COUNT(*)                                                                AS total_consultas,
    COUNT(*) FILTER (WHERE l.completado = TRUE)                             AS conversiones,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE l.completado = TRUE) / NULLIF(COUNT(*), 0),
        2
    )                                                                       AS tasa_conversion_pct,
    ROUND(AVG(l.lead_score), 1)                                             AS score_promedio,
    COUNT(*) FILTER (WHERE l.nivel_lead IN ('HOT_LEAD','CALIENTE'))         AS leads_vip,
    COUNT(*) FILTER (WHERE l.handoff_activo = TRUE)                         AS handoffs,
    -- Precio promedio del modelo en inventario actual
    ROUND(AVG(i.precio_usd), 0)                                             AS precio_usd_promedio_inv,
    -- Stock disponible en inventario
    COUNT(DISTINCT i.id) FILTER (WHERE i.disponible = TRUE)                 AS unidades_en_stock,
    -- Último precio visto (más reciente en inventario)
    MAX(i.precio_usd) FILTER (WHERE i.disponible = TRUE)                    AS precio_usd_max_stock,
    MIN(i.precio_usd) FILTER (WHERE i.disponible = TRUE)                    AS precio_usd_min_stock

FROM chm_leads_estado l
LEFT JOIN inventario_charlies i
    ON LOWER(i.nombre_vehiculo) ILIKE '%' || LOWER(SPLIT_PART(l.vehiculo_interes, ' ', 1)) || '%'
    OR (
        i.marca  IS NOT NULL
        AND LOWER(i.marca)  ILIKE '%' || LOWER(SPLIT_PART(l.vehiculo_interes, ' ', 1)) || '%'
        AND LOWER(i.modelo) ILIKE '%' || LOWER(COALESCE(SPLIT_PART(l.vehiculo_interes, ' ', 2), '')) || '%'
    )
WHERE l.vehiculo_interes IS NOT NULL
  AND l.es_prueba = FALSE
  AND l.created_at >= NOW() - INTERVAL '30 days'
GROUP BY l.vehiculo_interes
ORDER BY total_consultas DESC
LIMIT 15;


-- ─────────────────────────────────────────────────────────────────────────
-- Q5: Conversión por marca con métricas financieras
-- Uso: ¿Qué marcas generan leads de mayor calidad (mejor score, más conversiones)?
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    i.marca,
    COUNT(DISTINCT l.sender_phone)                                          AS leads_unicos,
    COUNT(DISTINCT l.sender_phone) FILTER (WHERE l.completado = TRUE)       AS conversiones,
    ROUND(
        100.0 * COUNT(DISTINCT l.sender_phone) FILTER (WHERE l.completado = TRUE)
              / NULLIF(COUNT(DISTINCT l.sender_phone), 0),
        2
    )                                                                       AS tasa_conversion_pct,
    ROUND(AVG(l.lead_score), 1)                                             AS score_promedio,
    -- Distribución de método de pago
    COUNT(*) FILTER (WHERE l.metodo_pago = 'CONTADO')                       AS pagan_contado,
    COUNT(*) FILTER (WHERE l.metodo_pago = 'FINANCIAMIENTO')                AS piden_financiamiento,
    -- Precio promedio del inventario de esa marca
    ROUND(AVG(i.precio_usd), 0)                                             AS precio_usd_promedio,
    COUNT(DISTINCT i.id) FILTER (WHERE i.disponible = TRUE)                 AS unidades_disponibles

FROM inventario_charlies i
JOIN chm_leads_estado l
    ON LOWER(l.vehiculo_interes) ILIKE '%' || LOWER(i.marca) || '%'
WHERE l.es_prueba = FALSE
  AND l.created_at >= NOW() - INTERVAL '30 days'
GROUP BY i.marca
ORDER BY leads_unicos DESC;


-- ─────────────────────────────────────────────────────────────────────────
-- Q6: Modelos con demanda pero sin stock (oportunidad / alerta de reposición)
-- Uso: Alertar a Charlie's sobre modelos que están siendo buscados sin inventario.
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    l.vehiculo_interes,
    COUNT(*)                                                AS leads_buscando,
    COUNT(*) FILTER (WHERE l.nivel_lead IN ('HOT_LEAD','CALIENTE')) AS leads_vip_buscando,
    ROUND(AVG(l.lead_score), 1)                             AS score_promedio,
    -- Verificar si hay alguna unidad disponible
    COALESCE(
        (SELECT COUNT(*)
         FROM inventario_charlies i
         WHERE i.disponible = TRUE
           AND (
               LOWER(i.nombre_vehiculo) ILIKE '%' || LOWER(SPLIT_PART(l.vehiculo_interes, ' ', 1)) || '%'
               OR LOWER(COALESCE(i.marca, ''))  ILIKE '%' || LOWER(SPLIT_PART(l.vehiculo_interes, ' ', 1)) || '%'
           )
        ),
        0
    )                                                       AS unidades_stock_aprox

FROM chm_leads_estado l
WHERE l.vehiculo_interes IS NOT NULL
  AND l.es_prueba = FALSE
  AND l.created_at >= NOW() - INTERVAL '30 days'
GROUP BY l.vehiculo_interes
HAVING
    -- Solo modelos sin stock o con muy poco
    COALESCE(
        (SELECT COUNT(*)
         FROM inventario_charlies i
         WHERE i.disponible = TRUE
           AND LOWER(i.nombre_vehiculo) ILIKE '%' || LOWER(SPLIT_PART(l.vehiculo_interes, ' ', 1)) || '%'
        ),
        0
    ) = 0
ORDER BY leads_buscando DESC
LIMIT 10;


-- ═══════════════════════════════════════════════════════════════════════════
-- D. MÉTRICAS DE ENGAGEMENT
-- ═══════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────────────────
-- Q7: Tiempos de respuesta y lectura por paso del flujo
-- Uso: Identificar en qué pasos el bot pierde la atención del usuario.
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    em.paso_en_momento                                          AS paso,
    CASE em.paso_en_momento
        WHEN 0 THEN 'Bienvenida'
        WHEN 1 THEN 'Intención'
        WHEN 2 THEN 'Búsqueda'
        WHEN 3 THEN 'Trade-in'
        WHEN 4 THEN 'Pago'
        WHEN 5 THEN 'Laboral'
        WHEN 6 THEN 'Ingresos'
        WHEN 7 THEN 'Crédito'
        WHEN 8 THEN 'Datos'
        WHEN 9 THEN 'Cierre'
        ELSE   'Paso ' || em.paso_en_momento
    END                                                         AS descripcion,
    COUNT(*)                                                    AS mensajes_enviados,
    COUNT(*) FILTER (WHERE em.leido_at IS NOT NULL)             AS leidos,
    COUNT(*) FILTER (WHERE em.respondido_at IS NOT NULL)        AS respondidos,

    -- Tasas
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE em.leido_at IS NOT NULL) / NULLIF(COUNT(*), 0),
        1
    )                                                           AS tasa_lectura_pct,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE em.respondido_at IS NOT NULL) / NULLIF(COUNT(*), 0),
        1
    )                                                           AS tasa_respuesta_pct,

    -- Tiempos promedio (solo donde hay datos)
    ROUND(AVG(em.tiempo_lectura_seg)   FILTER (WHERE em.tiempo_lectura_seg   > 0), 0) AS seg_lectura_prom,
    ROUND(AVG(em.tiempo_respuesta_seg) FILTER (WHERE em.tiempo_respuesta_seg > 0), 0) AS seg_respuesta_prom,

    -- Percentil 90 (tiempos atípicos)
    PERCENTILE_CONT(0.9) WITHIN GROUP (
        ORDER BY em.tiempo_respuesta_seg
    ) FILTER (WHERE em.tiempo_respuesta_seg > 0)                AS seg_respuesta_p90

FROM chm_engagement_metrics em
WHERE em.created_at >= NOW() - INTERVAL '7 days'
GROUP BY em.paso_en_momento
ORDER BY em.paso_en_momento;


-- ─────────────────────────────────────────────────────────────────────────
-- Q8: Distribución de actividad por hora del día (huso horario RD)
-- Uso: Optimizar horarios del cron de reportes y notificaciones.
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    EXTRACT(HOUR FROM created_at AT TIME ZONE 'America/Santo_Domingo')::INTEGER AS hora_rd,
    TO_CHAR(
        DATE_TRUNC('hour', NOW() AT TIME ZONE 'America/Santo_Domingo')
            - INTERVAL '1 hour' * (23 - EXTRACT(HOUR FROM created_at AT TIME ZONE 'America/Santo_Domingo')::INTEGER),
        'HH12:MI AM'
    )                                                           AS hora_formato,
    COUNT(*)                                                    AS mensajes_recibidos,
    COUNT(DISTINCT sender_phone)                                AS usuarios_unicos,
    -- Bar chart ASCII para referencia rápida
    RPAD('█', (COUNT(*) * 30 / NULLIF(MAX(COUNT(*)) OVER (), 0))::INTEGER, '█') AS barra

FROM chm_engagement_metrics
WHERE created_at >= NOW() - INTERVAL '14 days'
GROUP BY EXTRACT(HOUR FROM created_at AT TIME ZONE 'America/Santo_Domingo')
ORDER BY mensajes_recibidos DESC;


-- ─────────────────────────────────────────────────────────────────────────
-- Q9: Leads que abandonaron la conversación (en progreso > 1h sin actividad)
-- Uso: Lista para seguimiento manual o re-engagement automático.
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    l.sender_phone,
    l.nombre,
    l.paso_actual,
    CASE l.paso_actual
        WHEN 0 THEN 'Bienvenida'
        WHEN 1 THEN 'Intención'
        WHEN 2 THEN 'Búsqueda'
        WHEN 3 THEN 'Trade-in'
        WHEN 4 THEN 'Pago'
        WHEN 5 THEN 'Laboral'
        WHEN 6 THEN 'Ingresos'
        WHEN 7 THEN 'Crédito'
        WHEN 8 THEN 'Datos'
        ELSE   'Paso ' || l.paso_actual
    END                                                         AS paso_desc,
    l.nivel_lead,
    l.lead_score,
    l.vehiculo_interes,
    l.modo_inicial,
    l.metodo_pago,
    ROUND(EXTRACT(EPOCH FROM (NOW() - l.updated_at)) / 3600, 1) AS horas_sin_actividad,
    l.conversaciones_previas,
    l.created_at                                                AS inicio_conversacion,
    l.updated_at                                                AS ultimo_mensaje

FROM chm_leads_estado l
WHERE l.completado    = FALSE
  AND l.handoff_activo = FALSE
  AND l.es_prueba      = FALSE
  AND l.updated_at     < NOW() - INTERVAL '1 hour'
  AND l.paso_actual    > 0        -- Exluir los que nunca avanzaron (solo dijeron "hola")
ORDER BY
    l.lead_score DESC,            -- Priorizar los de mayor score
    l.updated_at ASC              -- Los más viejos primero
LIMIT 50;


-- ═══════════════════════════════════════════════════════════════════════════
-- E. LEADS VIP SIN SEGUIMIENTO EN LAS ÚLTIMAS 24H
-- ═══════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────────────────
-- Q10: HOT_LEAD y CALIENTE sin actividad en 24h — alerta accionable
-- Uso: Ejecutar cada mañana. Estos leads necesitan contacto humano URGENTE.
--      Se puede conectar a n8n para enviar alerta por WhatsApp al equipo.
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    l.sender_phone,
    l.nombre,
    l.nivel_lead,
    l.lead_score,
    l.clasificacion,
    l.vehiculo_interes,
    l.modo_inicial,
    l.metodo_pago,
    l.cedula,
    l.provincia,
    l.handoff_activo,
    l.horario_preferido,

    -- Datos financieros clave
    l.ingresos,
    l.credito,
    l.inicial_monto,

    -- Tiempo sin actividad
    ROUND(EXTRACT(EPOCH FROM (NOW() - l.updated_at)) / 3600, 1) AS horas_sin_actividad,

    -- Paso donde se quedó
    CASE l.paso_actual
        WHEN 0 THEN 'Inicio'
        WHEN 1 THEN 'Intención detectada'
        WHEN 2 THEN 'Vehículo encontrado'
        WHEN 3 THEN 'Trade-in pendiente'
        WHEN 4 THEN 'Método de pago pendiente'
        WHEN 5 THEN 'Laboral pendiente'
        WHEN 6 THEN 'Ingresos pendientes'
        WHEN 7 THEN 'Crédito/Inicial pendiente'
        WHEN 8 THEN 'Datos personales pendientes'
        WHEN 9 THEN 'En cierre'
        ELSE   'Paso ' || l.paso_actual
    END                                                         AS paso_pendiente,

    -- ¿Tiene cita / interés de visita?
    l.interes_visita,
    l.interes_ubicacion,

    -- Contexto de recurrencia
    l.conversaciones_previas,
    l.es_recurrente,
    l.ultima_visita,

    -- Prioridad calculada para el equipo
    CASE
        WHEN l.nivel_lead = 'HOT_LEAD' AND l.handoff_activo = TRUE  THEN '🔴 URGENTE — Handoff pendiente'
        WHEN l.nivel_lead = 'HOT_LEAD' AND l.paso_actual >= 7        THEN '🔴 URGENTE — En cierre'
        WHEN l.nivel_lead = 'HOT_LEAD'                               THEN '🟠 ALTA — HOT LEAD parado'
        WHEN l.nivel_lead = 'CALIENTE' AND l.paso_actual >= 7        THEN '🟠 ALTA — Caliente en cierre'
        WHEN l.nivel_lead = 'CALIENTE'                               THEN '🟡 MEDIA — Lead caliente'
        ELSE '⚪ BAJA'
    END                                                         AS prioridad_seguimiento

FROM chm_leads_estado l
WHERE l.nivel_lead  IN ('HOT_LEAD', 'CALIENTE')
  AND l.completado   = FALSE
  AND l.es_prueba    = FALSE
  AND l.updated_at   < NOW() - INTERVAL '24 hours'
ORDER BY
    -- Orden de prioridad: handoffs primero, luego por score
    l.handoff_activo DESC,
    l.lead_score DESC,
    l.updated_at ASC;


-- ─────────────────────────────────────────────────────────────────────────
-- Q11: Handoffs pendientes sin resolución (sin importar nivel de lead)
-- Uso: El cliente pidió hablar con un asesor y nadie respondió.
--      Riesgo reputacional alto — actuar en < 4h.
-- ─────────────────────────────────────────────────────────────────────────
SELECT
    l.sender_phone,
    l.nombre,
    l.nivel_lead,
    l.lead_score,
    l.vehiculo_interes,
    l.horario_preferido,
    l.handoff_motivo,
    l.metodo_pago,
    l.ingresos,

    ROUND(EXTRACT(EPOCH FROM (NOW() - l.updated_at)) / 3600, 1) AS horas_esperando,

    CASE
        WHEN l.updated_at < NOW() - INTERVAL '8 hours'  THEN '🔴 CRÍTICO — Más de 8h esperando'
        WHEN l.updated_at < NOW() - INTERVAL '4 hours'  THEN '🟠 URGENTE — Más de 4h esperando'
        WHEN l.updated_at < NOW() - INTERVAL '2 hours'  THEN '🟡 ATENCIÓN — Más de 2h esperando'
        ELSE                                                  '🟢 RECIENTE — Menos de 2h'
    END                                                         AS estado_urgencia,

    -- Mensaje sugerido para el asesor
    'Contactar por WhatsApp a ' || l.sender_phone
        || CASE WHEN l.nombre IS NOT NULL THEN ' (' || l.nombre || ')' ELSE '' END
        || CASE WHEN l.horario_preferido IS NOT NULL
                THEN ' — Prefiere ' || l.horario_preferido
                ELSE '' END
        || CASE WHEN l.vehiculo_interes IS NOT NULL
                THEN ' — Interés: ' || l.vehiculo_interes
                ELSE '' END                                     AS accion_sugerida

FROM chm_leads_estado l
WHERE l.handoff_activo = TRUE
  AND l.completado     = FALSE
  AND l.es_prueba      = FALSE
ORDER BY l.updated_at ASC;


-- ═══════════════════════════════════════════════════════════════════════════
-- F. MANTENIMIENTO
-- ═══════════════════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────────────────
-- Q12: Limpieza de datos de prueba
-- PRECAUCIÓN: Revisar antes de ejecutar. Marcar como prueba con UPDATE primero.
-- ─────────────────────────────────────────────────────────────────────────

-- Ver leads marcados como prueba (no modifica nada)
SELECT sender_phone, nombre, lead_score, created_at
FROM chm_leads_estado
WHERE es_prueba = TRUE
ORDER BY created_at DESC;

-- Marcar un teléfono específico como prueba (NO elimina):
-- UPDATE chm_leads_estado SET es_prueba = TRUE WHERE sender_phone = '+18095550000';

-- Eliminar leads de prueba con su historial (ejecutar con cuidado):
-- DELETE FROM chm_engagement_metrics
--     WHERE sender_phone IN (SELECT sender_phone FROM chm_leads_estado WHERE es_prueba = TRUE);
-- DELETE FROM chm_conversaciones_log
--     WHERE sender_phone IN (SELECT sender_phone FROM chm_leads_estado WHERE es_prueba = TRUE);
-- DELETE FROM n8n_chat_histories
--     WHERE session_id IN (SELECT sender_phone FROM chm_leads_estado WHERE es_prueba = TRUE);
-- DELETE FROM chm_leads_estado WHERE es_prueba = TRUE;


-- ─────────────────────────────────────────────────────────────────────────
-- REFERENCIA RÁPIDA: Tablas y vistas disponibles
-- ─────────────────────────────────────────────────────────────────────────
--
-- TABLAS PRINCIPALES:
--   chm_leads_estado          — Estado del embudo + datos del cliente
--   chm_engagement_metrics    — Tracking de entrega/lectura por mensaje
--   chm_conversaciones_log    — Historial completo de mensajes (IN/OUT)
--   inventario_charlies       — Catálogo de vehículos disponibles
--   chm_trade_in_fotos        — Fotos enviadas por clientes para trade-in
--   chm_meta_quality_log      — Historial de quality rating de Meta
--   n8n_chat_histories        — Memoria conversacional LangChain
--
-- VISTAS (definidas en 01_SCHEMA_SQL_v2.1.sql):
--   v_dashboard_leads          — Resumen por fecha/clasificación (30 días)
--   v_conversion_por_modo      — Tasa de conversión por modo_inicial
--   v_top_vehiculos_consultados — Top 20 modelos más buscados
--   v_engagement_por_paso      — Tiempos de lectura/respuesta por paso
--
-- FUNCIONES:
--   adquirir_lock(phone, executor, timeout_sec) → BOOLEAN
--   liberar_lock(phone)                         → VOID
--   buscar_vehiculo_inventario(marca, modelo, anio) → TABLE
--   buscar_inventario_exploratorio(...)         → TABLE
--   resolver_modelo(input_text)                 → TABLE(marca, modelo, confianza)
--   auto_aprender_catalogo()                    → TABLE (marcas nuevas aprendidas)
--
-- ═══════════════════════════════════════════════════════════════════════════
-- FIN — 10_QUERIES_SQL.sql
-- ═══════════════════════════════════════════════════════════════════════════
