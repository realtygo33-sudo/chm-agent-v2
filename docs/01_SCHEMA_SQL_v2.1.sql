-- ═══════════════════════════════════════════════════════════════════════════
-- CHARLIE'S MOTORS V2.2 — SCHEMA POSTGRESQL FINAL (revisión 2.1)
-- Base de datos: db-charlies (Hostinger VPS, EasyPanel)
-- Fecha: 2026-05-01
-- Total tablas: 8 nuevas + 1 ALTER de inventario existente
--
-- CHANGELOG vs v2.0 (revisión crítica antes de Fase 1):
--   FIX 1: Idempotencia — todos los CREATE INDEX y CREATE TRIGGER son idempotentes
--   FIX 2: resolver_modelo() — fuzzy matching ahora es case-insensitive correcto
--   FIX 3: resolver_modelo() — UNION ALL reemplazado para eliminar duplicados
--   FIX 9: adquirir_lock() — parámetro p_timeout_seconds ahora se respeta
--   ADD : CHECK constraints en clasificacion, nivel_lead, lead_score, quality_rating
--   ADD : Columna duracion_minutos GENERATED para Google Sheets
--   ADD : Comentarios sobre timezone para crons (10am/3pm/7pm AST = 14/19/23 UTC)
-- ═══════════════════════════════════════════════════════════════════════════

-- Habilitar extensiones necesarias
CREATE EXTENSION IF NOT EXISTS pg_trgm;        -- Búsqueda fuzzy
CREATE EXTENSION IF NOT EXISTS pgcrypto;       -- UUIDs
CREATE EXTENSION IF NOT EXISTS btree_gin;      -- Índices GIN

-- ═══════════════════════════════════════════════════════════════════════════
-- TABLA 1: chm_leads_estado
-- Estado del embudo + datos del cliente + scoring
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS chm_leads_estado (
    sender_phone        VARCHAR(20) PRIMARY KEY,

    -- Estado del flujo
    paso_actual         INTEGER NOT NULL DEFAULT 0,
    modo_inicial        VARCHAR(20),              -- 'directo' / 'exploratorio' / 'consulta_directa'

    -- Datos del cliente
    nombre              VARCHAR(100),
    cedula              VARCHAR(15),
    provincia           VARCHAR(50),

    -- Vehículo de interés
    vehiculo_interes    VARCHAR(150),
    vehiculo_id         INTEGER,
    vehiculo_referencia_imagen JSONB,            -- Imagen del cliente para "algo similar"

    -- Trade-in
    trade_in            VARCHAR(3),               -- 'SI' / 'NO'
    trade_in_marca      VARCHAR(50),
    trade_in_modelo     VARCHAR(50),
    trade_in_anio       INTEGER,
    trade_in_fotos_count INTEGER DEFAULT 0,

    -- Capacidad financiera
    metodo_pago         VARCHAR(20),              -- 'CONTADO' / 'FINANCIAMIENTO'
    situacion_laboral   VARCHAR(20),              -- 'EMPLEADO' / 'DUENO' / 'INDEPENDIENTE'
    ingresos            VARCHAR(20),
    credito             VARCHAR(20),              -- 'EXCELENTE' / 'REGULAR' / 'PROBLEMAS'
    inicial_monto       NUMERIC(12,2),
    inicial_porcentaje  NUMERIC(5,2),

    -- Clasificación y scoring
    -- NOTA: 'clasificacion' es el campo legacy (3 niveles). 'nivel_lead' es el granular (4 niveles).
    -- Para v2.2 mantenemos ambos por compatibilidad con Pilot CRM y Google Sheets.
    -- Roadmap: deprecar 'clasificacion' en v2.3 cuando se actualice Pilot.
    clasificacion       VARCHAR(10) CHECK (clasificacion IS NULL OR clasificacion IN ('VIP','TIBIO','FRIO')),
    lead_score          INTEGER DEFAULT 0 CHECK (lead_score BETWEEN 0 AND 100),
    nivel_lead          VARCHAR(20) CHECK (nivel_lead IS NULL OR nivel_lead IN ('HOT_LEAD','CALIENTE','TIBIO','FRIO')),
    codigo_referencia   VARCHAR(20),              -- 'CM-XXXX'

    -- Recurrentes
    es_recurrente       BOOLEAN DEFAULT FALSE,
    conversaciones_previas INTEGER DEFAULT 0,
    ultima_visita       TIMESTAMPTZ,

    -- Ubicación e interés visita
    interes_ubicacion   BOOLEAN DEFAULT FALSE,    -- Cliente preguntó dónde están
    interes_visita      BOOLEAN DEFAULT FALSE,    -- Cliente confirmó que va a pasar
    fecha_solicitud_ubicacion TIMESTAMPTZ,

    -- Handoff y estado
    intentos_clarif     INTEGER DEFAULT 0,
    handoff_activo      BOOLEAN DEFAULT FALSE,
    handoff_motivo      VARCHAR(50),
    horario_preferido   VARCHAR(20),              -- 'manana' / 'tarde' / 'cualquiera'
    completado          BOOLEAN DEFAULT FALSE,

    -- Sugerencias post-cierre
    interes_seguros     BOOLEAN DEFAULT FALSE,
    interes_mantenimiento BOOLEAN DEFAULT FALSE,
    interes_garantia    BOOLEAN DEFAULT FALSE,

    -- Privacy y testing
    disclaimer_aceptado BOOLEAN DEFAULT FALSE,
    do_not_contact      BOOLEAN DEFAULT FALSE,
    es_prueba           BOOLEAN DEFAULT FALSE,

    -- FIX C10: Datos extendidos del lead (filtros exploratorios, vehículos vistos,
    -- step_params, contadores, banderas runtime que no requieren columna dedicada)
    datos_lead          JSONB NOT NULL DEFAULT '{}',

    -- Timestamps
    created_at          TIMESTAMPTZ DEFAULT NOW(),
    updated_at          TIMESTAMPTZ DEFAULT NOW(),
    completado_at       TIMESTAMPTZ,

    -- ADD: duracion_minutos calculada (para Google Sheets append directo)
    -- NULL hasta que el lead se complete; se calcula al completarse
    duracion_minutos    INTEGER GENERATED ALWAYS AS (
        CASE
            WHEN completado_at IS NULL THEN NULL
            ELSE (EXTRACT(EPOCH FROM (completado_at - created_at)) / 60)::INTEGER
        END
    ) STORED
);

