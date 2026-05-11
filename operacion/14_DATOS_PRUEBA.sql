-- ═══════════════════════════════════════════════════════════════════════════
-- CHM AGENT V2.2 — DATOS DE PRUEBA (SANDBOX)
-- Archivo: operacion/14_DATOS_PRUEBA.sql
-- Propósito: Poblar tablas con datos de prueba para ejecutar 12_SUITE_PRUEBAS.md
-- Idempotente: limpia datos previos antes de insertar, puede correr N veces
-- NOTA: inventario_charlies y chm_conversaciones_log no tienen es_prueba;
--       se identifican por vehicle_id LIKE 'TEST%' y por sender_phone respectivamente.
-- ═══════════════════════════════════════════════════════════════════════════

BEGIN;

-- ═══════════════════════════════════════════════════════════════════════════
-- CLEANUP PREVIO — limpiar datos de sesiones anteriores (idempotente)
-- ═══════════════════════════════════════════════════════════════════════════

DELETE FROM chm_trade_in_fotos
WHERE sender_phone IN ('18095550001','18095550002','18095550003');

DELETE FROM chm_exploraciones
WHERE sender_phone IN ('18095550001','18095550002','18095550003');

DELETE FROM chm_conversaciones_log
WHERE sender_phone IN ('18095550001','18095550002','18095550003');

DELETE FROM chm_message_locks
WHERE sender_phone IN ('18095550001','18095550002','18095550003');

DELETE FROM chm_leads_estado
WHERE sender_phone IN ('18095550001','18095550002','18095550003');

DELETE FROM inventario_charlies
WHERE vehicle_id LIKE 'TEST%';


-- ═══════════════════════════════════════════════════════════════════════════
-- SECCIÓN 1 — VEHÍCULOS DE PRUEBA (inventario_charlies)
-- 5 vehículos con media completa para probar cards de WhatsApp y búsquedas
-- vehicle_id LIKE 'TEST%' — marcador para cleanup
-- ═══════════════════════════════════════════════════════════════════════════

INSERT INTO inventario_charlies (
    nombre_vehiculo,
    precio,
    url_imagen,
    url_web,
    marca,
    modelo,
    anio,
    version,
    motor,
    transmision,
    traccion,
    combustible,
    condicion,
    precio_usd,
    vehicle_id,
    media_status,
    gif_path,
    video_path,
    fotos_extra,
    media_intentos
)
VALUES

-- TEST001: Toyota Corolla 2023 — Sedán entrada de gama, pruebas modo directo B1/B7/B8
(
    'Toyota Corolla 2023 LE',
    'US$ 19,500',
    'https://charliesmotors.com/media/test/corolla-2023-main.jpg',
    'https://charliesmotors.com/vehiculos/?id=TEST001',
    'Toyota', 'Corolla', 2023, 'LE',
    '1.8L 4cil 140hp', 'Automática CVT',
    'FWD', 'Gasolina', 'semi-nuevo',
    19500.00,
    'TEST001', 'completo',
    '/media/vehicles/gif/TEST001.gif',
    '/media/vehicles/video/TEST001.mp4',
    '["https://charliesmotors.com/media/test/corolla-2023-ext1.jpg","https://charliesmotors.com/media/test/corolla-2023-ext2.jpg","https://charliesmotors.com/media/test/corolla-2023-int1.jpg"]'::jsonb,
    1
),

-- TEST002: Hyundai Tucson 2022 — SUV familiar, pruebas exploratorio C2/C5/C6
(
    'Hyundai Tucson 2022 SE',
    'US$ 27,500',
    'https://charliesmotors.com/media/test/tucson-2022-main.jpg',
    'https://charliesmotors.com/vehiculos/?id=TEST002',
    'Hyundai', 'Tucson', 2022, 'SE',
    '2.5L 4cil 187hp', 'Automática 8vel',
    'FWD', 'Gasolina', 'semi-nuevo',
    27500.00,
    'TEST002', 'completo',
    '/media/vehicles/gif/TEST002.gif',
    '/media/vehicles/video/TEST002.mp4',
    '["https://charliesmotors.com/media/test/tucson-2022-ext1.jpg","https://charliesmotors.com/media/test/tucson-2022-ext2.jpg","https://charliesmotors.com/media/test/tucson-2022-int1.jpg","https://charliesmotors.com/media/test/tucson-2022-motor.jpg"]'::jsonb,
    1
),

