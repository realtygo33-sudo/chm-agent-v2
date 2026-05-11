-- ═══════════════════════════════════════════════════════════════════
-- ROLLBACK SCHEMA CHM v2.1 — USAR SOLO EN EMERGENCIA
-- Base de datos: realtygo | Host: realtygo_db-charlies:5432
-- ⚠️  Este script elimina TODAS las tablas chm_* y sus objetos.
-- NO revierte el ALTER TABLE inventario_charlies (ver nota al final).
-- ═══════════════════════════════════════════════════════════════════

BEGIN;

-- ── Vistas ────────────────────────────────────────────────────────
DROP VIEW IF EXISTS v_engagement_por_paso;
DROP VIEW IF EXISTS v_top_vehiculos_consultados;
DROP VIEW IF EXISTS v_conversion_por_modo;
DROP VIEW IF EXISTS v_dashboard_leads;

-- ── Funciones ─────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS auto_aprender_catalogo();
DROP FUNCTION IF EXISTS resolver_modelo(TEXT);
DROP FUNCTION IF EXISTS buscar_inventario_exploratorio(
    NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER[], INTEGER);
DROP FUNCTION IF EXISTS buscar_vehiculo_inventario(VARCHAR, VARCHAR, INTEGER);
DROP FUNCTION IF EXISTS liberar_lock(VARCHAR);
DROP FUNCTION IF EXISTS adquirir_lock(VARCHAR, VARCHAR, INTEGER);

-- ── Triggers ──────────────────────────────────────────────────────
DROP TRIGGER IF EXISTS update_chm_exploraciones_updated_at ON chm_exploraciones;
DROP TRIGGER IF EXISTS update_chm_leads_estado_updated_at  ON chm_leads_estado;
DROP FUNCTION IF EXISTS update_updated_at_column();

-- ── Tablas chm_* (orden correcto por FK) ─────────────────────────
DROP TABLE IF EXISTS chm_conversaciones_log;
DROP TABLE IF EXISTS chm_meta_quality_log;
DROP TABLE IF EXISTS chm_message_locks;
DROP TABLE IF EXISTS chm_engagement_metrics;
DROP TABLE IF EXISTS chm_trade_in_fotos;
DROP TABLE IF EXISTS chm_exploraciones;
DROP TABLE IF EXISTS chm_catalogo;
DROP TABLE IF EXISTS chm_leads_estado;

-- ── Nota sobre inventario_charlies ────────────────────────────────
-- El ALTER TABLE inventario_charlies NO se revierte automáticamente
-- para evitar pérdida de datos existentes.
-- Si necesitas revertir las +15 columnas manualmente, ejecuta:
--
-- ALTER TABLE inventario_charlies
--   DROP COLUMN IF EXISTS marca,
--   DROP COLUMN IF EXISTS modelo,
--   DROP COLUMN IF EXISTS anio,
--   DROP COLUMN IF EXISTS version,
--   DROP COLUMN IF EXISTS motor,
--   DROP COLUMN IF EXISTS transmision,
--   DROP COLUMN IF EXISTS traccion,
--   DROP COLUMN IF EXISTS combustible,
--   DROP COLUMN IF EXISTS condicion,
--   DROP COLUMN IF EXISTS precio_usd,
--   DROP COLUMN IF EXISTS vehicle_id,
--   DROP COLUMN IF EXISTS media_status,
--   DROP COLUMN IF EXISTS gif_path,
--   DROP COLUMN IF EXISTS video_path,
--   DROP COLUMN IF EXISTS fotos_extra,
--   DROP COLUMN IF EXISTS media_intentos;
--
-- Ejecutar SOLO si los datos en esas columnas son prescindibles.

COMMIT;

-- Verificación post-rollback:
-- SELECT tablename FROM pg_tables WHERE tablename LIKE 'chm_%';
-- Resultado esperado: 0 filas.