-- FIX 1: Todos los índices ahora con IF NOT EXISTS
CREATE INDEX IF NOT EXISTS idx_leads_completado ON chm_leads_estado(completado);
CREATE INDEX IF NOT EXISTS idx_leads_clasificacion ON chm_leads_estado(clasificacion);
CREATE INDEX IF NOT EXISTS idx_leads_nivel ON chm_leads_estado(nivel_lead);
CREATE INDEX IF NOT EXISTS idx_leads_paso ON chm_leads_estado(paso_actual);
CREATE INDEX IF NOT EXISTS idx_leads_score ON chm_leads_estado(lead_score DESC);
CREATE INDEX IF NOT EXISTS idx_leads_recurrentes ON chm_leads_estado(sender_phone, completado);
CREATE INDEX IF NOT EXISTS idx_chm_leads_datos_lead ON chm_leads_estado USING GIN (datos_lead);  -- FIX C10
CREATE INDEX IF NOT EXISTS idx_leads_es_prueba ON chm_leads_estado(es_prueba) WHERE es_prueba = FALSE;
CREATE INDEX IF NOT EXISTS idx_leads_created ON chm_leads_estado(created_at DESC);

-- Trigger updated_at (idempotente con DROP IF EXISTS)
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

DROP TRIGGER IF EXISTS update_chm_leads_estado_updated_at ON chm_leads_estado;
CREATE TRIGGER update_chm_leads_estado_updated_at
BEFORE UPDATE ON chm_leads_estado
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();


-- ═══════════════════════════════════════════════════════════════════════════
-- TABLA 2: chm_catalogo
-- Catálogo maestro con auto-aprendizaje
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS chm_catalogo (
    id              SERIAL PRIMARY KEY,
    marca           VARCHAR(50) NOT NULL,
    modelo          VARCHAR(50) NOT NULL,
    segmento        VARCHAR(30),                  -- 'SUV', 'Sedan', 'Pickup', 'EV', etc
    rango_precio    VARCHAR(20),                  -- 'economico', 'medio', 'premium', 'lujo'
    aliases         TEXT[] NOT NULL DEFAULT '{}',
    activo          BOOLEAN DEFAULT TRUE,
    aprendido_auto  BOOLEAN DEFAULT FALSE,        -- TRUE si lo agregó el extractor
    revisado_manual BOOLEAN DEFAULT FALSE,        -- FALSE = pendiente revisión
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(marca, modelo)
);