-- TEST003: Kia Sportage 2024 — SUV mediana, pruebas resolver_modelo/catálogo
(
    'Kia Sportage 2024 LX',
    'US$ 30,000',
    'https://charliesmotors.com/media/test/sportage-2024-main.jpg',
    'https://charliesmotors.com/vehiculos/?id=TEST003',
    'Kia', 'Sportage', 2024, 'LX',
    '2.0L 4cil 149hp', 'Automática 6vel',
    'AWD', 'Gasolina', 'nuevo',
    30000.00,
    'TEST003', 'completo',
    '/media/vehicles/gif/TEST003.gif',
    '/media/vehicles/video/TEST003.mp4',
    '["https://charliesmotors.com/media/test/sportage-2024-ext1.jpg","https://charliesmotors.com/media/test/sportage-2024-ext2.jpg","https://charliesmotors.com/media/test/sportage-2024-int1.jpg"]'::jsonb,
    1
),

-- TEST004: Suzuki Jimny 2023 — 4x4 compacta, prueba tracción 4WD / presupuesto bajo
(
    'Suzuki Jimny 2023 JLX',
    'US$ 22,000',
    'https://charliesmotors.com/media/test/jimny-2023-main.jpg',
    'https://charliesmotors.com/vehiculos/?id=TEST004',
    'Suzuki', 'Jimny', 2023, 'JLX',
    '1.5L 4cil 101hp', 'Manual 5vel',
    '4WD', 'Gasolina', 'nuevo',
    22000.00,
    'TEST004', 'completo',
    '/media/vehicles/gif/TEST004.gif',
    '/media/vehicles/video/TEST004.mp4',
    '["https://charliesmotors.com/media/test/jimny-2023-ext1.jpg","https://charliesmotors.com/media/test/jimny-2023-ext2.jpg"]'::jsonb,
    1
),

-- TEST005: Toyota RAV4 2022 Hybrid — SUV premium, prueba lead VIP/HOT_LEAD y trade-in
(
    'Toyota RAV4 2022 Hybrid XLE',
    'US$ 38,500',
    'https://charliesmotors.com/media/test/rav4-2022-main.jpg',
    'https://charliesmotors.com/vehiculos/?id=TEST005',
    'Toyota', 'RAV4', 2022, 'Hybrid XLE',
    '2.5L Híbrido 219hp', 'e-CVT',
    'AWD', 'Híbrido', 'semi-nuevo',
    38500.00,
    'TEST005', 'completo',
    '/media/vehicles/gif/TEST005.gif',
    '/media/vehicles/video/TEST005.mp4',
    '["https://charliesmotors.com/media/test/rav4-2022-ext1.jpg","https://charliesmotors.com/media/test/rav4-2022-ext2.jpg","https://charliesmotors.com/media/test/rav4-2022-ext3.jpg","https://charliesmotors.com/media/test/rav4-2022-int1.jpg","https://charliesmotors.com/media/test/rav4-2022-techo.jpg"]'::jsonb,
    1
);


-- ═══════════════════════════════════════════════════════════════════════════
-- SECCIÓN 2 — LEADS DE PRUEBA (chm_leads_estado)
-- 3 leads en distintos pasos del flujo, todos con es_prueba = TRUE
--
-- Teléfonos reservados para pruebas:
--   18095550001 — Lead nuevo (paso 0, sin datos)
--   18095550002 — Lead en proceso (paso 5, modo directo, financiamiento)
--   18095550003 — Lead completado (paso 9, HOT_LEAD, contado, trade-in)
-- ═══════════════════════════════════════════════════════════════════════════

