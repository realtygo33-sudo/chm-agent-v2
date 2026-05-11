-- ═══════════════════════════════════════════════════════════════════
-- PATCH POST-AUDITORÍA · CHM AGENT V2.2
-- Fecha: 2026-05-02
-- Base de datos: realtygo · Host: realtygo_db-charlies:5432
-- Aplicar con:  psql -h <host> -U postgres -d realtygo -f 00_PATCH_POST_AUDIT.sql
--
-- Cubre los issues CRÍTICOS C9 y C10 detectados en la auditoría:
--   • C9  → columna inventario_charlies.disponible (usada por Q4/Q5/Q6)
--   • C10 → columna chm_leads_estado.datos_lead JSONB + índice GIN
--
-- 100% idempotente: seguro de re-ejecutar sin efectos secundarios.
-- ═══════════════════════════════════════════════════════════════════

BEGIN;

-- ── FIX C9 ──────────────────────────────────────────────────────────
-- Columna 'disponible' en inventario_charlies
-- Default TRUE para que el inventario actual (75 vehículos) no se rompa.
-- ─────────────────────────────────────────────────────────────────────
ALTER TABLE inventario_charlies
    ADD COLUMN IF NOT EXISTS disponible BOOLEAN DEFAULT TRUE;

-- Backfill de seguridad: cualquier fila con NULL (no debería ocurrir
-- por el DEFAULT, pero idempotente si la columna se creó antes sin default)
UPDATE inventario_charlies
SET disponible = TRUE
WHERE disponible IS NULL;

-- Índice parcial: las queries Q4/Q5/Q6 siempre filtran por TRUE,
-- y la mayoría del inventario suele estar disponible.
CREATE INDEX IF NOT EXISTS idx_inv_disponible
    ON inventario_charlies(disponible)
    WHERE disponible = TRUE;


-- ── FIX C10 ─────────────────────────────────────────────────────────
-- Columna 'datos_lead' JSONB en chm_leads_estado
-- IMPORTANTE: PROGRESO.md indica que esta columna ya fue aplicada
-- manualmente el 2026-05-02. Este bloque garantiza que el constraint
-- NOT NULL y el DEFAULT estén bien fijados, aunque la columna ya exista.
-- ─────────────────────────────────────────────────────────────────────
ALTER TABLE chm_leads_estado
    ADD COLUMN IF NOT EXISTS datos_lead JSONB DEFAULT '{}';

-- Backfill: filas pre-existentes que tengan NULL → '{}'
UPDATE chm_leads_estado
SET datos_lead = '{}'::jsonb
WHERE datos_lead IS NULL;

-- Asegurar DEFAULT y NOT NULL aunque la columna ya exista sin esos atributos
ALTER TABLE chm_leads_estado
    ALTER COLUMN datos_lead SET DEFAULT '{}'::jsonb;

ALTER TABLE chm_leads_estado
    ALTER COLUMN datos_lead SET NOT NULL;

-- Índice GIN para lookups rápidos sobre keys del JSONB
-- (vehiculos_vistos, step_params, filtros, etc.)
CREATE INDEX IF NOT EXISTS idx_chm_leads_datos_lead
    ON chm_leads_estado USING GIN (datos_lead);


COMMIT;


-- ═══════════════════════════════════════════════════════════════════
-- VERIFICACIÓN POST-PATCH (ejecutar manualmente tras COMMIT)
-- ═══════════════════════════════════════════════════════════════════

-- 1. Verificar columna 'disponible' en inventario_charlies:
--    SELECT column_name, data_type, column_default, is_nullable
--    FROM information_schema.columns
--    WHERE table_name = 'inventario_charlies' AND column_name = 'disponible';
--    Esperado: BOOLEAN, DEFAULT true, NULLABLE YES

-- 2. Verificar columna 'datos_lead' en chm_leads_estado:
--    SELECT column_name, data_type, column_default, is_nullable
--    FROM information_schema.columns
--    WHERE table_name = 'chm_leads_estado' AND column_name = 'datos_lead';
--    Esperado: jsonb, DEFAULT '{}'::jsonb, NULLABLE NO

-- 3. Verificar índices:
--    SELECT indexname FROM pg_indexes
--    WHERE indexname IN ('idx_inv_disponible', 'idx_chm_leads_datos_lead');
--    Esperado: 2 filas

-- 4. Smoke test de las queries afectadas:
--    SELECT COUNT(*) FROM inventario_charlies WHERE disponible = TRUE;
--    Esperado: 75 (el inventario actual)
--    SELECT COUNT(*) FROM chm_leads_estado WHERE datos_lead = '{}'::jsonb;
--    Esperado: total de leads (todos vacíos al inicio)