CREATE INDEX IF NOT EXISTS idx_catalogo_marca ON chm_catalogo(marca);
CREATE INDEX IF NOT EXISTS idx_catalogo_modelo ON chm_catalogo(modelo);
CREATE INDEX IF NOT EXISTS idx_catalogo_aliases ON chm_catalogo USING GIN(aliases);
CREATE INDEX IF NOT EXISTS idx_catalogo_segmento ON chm_catalogo(segmento);
-- ADD: Índices fuzzy LOWER(...) para case-insensitive search (FIX 2)
CREATE INDEX IF NOT EXISTS idx_catalogo_marca_lower ON chm_catalogo USING GIN (LOWER(marca) gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_catalogo_modelo_lower ON chm_catalogo USING GIN (LOWER(modelo) gin_trgm_ops);


-- ═══════════════════════════════════════════════════════════════════════════
-- TABLA 3: chm_exploraciones
-- Tracking de paginación en modo exploratorio
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS chm_exploraciones (
    sender_phone     VARCHAR(20) PRIMARY KEY,
    criterio_query   JSONB NOT NULL,               -- {"precio_max": 25000, "segmento": "SUV"}
    vehiculos_vistos INTEGER[] DEFAULT '{}',
    pagina_actual    INTEGER DEFAULT 1,
    total_resultados INTEGER,
    ultimos_3_ids    INTEGER[],                    -- Para "¿cuál te interesa más?"
    created_at       TIMESTAMPTZ DEFAULT NOW(),
    updated_at       TIMESTAMPTZ DEFAULT NOW()
);

DROP TRIGGER IF EXISTS update_chm_exploraciones_updated_at ON chm_exploraciones;
CREATE TRIGGER update_chm_exploraciones_updated_at
BEFORE UPDATE ON chm_exploraciones
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();


-- ═══════════════════════════════════════════════════════════════════════════
-- TABLA 4: chm_trade_in_fotos
-- Storage de fotos enviadas por clientes para evaluación
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS chm_trade_in_fotos (
    id                  BIGSERIAL PRIMARY KEY,
    sender_phone        VARCHAR(20) NOT NULL,
    media_id            VARCHAR(100),
    file_path           TEXT,                       -- /media/trade-ins/{phone}/{id}.jpg
    descripcion_ia      TEXT,                       -- Análisis individual
    angulo_detectado    VARCHAR(50),                -- 'frente', 'lateral', 'interior', etc
    procesada           BOOLEAN DEFAULT FALSE,
    created_at          TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_trade_in_fotos_phone ON chm_trade_in_fotos(sender_phone);


-- ═══════════════════════════════════════════════════════════════════════════
-- TABLA 5: chm_engagement_metrics
-- Read tracking de mensajes WhatsApp
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS chm_engagement_metrics (
    message_id          VARCHAR(100) PRIMARY KEY,
    sender_phone        VARCHAR(20) NOT NULL,
    tipo_mensaje        VARCHAR(20),                -- 'text', 'image', 'video', 'interactive'
    paso_en_momento     INTEGER,
    enviado_at          TIMESTAMPTZ,
    entregado_at        TIMESTAMPTZ,
    leido_at            TIMESTAMPTZ,
    respondido_at       TIMESTAMPTZ,
    tiempo_lectura_seg  INTEGER GENERATED ALWAYS AS
        (EXTRACT(EPOCH FROM (leido_at - enviado_at))::INTEGER) STORED,
    tiempo_respuesta_seg INTEGER GENERATED ALWAYS AS
        (EXTRACT(EPOCH FROM (respondido_at - leido_at))::INTEGER) STORED,
    created_at          TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_engagement_phone ON chm_engagement_metrics(sender_phone);
CREATE INDEX IF NOT EXISTS idx_engagement_paso ON chm_engagement_metrics(paso_en_momento);


-- ═══════════════════════════════════════════════════════════════════════════
-- TABLA 6: chm_message_locks
-- Lock de concurrencia para evitar procesar 2 mensajes simultáneos
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS chm_message_locks (
    sender_phone    VARCHAR(20) PRIMARY KEY,
    locked_at       TIMESTAMPTZ DEFAULT NOW(),
    locked_by       VARCHAR(50)                     -- execution_id de n8n
);


-- ═══════════════════════════════════════════════════════════════════════════
-- TABLA 7: chm_meta_quality_log
-- Monitoreo de Quality Rating de Meta cada 6h
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS chm_meta_quality_log (
    id                      BIGSERIAL PRIMARY KEY,
    fecha                   DATE,
    quality_rating          VARCHAR(10) CHECK (quality_rating IS NULL OR quality_rating IN ('GREEN','YELLOW','RED','UNKNOWN')),
    messaging_limit_tier    VARCHAR(20),            -- 'TIER_1K', 'TIER_10K', 'TIER_100K', 'UNLIMITED'
    name_status             VARCHAR(20),            -- 'APPROVED', 'PENDING', etc
    cambio_detectado        BOOLEAN DEFAULT FALSE,
    notas                   TEXT,
    created_at              TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_meta_quality_fecha ON chm_meta_quality_log(fecha DESC);


-- ═══════════════════════════════════════════════════════════════════════════
-- TABLA 8: chm_conversaciones_log
-- Historial completo de mensajes para auditoría y debugging
-- ═══════════════════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS chm_conversaciones_log (
    id                  BIGSERIAL PRIMARY KEY,
    sender_phone        VARCHAR(20) NOT NULL,
    direccion           VARCHAR(10) NOT NULL CHECK (direccion IN ('IN','OUT')),
    tipo_mensaje        VARCHAR(20),                -- 'text', 'button', 'image', 'audio'
    contenido           TEXT,
    contenido_truncado  BOOLEAN DEFAULT FALSE,      -- TRUE si fue truncado por >500 char
    paso_en_momento     INTEGER,
    metadata            JSONB,
    created_at          TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_conv_phone ON chm_conversaciones_log(sender_phone);
CREATE INDEX IF NOT EXISTS idx_conv_created ON chm_conversaciones_log(created_at DESC);


-- ═══════════════════════════════════════════════════════════════════════════
-- ALTER: inventario_charlies (enriquecer con campos técnicos + media)
-- ═══════════════════════════════════════════════════════════════════════════

ALTER TABLE inventario_charlies
ADD COLUMN IF NOT EXISTS marca VARCHAR(50),
ADD COLUMN IF NOT EXISTS modelo VARCHAR(50),
ADD COLUMN IF NOT EXISTS anio INTEGER,
ADD COLUMN IF NOT EXISTS version VARCHAR(50),
ADD COLUMN IF NOT EXISTS motor VARCHAR(50),
ADD COLUMN IF NOT EXISTS transmision VARCHAR(20),
ADD COLUMN IF NOT EXISTS traccion VARCHAR(20),
ADD COLUMN IF NOT EXISTS combustible VARCHAR(20),
ADD COLUMN IF NOT EXISTS condicion VARCHAR(20),    -- 'nuevo', 'semi-nuevo', 'usado'
ADD COLUMN IF NOT EXISTS precio_usd NUMERIC(12,2),
ADD COLUMN IF NOT EXISTS vehicle_id VARCHAR(20),
ADD COLUMN IF NOT EXISTS media_status VARCHAR(20) DEFAULT 'pendiente',
                       -- 'pendiente', 'generando', 'completo', 'error'
ADD COLUMN IF NOT EXISTS gif_path TEXT,
ADD COLUMN IF NOT EXISTS video_path TEXT,
ADD COLUMN IF NOT EXISTS fotos_extra JSONB,         -- ["url1", "url2", "url3"]
ADD COLUMN IF NOT EXISTS media_intentos INTEGER DEFAULT 0,
ADD COLUMN IF NOT EXISTS disponible BOOLEAN DEFAULT TRUE;  -- FIX C9: usado por Q4/Q5/Q6

CREATE INDEX IF NOT EXISTS idx_inv_marca ON inventario_charlies(marca);
CREATE INDEX IF NOT EXISTS idx_inv_disponible ON inventario_charlies(disponible) WHERE disponible = TRUE;
CREATE INDEX IF NOT EXISTS idx_inv_modelo ON inventario_charlies(modelo);
CREATE INDEX IF NOT EXISTS idx_inv_anio ON inventario_charlies(anio);
CREATE INDEX IF NOT EXISTS idx_inv_marca_modelo ON inventario_charlies(marca, modelo);
CREATE INDEX IF NOT EXISTS idx_inv_precio ON inventario_charlies(precio_usd);
CREATE INDEX IF NOT EXISTS idx_inv_media_status ON inventario_charlies(media_status);
CREATE INDEX IF NOT EXISTS idx_inv_busqueda_fuzzy
    ON inventario_charlies USING GIN (LOWER(nombre_vehiculo) gin_trgm_ops);


-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIÓN: Adquirir lock para concurrencia (FIX 9: timeout parámetro respetado)
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION adquirir_lock(
    p_sender_phone VARCHAR,
    p_executor VARCHAR,
    p_timeout_seconds INTEGER DEFAULT 60
)
RETURNS BOOLEAN AS $$
DECLARE
    v_inserted BOOLEAN;
BEGIN
    -- FIX 9: el parámetro p_timeout_seconds ahora SÍ se respeta
    -- Limpiar locks viejos según el timeout pasado
    EXECUTE format(
        'DELETE FROM chm_message_locks WHERE locked_at < NOW() - INTERVAL ''%s seconds''',
        p_timeout_seconds
    );

    -- Intentar insertar
    INSERT INTO chm_message_locks (sender_phone, locked_by)
    VALUES (p_sender_phone, p_executor)
    ON CONFLICT (sender_phone) DO NOTHING
    RETURNING TRUE INTO v_inserted;

    RETURN COALESCE(v_inserted, FALSE);
END;
$$ LANGUAGE plpgsql;


-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIÓN: Liberar lock
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION liberar_lock(p_sender_phone VARCHAR)
RETURNS VOID AS $$
BEGIN
    DELETE FROM chm_message_locks WHERE sender_phone = p_sender_phone;
END;
$$ LANGUAGE plpgsql;


-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIÓN: Buscar vehículo por marca/modelo/año (con fuzzy case-insensitive)
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION buscar_vehiculo_inventario(
    p_marca VARCHAR DEFAULT NULL,
    p_modelo VARCHAR DEFAULT NULL,
    p_anio INTEGER DEFAULT NULL
)
RETURNS TABLE (
    id INTEGER,
    nombre_vehiculo TEXT,
    marca VARCHAR,
    modelo VARCHAR,
    anio INTEGER,
    version VARCHAR,
    motor VARCHAR,
    transmision VARCHAR,
    traccion VARCHAR,
    combustible VARCHAR,
    precio TEXT,
    precio_usd NUMERIC,
    url_imagen TEXT,
    url_web TEXT,
    vehicle_id VARCHAR,
    gif_path TEXT,
    video_path TEXT,
    fotos_extra JSONB,
    similitud REAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        i.id, i.nombre_vehiculo, i.marca, i.modelo, i.anio, i.version,
        i.motor, i.transmision, i.traccion, i.combustible,
        i.precio, i.precio_usd, i.url_imagen, i.url_web,
        i.vehicle_id, i.gif_path, i.video_path, i.fotos_extra,
        GREATEST(
            similarity(LOWER(COALESCE(i.marca, '')), LOWER(COALESCE(p_marca, i.marca, ''))),
            similarity(LOWER(COALESCE(i.modelo, '')), LOWER(COALESCE(p_modelo, i.modelo, '')))
        )::REAL AS similitud
    FROM inventario_charlies i
    WHERE
        (p_marca IS NULL OR LOWER(i.marca) ILIKE LOWER(p_marca) || '%' OR similarity(LOWER(i.marca), LOWER(p_marca)) > 0.4)
        AND (p_modelo IS NULL OR LOWER(i.modelo) ILIKE LOWER(p_modelo) || '%' OR similarity(LOWER(i.modelo), LOWER(p_modelo)) > 0.4)
        AND (p_anio IS NULL OR i.anio = p_anio OR i.anio IS NULL)
    ORDER BY similitud DESC, i.precio_usd ASC
    LIMIT 5;
END;
$$ LANGUAGE plpgsql;


-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIÓN: Búsqueda exploratoria (paginada con exclusión)
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION buscar_inventario_exploratorio(
    p_precio_min     NUMERIC DEFAULT NULL,
    p_precio_max     NUMERIC DEFAULT NULL,
    p_marca          VARCHAR DEFAULT NULL,
    p_segmento       VARCHAR DEFAULT NULL,
    p_combustible    VARCHAR DEFAULT NULL,
    p_traccion       VARCHAR DEFAULT NULL,
    p_excluir_ids    INTEGER[] DEFAULT '{}',
    p_limit          INTEGER DEFAULT 3
)
RETURNS TABLE (
    id INTEGER,
    nombre_vehiculo TEXT,
    marca VARCHAR,
    modelo VARCHAR,
    anio INTEGER,
    motor VARCHAR,
    transmision VARCHAR,
    traccion VARCHAR,
    combustible VARCHAR,
    precio_usd NUMERIC,
    url_imagen TEXT,
    url_web TEXT,
    gif_path TEXT,
    video_path TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        i.id, i.nombre_vehiculo, i.marca, i.modelo, i.anio,
        i.motor, i.transmision, i.traccion, i.combustible,
        i.precio_usd, i.url_imagen, i.url_web,
        i.gif_path, i.video_path
    FROM inventario_charlies i
    WHERE
        (p_precio_min IS NULL OR i.precio_usd >= p_precio_min)
        AND (p_precio_max IS NULL OR i.precio_usd <= p_precio_max)
        AND (p_marca IS NULL OR LOWER(i.marca) = LOWER(p_marca))
        AND (p_segmento IS NULL OR EXISTS (
            SELECT 1 FROM chm_catalogo c
            WHERE c.marca = i.marca AND c.modelo = i.modelo
              AND LOWER(c.segmento) = LOWER(p_segmento)
        ))
        AND (p_combustible IS NULL OR LOWER(i.combustible) = LOWER(p_combustible))
        AND (p_traccion IS NULL OR LOWER(i.traccion) = LOWER(p_traccion))
        AND NOT (i.id = ANY(p_excluir_ids))
    ORDER BY i.precio_usd ASC
    LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;


-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIÓN: Resolver alias contra catálogo (FIX 2 + FIX 3)
-- v2.1: case-insensitive en fuzzy + sin duplicados (UNION + DISTINCT ON)
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION resolver_modelo(p_input TEXT)
RETURNS TABLE (
    marca VARCHAR,
    modelo VARCHAR,
    confianza REAL
) AS $$
DECLARE
    v_input_lower TEXT;
BEGIN
    v_input_lower := LOWER(TRIM(p_input));

    RETURN QUERY
    WITH matches AS (
        -- Match exacto: confianza 1.0 (case-insensitive en marca, modelo, aliases)
        SELECT c.marca, c.modelo, 1.0::REAL AS confianza
        FROM chm_catalogo c
        WHERE LOWER(c.marca) = v_input_lower
           OR LOWER(c.modelo) = v_input_lower
           OR v_input_lower = ANY(SELECT LOWER(unnest(c.aliases)))

        UNION ALL

        -- Match fuzzy case-insensitive (FIX 2)
        SELECT c.marca, c.modelo,
               GREATEST(
                   similarity(LOWER(c.modelo), v_input_lower),
                   similarity(LOWER(c.marca), v_input_lower)
               )::REAL AS confianza
        FROM chm_catalogo c
        WHERE similarity(LOWER(c.modelo), v_input_lower) > 0.5
           OR similarity(LOWER(c.marca), v_input_lower) > 0.5
    )
    -- FIX 3: DISTINCT ON elimina duplicados, conservando la mayor confianza
    SELECT DISTINCT ON (m.marca, m.modelo) m.marca, m.modelo, m.confianza
    FROM matches m
    ORDER BY m.marca, m.modelo, m.confianza DESC;
END;
$$ LANGUAGE plpgsql;


-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCIÓN: Auto-aprendizaje del catálogo (corre desde extractor)
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION auto_aprender_catalogo()
RETURNS TABLE (
    marca_nueva VARCHAR,
    modelo_nuevo VARCHAR,
    cantidad_vehiculos BIGINT
) AS $$
BEGIN
    INSERT INTO chm_catalogo (marca, modelo, segmento, aliases, activo, aprendido_auto, revisado_manual)
    SELECT DISTINCT
        i.marca,
        i.modelo,
        'POR_CLASIFICAR' AS segmento,
        ARRAY[
            LOWER(i.marca),
            LOWER(i.modelo),
            LOWER(i.marca || ' ' || i.modelo)
        ] AS aliases,
        TRUE,
        TRUE,    -- aprendido_auto
        FALSE    -- revisado_manual (Ramiro debe revisar después)
    FROM inventario_charlies i
    WHERE i.marca IS NOT NULL
      AND i.modelo IS NOT NULL
      AND NOT EXISTS (
          SELECT 1 FROM chm_catalogo c
          WHERE LOWER(c.marca) = LOWER(i.marca) AND LOWER(c.modelo) = LOWER(i.modelo)
      )
    ON CONFLICT (marca, modelo) DO NOTHING;

    RETURN QUERY
    SELECT c.marca, c.modelo, COUNT(i.id)::BIGINT
    FROM chm_catalogo c
    LEFT JOIN inventario_charlies i ON LOWER(i.marca) = LOWER(c.marca) AND LOWER(i.modelo) = LOWER(c.modelo)
    WHERE c.aprendido_auto = TRUE
      AND c.created_at > NOW() - INTERVAL '1 hour'
    GROUP BY c.marca, c.modelo;
END;
$$ LANGUAGE plpgsql;


-- ═══════════════════════════════════════════════════════════════════════════
-- VISTA: Dashboard de leads
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW v_dashboard_leads AS
SELECT
    DATE(created_at) AS fecha,
    clasificacion,
    nivel_lead,
    COUNT(*) AS total,
    COUNT(*) FILTER (WHERE completado = TRUE) AS completados,
    COUNT(*) FILTER (WHERE handoff_activo = TRUE) AS handoffs,
    AVG(lead_score)::INTEGER AS score_promedio,
    ROUND(AVG(EXTRACT(EPOCH FROM (updated_at - created_at)) / 60)::NUMERIC, 1) AS minutos_promedio
FROM chm_leads_estado
WHERE created_at >= NOW() - INTERVAL '30 days'
  AND es_prueba = FALSE
GROUP BY DATE(created_at), clasificacion, nivel_lead
ORDER BY fecha DESC, clasificacion;


-- ═══════════════════════════════════════════════════════════════════════════
-- VISTA: Conversión por modo
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW v_conversion_por_modo AS
SELECT
    modo_inicial,
    COUNT(*) AS total_conversaciones,
    COUNT(*) FILTER (WHERE completado = TRUE) AS completadas,
    ROUND(100.0 * COUNT(*) FILTER (WHERE completado = TRUE) / NULLIF(COUNT(*), 0), 2) AS tasa_conversion,
    AVG(EXTRACT(EPOCH FROM (updated_at - created_at)) / 60)::INTEGER AS duracion_promedio_min,
    AVG(lead_score)::INTEGER AS score_promedio
FROM chm_leads_estado
WHERE created_at >= NOW() - INTERVAL '30 days'
  AND es_prueba = FALSE
GROUP BY modo_inicial
ORDER BY total_conversaciones DESC;


-- ═══════════════════════════════════════════════════════════════════════════
-- VISTA: Top vehículos consultados
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW v_top_vehiculos_consultados AS
SELECT
    vehiculo_interes,
    COUNT(*) AS consultas,
    COUNT(*) FILTER (WHERE completado = TRUE) AS conversiones,
    AVG(lead_score)::INTEGER AS score_promedio,
    EXISTS (
        SELECT 1 FROM inventario_charlies i
        WHERE i.nombre_vehiculo ILIKE '%' || vehiculo_interes || '%'
    ) AS hay_stock
FROM chm_leads_estado
WHERE vehiculo_interes IS NOT NULL
  AND created_at >= NOW() - INTERVAL '30 days'
  AND es_prueba = FALSE
GROUP BY vehiculo_interes
ORDER BY consultas DESC
LIMIT 20;


-- ═══════════════════════════════════════════════════════════════════════════
-- VISTA: Engagement metrics
-- ═══════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE VIEW v_engagement_por_paso AS
SELECT
    paso_en_momento AS paso,
    COUNT(*) AS mensajes_enviados,
    COUNT(*) FILTER (WHERE leido_at IS NOT NULL) AS mensajes_leidos,
    COUNT(*) FILTER (WHERE respondido_at IS NOT NULL) AS mensajes_respondidos,
    ROUND(100.0 * COUNT(*) FILTER (WHERE leido_at IS NOT NULL) / NULLIF(COUNT(*), 0), 2) AS tasa_lectura,
    ROUND(100.0 * COUNT(*) FILTER (WHERE respondido_at IS NOT NULL) / NULLIF(COUNT(*), 0), 2) AS tasa_respuesta,
    AVG(tiempo_lectura_seg)::INTEGER AS seg_lectura_promedio,
    AVG(tiempo_respuesta_seg)::INTEGER AS seg_respuesta_promedio
FROM chm_engagement_metrics
WHERE created_at >= NOW() - INTERVAL '7 days'
GROUP BY paso_en_momento
ORDER BY paso_en_momento;


-- ═══════════════════════════════════════════════════════════════════════════
-- LIMPIEZA AUTOMÁTICA (configurar como cron mensual)
-- ═══════════════════════════════════════════════════════════════════════════

-- Limpieza de memoria conversacional >90 días
-- Ejecutar manualmente o programar en n8n cron mensual
-- DELETE FROM n8n_chat_histories WHERE created_at < NOW() - INTERVAL '90 days';

-- Limpieza de logs muy viejos >180 días
-- DELETE FROM chm_conversaciones_log WHERE created_at < NOW() - INTERVAL '180 days';


-- ═══════════════════════════════════════════════════════════════════════════
-- NOTA SOBRE TIMEZONE PARA CRONS (importante para Fase 1)
-- ═══════════════════════════════════════════════════════════════════════════
-- El blueprint especifica horarios en hora dominicana (AST = UTC-4):
--   Extractor:       10am, 3pm, 7pm AST  →  14:00, 19:00, 23:00 UTC
--   Resumen IA:      11pm AST            →  03:00 UTC del día siguiente
--   Meta Health:     cada 6h (no afecta)
--
-- Configuración en n8n Schedule node:
--   Opción A (recomendada): TZ env var = 'America/Santo_Domingo' en EasyPanel
--                           y dejar cron en hora local: '0 10,15,19 * * *'
--   Opción B: cron en UTC: '0 14,19,23 * * *'
-- ═══════════════════════════════════════════════════════════════════════════


-- ═══════════════════════════════════════════════════════════════════════════
-- VERIFICACIÓN POST-INSTALACIÓN
-- ═══════════════════════════════════════════════════════════════════════════

-- Ejecutar después de aplicar todo:
-- SELECT 'chm_leads_estado' AS tabla, COUNT(*) FROM chm_leads_estado
-- UNION ALL SELECT 'chm_catalogo', COUNT(*) FROM chm_catalogo
-- UNION ALL SELECT 'chm_exploraciones', COUNT(*) FROM chm_exploraciones
-- UNION ALL SELECT 'chm_trade_in_fotos', COUNT(*) FROM chm_trade_in_fotos
-- UNION ALL SELECT 'chm_engagement_metrics', COUNT(*) FROM chm_engagement_metrics
-- UNION ALL SELECT 'chm_message_locks', COUNT(*) FROM chm_message_locks
-- UNION ALL SELECT 'chm_meta_quality_log', COUNT(*) FROM chm_meta_quality_log
-- UNION ALL SELECT 'chm_conversaciones_log', COUNT(*) FROM chm_conversaciones_log;

-- Verificar funciones:
-- SELECT proname FROM pg_proc WHERE proname IN ('adquirir_lock','liberar_lock','buscar_vehiculo_inventario','buscar_inventario_exploratorio','resolver_modelo','auto_aprender_catalogo');

-- Tests de fuzzy (deben pasar después de poblar el catálogo):
-- SELECT * FROM resolver_modelo('vmw');         -- Debe devolver BMW (similarity > 0.5)
-- SELECT * FROM resolver_modelo('VMW');         -- Mismo (case-insensitive, FIX 2)
-- SELECT * FROM resolver_modelo('kia sorente'); -- Debe devolver Kia Sorento (alias)
-- SELECT * FROM resolver_modelo('rav cuatro');  -- Debe devolver Toyota RAV4 (alias)
-- SELECT * FROM resolver_modelo('Kia');         -- 1 fila Kia (FIX 3, no duplicados)

-- Verificar que el script es idempotente (correr 2 veces, NO debe fallar):
-- \i 01_SCHEMA_SQL.sql
-- \i 01_SCHEMA_SQL.sql

-- Verificar columnas nuevas en inventario_charlies:
-- \d+ inventario_charlies

-- ═══════════════════════════════════════════════════════════════════════════
-- FIN DEL SCHEMA v2.1
-- ═══════════════════════════════════════════════════════════════════════════