INSERT INTO chm_leads_estado (
    sender_phone,
    paso_actual,
    modo_inicial,
    nombre,
    cedula,
    provincia,
    vehiculo_interes,
    vehiculo_id,
    trade_in,
    trade_in_marca,
    trade_in_modelo,
    trade_in_anio,
    trade_in_fotos_count,
    metodo_pago,
    situacion_laboral,
    ingresos,
    credito,
    inicial_monto,
    inicial_porcentaje,
    clasificacion,
    lead_score,
    nivel_lead,
    codigo_referencia,
    es_recurrente,
    conversaciones_previas,
    ultima_visita,
    intentos_clarif,
    handoff_activo,
    handoff_motivo,
    completado,
    completado_at,
    disclaimer_aceptado,
    es_prueba,
    datos_lead,
    created_at,
    updated_at
)
VALUES

-- ─── LEAD 1: NUEVO (18095550001) ───────────────────────────────────────────
-- Acaba de llegar, mandó "Hola", step 0. Sin ningún dato capturado.
-- Usado en escenarios: A1, A2, A3, A4, A5, G1, G2, G6
(
    '18095550001',
    0,            -- paso_actual
    NULL,         -- modo_inicial (aún no determinado)
    NULL,         -- nombre
    NULL,         -- cedula
    NULL,         -- provincia
    NULL,         -- vehiculo_interes
    NULL,         -- vehiculo_id
    NULL,         -- trade_in
    NULL, NULL, NULL,  -- trade_in marca/modelo/anio
    0,            -- trade_in_fotos_count
    NULL,         -- metodo_pago
    NULL,         -- situacion_laboral
    NULL,         -- ingresos
    NULL,         -- credito
    NULL,         -- inicial_monto
    NULL,         -- inicial_porcentaje
    NULL,         -- clasificacion
    0,            -- lead_score
    NULL,         -- nivel_lead
    NULL,         -- codigo_referencia
    FALSE,        -- es_recurrente
    0,            -- conversaciones_previas
    NULL,         -- ultima_visita
    0,            -- intentos_clarif
    FALSE,        -- handoff_activo
    NULL,         -- handoff_motivo
    FALSE,        -- completado
    NULL,         -- completado_at
    FALSE,        -- disclaimer_aceptado
    TRUE,         -- es_prueba ← MARCADOR CLAVE
    '{}'::jsonb,  -- datos_lead
    NOW() - INTERVAL '2 minutes',
    NOW() - INTERVAL '2 minutes'
),

-- ─── LEAD 2: EN PROCESO (18095550002) ──────────────────────────────────────
-- Paso 5, modo directo. Tiene nombre y vehículo; está en financiamiento, falta cédula.
-- Simula cliente que preguntó por Corolla, dio datos parciales financieros.
-- Usado en escenarios: B1, B6, B7, B8, E1-E8, F1, F2
(
    '18095550002',
    5,            -- paso_actual
    'directo',
    'Pedro Martínez',
    NULL,         -- cedula (pendiente captura)
    'Santiago',
    'Toyota Corolla',
    (SELECT id FROM inventario_charlies WHERE vehicle_id = 'TEST001' LIMIT 1),
    'NO',         -- trade_in
    NULL, NULL, NULL,
    0,
    'FINANCIAMIENTO',
    'EMPLEADO',
    '65000',      -- ingresos (pesos mensuales)
    'REGULAR',
    5000.00,      -- inicial_monto
    25.00,        -- inicial_porcentaje
    'TIBIO',      -- clasificacion
    45,           -- lead_score
    'TIBIO',      -- nivel_lead
    'CM-TEST2',
    FALSE,        -- es_recurrente
    0,
    NULL,
    1,            -- intentos_clarif (ya tuvo 1 clarificación)
    FALSE,
    NULL,
    FALSE,        -- completado
    NULL,
    TRUE,         -- disclaimer_aceptado
    TRUE,         -- es_prueba
    '{"nombre":"Pedro Martínez","provincia":"Santiago","metodo_pago":"FINANCIAMIENTO","situacion_laboral":"EMPLEADO","ingresos":"65000","credito":"REGULAR"}'::jsonb,
    NOW() - INTERVAL '18 minutes',
    NOW() - INTERVAL '3 minutes'
),

-- ─── LEAD 3: COMPLETADO VIP (18095550003) ──────────────────────────────────
-- Paso 9, HOT_LEAD, contado, trade-in, recurrente (2 conversaciones previas).
-- Simula cliente que cerró compra de RAV4 Hybrid, viene 35 días después.
-- Usado en escenarios: D1-D6, F4, F5, F6 (recurrente lejano), scoring VIP
(
    '18095550003',
    9,            -- paso_actual (flujo completado)
    'exploratorio',
    'Carmen Reyes',
    '001-0000001-0',  -- cedula formato válido (datos de prueba)
    'Santiago',
    'Toyota RAV4',
    (SELECT id FROM inventario_charlies WHERE vehicle_id = 'TEST005' LIMIT 1),
    'SI',         -- trade_in
    'Honda',      -- trade_in_marca
    'CR-V',       -- trade_in_modelo
    2018,         -- trade_in_anio
    3,            -- trade_in_fotos_count (envió 3 fotos)
    'CONTADO',
    'DUENO',
    '200000',     -- ingresos mensuales (dueña de negocio)
    'EXCELENTE',
    NULL,         -- inicial_monto (contado, no aplica)
    NULL,
    'VIP',        -- clasificacion
    91,           -- lead_score
    'HOT_LEAD',   -- nivel_lead
    'CM-TEST3',
    TRUE,         -- es_recurrente (volvió después de >30 días)
    2,            -- conversaciones_previas
    NOW() - INTERVAL '35 days',  -- ultima_visita
    0,            -- intentos_clarif
    TRUE,         -- handoff_activo (asesor fue notificado)
    'cliente_vip',
    TRUE,         -- completado
    NOW() - INTERVAL '45 minutes',  -- completado_at
    TRUE,         -- disclaimer_aceptado
    TRUE,         -- es_prueba
    '{"nombre":"Carmen Reyes","cedula":"001-0000001-0","cedula_valida":true,"provincia":"Santiago","metodo_pago":"CONTADO","situacion_laboral":"DUENO","ingresos":"200000","credito":"EXCELENTE","trade_in":"SI","trade_in_marca":"Honda","trade_in_modelo":"CR-V","trade_in_anio":2018,"es_recurrente_completado":true}'::jsonb,
    NOW() - INTERVAL '2 hours',
    NOW() - INTERVAL '45 minutes'
);


-- ═══════════════════════════════════════════════════════════════════════════
-- SECCIÓN 3 — CONVERSACIONES DE PRUEBA (chm_conversaciones_log)
-- 2 hilos de conversación para leads 18095550001 y 18095550002
-- NOTA: Esta tabla no tiene columna es_prueba.
--       Se identifica y limpia por sender_phone (ver CLEANUP al final).
-- ═══════════════════════════════════════════════════════════════════════════

INSERT INTO chm_conversaciones_log (
    sender_phone,
    direccion,
    tipo_mensaje,
    contenido,
    contenido_truncado,
    paso_en_momento,
    metadata
)
VALUES

-- ─── Hilo Lead 1 (18095550001): "Hola" inicial ─────────────────────────────
(
    '18095550001', 'IN', 'text',
    'Hola',
    FALSE, 0,
    '{"wa_message_id":"wamid.TEST001IN001","timestamp":"2026-05-02T10:00:00Z","test":true}'::jsonb
),
(
    '18095550001', 'OUT', 'text',
    '¡Bienvenido a Charlie''s Motors! Soy Carlos, tu asesor virtual. ¿Con quién tengo el gusto?',
    FALSE, 0,
    '{"wa_message_id":"wamid.TEST001OUT001","timestamp":"2026-05-02T10:00:05Z","test":true}'::jsonb
),

-- ─── Hilo Lead 2 (18095550002): intercambio sobre Corolla + financiamiento ──
(
    '18095550002', 'IN', 'text',
    '¿tienen el Corolla 2023?',
    FALSE, 1,
    '{"wa_message_id":"wamid.TEST002IN001","timestamp":"2026-05-02T09:42:00Z","test":true}'::jsonb
),
(
    '18095550002', 'OUT', 'text',
    '¡Claro, Pedro! Tenemos el Toyota Corolla 2023 LE disponible en US$ 19,500. Automático, FWD, semi-nuevo. ¿Le interesa verlo?',
    FALSE, 1,
    '{"wa_message_id":"wamid.TEST002OUT001","timestamp":"2026-05-02T09:42:08Z","test":true}'::jsonb
),
(
    '18095550002', 'IN', 'text',
    'Sí, ¿tienen financiamiento?',
    FALSE, 3,
    '{"wa_message_id":"wamid.TEST002IN002","timestamp":"2026-05-02T09:45:00Z","test":true}'::jsonb
),
(
    '18095550002', 'OUT', 'text',
    'Sí manejamos financiamiento. Para continuar necesito algunos datos. ¿Cuál es su situación laboral actual? (Empleado, dueño de negocio o trabajo independiente)',
    FALSE, 4,
    '{"wa_message_id":"wamid.TEST002OUT002","timestamp":"2026-05-02T09:45:10Z","test":true}'::jsonb
),
(
    '18095550002', 'IN', 'text',
    'Soy empleado, trabajo en una empresa de seguros',
    FALSE, 4,
    '{"wa_message_id":"wamid.TEST002IN003","timestamp":"2026-05-02T09:46:30Z","test":true}'::jsonb
),
(
    '18095550002', 'OUT', 'text',
    'Perfecto. ¿Y aproximadamente cuánto son sus ingresos mensuales?',
    FALSE, 5,
    '{"wa_message_id":"wamid.TEST002OUT003","timestamp":"2026-05-02T09:46:40Z","test":true}'::jsonb
);


-- ═══════════════════════════════════════════════════════════════════════════
-- SECCIÓN 4 — EXPLORACIÓN DE PRUEBA (chm_exploraciones)
-- Una sesión exploratoria para Lead 2 (ya vio 2 vehículos, pagina 2)
-- ═══════════════════════════════════════════════════════════════════════════

INSERT INTO chm_exploraciones (
    sender_phone,
    criterio_query,
    vehiculos_vistos,
    pagina_actual,
    total_resultados,
    ultimos_3_ids
)
VALUES (
    '18095550002',
    '{"precio_max": 30000, "combustible": "Gasolina"}'::jsonb,
    ARRAY[
        (SELECT id FROM inventario_charlies WHERE vehicle_id = 'TEST001' LIMIT 1),
        (SELECT id FROM inventario_charlies WHERE vehicle_id = 'TEST002' LIMIT 1)
    ],
    2,
    3,
    ARRAY[
        (SELECT id FROM inventario_charlies WHERE vehicle_id = 'TEST001' LIMIT 1),
        (SELECT id FROM inventario_charlies WHERE vehicle_id = 'TEST002' LIMIT 1)
    ]
)
ON CONFLICT (sender_phone) DO UPDATE SET
    criterio_query   = EXCLUDED.criterio_query,
    vehiculos_vistos = EXCLUDED.vehiculos_vistos,
    pagina_actual    = EXCLUDED.pagina_actual,
    total_resultados = EXCLUDED.total_resultados,
    ultimos_3_ids    = EXCLUDED.ultimos_3_ids,
    updated_at       = NOW();


-- ═══════════════════════════════════════════════════════════════════════════
-- SECCIÓN 5 — FOTOS TRADE-IN DE PRUEBA (chm_trade_in_fotos)
-- 3 fotos para Lead 3 (Carmen Reyes, Honda CR-V 2018)
-- ═══════════════════════════════════════════════════════════════════════════

INSERT INTO chm_trade_in_fotos (
    sender_phone,
    media_id,
    file_path,
    descripcion_ia,
    angulo_detectado,
    procesada
)
VALUES
(
    '18095550003',
    'media_TEST003_001',
    '/media/trade-ins/18095550003/001.jpg',
    'Honda CR-V 2018 blanco, frente en buen estado, sin abolladuras visibles.',
    'frente',
    TRUE
),
(
    '18095550003',
    'media_TEST003_002',
    '/media/trade-ins/18095550003/002.jpg',
    'Vista lateral derecha, pintura original, pequeño rasguño en puerta trasera.',
    'lateral_derecho',
    TRUE
),
(
    '18095550003',
    'media_TEST003_003',
    '/media/trade-ins/18095550003/003.jpg',
    'Interior limpio, tapicería sin manchas, pantalla táctil funcional.',
    'interior',
    TRUE
);


-- ═══════════════════════════════════════════════════════════════════════════
-- VERIFICACIÓN POST-INSERCIÓN
-- Ejecutar para confirmar que los datos quedaron correctos
-- ═══════════════════════════════════════════════════════════════════════════

SELECT
    'inventario_charlies (TEST)' AS tabla,
    COUNT(*)::TEXT AS registros
FROM inventario_charlies WHERE vehicle_id LIKE 'TEST%'

UNION ALL

SELECT
    'chm_leads_estado (es_prueba)',
    COUNT(*)::TEXT
FROM chm_leads_estado WHERE es_prueba = TRUE

UNION ALL

SELECT
    'chm_conversaciones_log (test phones)',
    COUNT(*)::TEXT
FROM chm_conversaciones_log WHERE sender_phone IN ('18095550001','18095550002','18095550003')

UNION ALL

SELECT
    'chm_trade_in_fotos (test)',
    COUNT(*)::TEXT
FROM chm_trade_in_fotos WHERE sender_phone = '18095550003'

UNION ALL

SELECT
    'chm_exploraciones (test)',
    COUNT(*)::TEXT
FROM chm_exploraciones WHERE sender_phone = '18095550002'

ORDER BY tabla;

-- Resultado esperado:
--  chm_conversaciones_log (test phones) | 7
--  chm_exploraciones (test)             | 1
--  chm_leads_estado (es_prueba)         | 3
--  chm_trade_in_fotos (test)            | 3
--  inventario_charlies (TEST)           | 5

-- Detalle de leads para verificar scoring y paso:
SELECT
    sender_phone,
    paso_actual,
    modo_inicial,
    nombre,
    nivel_lead,
    lead_score,
    metodo_pago,
    completado,
    handoff_activo,
    es_recurrente
FROM chm_leads_estado
WHERE es_prueba = TRUE
ORDER BY sender_phone;

COMMIT;


-- ═══════════════════════════════════════════════════════════════════════════
-- CLEANUP FINAL — ejecutar al terminar la sesión de pruebas
-- Descomentar y correr cuando se quiera limpiar todos los datos de prueba
-- ═══════════════════════════════════════════════════════════════════════════

-- BEGIN;
-- DELETE FROM chm_trade_in_fotos   WHERE sender_phone IN ('18095550001','18095550002','18095550003');
-- DELETE FROM chm_exploraciones    WHERE sender_phone IN ('18095550001','18095550002','18095550003');
-- DELETE FROM chm_conversaciones_log WHERE sender_phone IN ('18095550001','18095550002','18095550003');
-- DELETE FROM chm_message_locks    WHERE sender_phone IN ('18095550001','18095550002','18095550003');
-- DELETE FROM chm_leads_estado     WHERE sender_phone IN ('18095550001','18095550002','18095550003');
-- DELETE FROM inventario_charlies  WHERE vehicle_id LIKE 'TEST%';
-- COMMIT;
-- SELECT 'Cleanup completado' AS estado;
