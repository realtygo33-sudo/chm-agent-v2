-- ═══════════════════════════════════════════════════════════════════════════
-- CATÁLOGO MAESTRO CHARLIE'S MOTORS — V2.2 FINAL
-- Basado en BASE_DE_CONOCIMIENTO + observación inventario actual
-- Total: ~85 modelos con aliases para fuzzy matching
-- ═══════════════════════════════════════════════════════════════════════════

-- Limpiar antes de poblar (cuidado en producción)
-- TRUNCATE chm_catalogo RESTART IDENTITY CASCADE;

-- Marca aliases nivel general (para detección de typos)
-- Estos van como sub-aliases dentro de los modelos

-- ═══════════════════════════════════════════════════════════════════════════
-- KIA
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Kia', 'Soluto', 'Sedan', 'economico', ARRAY['kia soluto', 'soluto', 'solito', 'soluto kia'], TRUE),
('Kia', 'Sonet', 'SUV', 'economico', ARRAY['kia sonet', 'sonet', 'sonett', 'sonnet', 'sonet kia'], TRUE),
('Kia', 'Seltos', 'SUV', 'medio', ARRAY['kia seltos', 'seltos', 'seltoss', 'celtos', 'seltos kia'], TRUE),
('Kia', 'Sportage', 'SUV', 'medio', ARRAY['kia sportage', 'sportage', 'sportaje', 'esportage', 'sportage kia'], TRUE),
('Kia', 'Sorento', 'SUV', 'premium', ARRAY['kia sorento', 'sorento', 'sorente', 'sorrento', 'sorento limited', 'sorento kia'], TRUE),
('Kia', 'K3', 'Sedan', 'medio', ARRAY['kia k3', 'k3', 'kia ka3', 'ka3'], TRUE),
('Kia', 'K3 Cross', 'SUV', 'medio', ARRAY['kia k3 cross', 'k3 cross', 'k3cross', 'kia k3cross'], TRUE),
('Kia', 'Carnival', 'Minivan', 'premium', ARRAY['kia carnival', 'carnival', 'kia minivan'], TRUE),
('Kia', 'Telluride', 'SUV', 'premium', ARRAY['kia telluride', 'telluride', 'teluride'], TRUE),
('Kia', 'Niro', 'EV', 'medio', ARRAY['kia niro', 'niro', 'niro hibrido'], TRUE),
('Kia', 'EV6', 'EV', 'premium', ARRAY['kia ev6', 'ev6', 'kia electrico'], TRUE),
('Kia', 'Picanto', 'Sedan', 'economico', ARRAY['kia picanto', 'picanto', 'picantito'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- TOYOTA
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Toyota', 'Corolla', 'Sedan', 'medio', ARRAY['toyota corolla', 'corolla', 'corola', 'corrolla', 'corolla xli', 'corolla xle'], TRUE),
('Toyota', 'Camry', 'Sedan', 'medio', ARRAY['toyota camry', 'camry', 'camri', 'camry xle'], TRUE),
('Toyota', 'RAV4', 'SUV', 'medio', ARRAY['toyota rav4', 'rav4', 'rav 4', 'rav-4', 'ravfour', 'rav cuatro'], TRUE),
('Toyota', 'Highlander', 'SUV', 'premium', ARRAY['toyota highlander', 'highlander', 'jailander'], TRUE),
('Toyota', 'Hilux', 'Pickup', 'medio', ARRAY['toyota hilux', 'hilux', 'iluk', 'jilux', 'hilux 4x4'], TRUE),
('Toyota', 'Land Cruiser', 'SUV', 'lujo', ARRAY['toyota land cruiser', 'land cruiser', 'landcruiser', 'lc200', 'lc', 'land crusier'], TRUE),
('Toyota', 'Yaris', 'Sedan', 'economico', ARRAY['toyota yaris', 'yaris', 'jaris'], TRUE),
('Toyota', '4Runner', 'SUV', 'premium', ARRAY['toyota 4runner', '4runner', 'four runner', 'forrunner'], TRUE),
('Toyota', 'Tacoma', 'Pickup', 'premium', ARRAY['toyota tacoma', 'tacoma', 'takoma'], TRUE),
('Toyota', 'Prius', 'EV', 'medio', ARRAY['toyota prius', 'prius', 'prios', 'prius hibrido'], TRUE),
('Toyota', 'Fortuner', 'SUV', 'premium', ARRAY['toyota fortuner', 'fortuner', 'fortunner'], TRUE),
('Toyota', 'Tundra', 'Pickup', 'lujo', ARRAY['toyota tundra', 'tundra'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- MAZDA
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Mazda', 'CX-3', 'SUV', 'medio', ARRAY['mazda cx-3', 'cx-3', 'cx3', 'mazda cx3', 'cx 3'], TRUE),
('Mazda', 'CX-5', 'SUV', 'medio', ARRAY['mazda cx-5', 'cx-5', 'cx5', 'mazda cx5', 'cx 5', 'mazda cx 5'], TRUE),
('Mazda', 'CX-30', 'SUV', 'medio', ARRAY['mazda cx-30', 'cx-30', 'cx30', 'mazda cx30'], TRUE),
('Mazda', 'CX-50', 'SUV', 'premium', ARRAY['mazda cx-50', 'cx-50', 'cx50'], TRUE),
('Mazda', 'CX-60', 'SUV', 'premium', ARRAY['mazda cx-60', 'cx-60', 'cx60'], TRUE),
('Mazda', 'CX-90', 'SUV', 'premium', ARRAY['mazda cx-90', 'cx-90', 'cx90'], TRUE),
('Mazda', '3', 'Sedan', 'medio', ARRAY['mazda 3', 'mazda3', 'mazda tres', 'maxda 3'], TRUE),
('Mazda', '6', 'Sedan', 'medio', ARRAY['mazda 6', 'mazda6', 'maxda 6'], TRUE),
('Mazda', 'BT-50', 'Pickup', 'medio', ARRAY['mazda bt50', 'bt-50', 'bt50'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- BMW
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('BMW', 'X1', 'SUV', 'premium', ARRAY['bmw x1', 'x1', 'bm x1', 'vmw x1'], TRUE),
('BMW', 'X3', 'SUV', 'premium', ARRAY['bmw x3', 'x3', 'vmw x3'], TRUE),
('BMW', 'X5', 'SUV', 'lujo', ARRAY['bmw x5', 'x5', 'vmw x5'], TRUE),
('BMW', 'X6', 'SUV', 'lujo', ARRAY['bmw x6', 'x6'], TRUE),
('BMW', 'X7', 'SUV', 'lujo', ARRAY['bmw x7', 'x7'], TRUE),
('BMW', 'Serie 3', 'Sedan', 'premium', ARRAY['bmw 3', 'bmw serie 3', 'series 3', '3 series', 'bmw 320', 'bmw 330'], TRUE),
('BMW', 'Serie 5', 'Sedan', 'lujo', ARRAY['bmw 5', 'bmw serie 5', 'series 5', '5 series', 'bmw 530'], TRUE),
('BMW', 'M3', 'Sedan', 'lujo', ARRAY['bmw m3', 'm3'], TRUE),
('BMW', 'M5', 'Sedan', 'lujo', ARRAY['bmw m5', 'm5'], TRUE),
('BMW', 'iX', 'EV', 'lujo', ARRAY['bmw ix', 'ix', 'bmw electrico'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- MERCEDES-BENZ
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Mercedes-Benz', 'GLA', 'SUV', 'premium', ARRAY['mercedes gla', 'gla', 'mercede gla', 'mersede gla', 'benz gla'], TRUE),
('Mercedes-Benz', 'GLB', 'SUV', 'premium', ARRAY['mercedes glb', 'glb'], TRUE),
('Mercedes-Benz', 'GLC', 'SUV', 'premium', ARRAY['mercedes glc', 'glc', 'mercedes glc 300'], TRUE),
('Mercedes-Benz', 'GLE', 'SUV', 'lujo', ARRAY['mercedes gle', 'gle', 'mercedes gle 350'], TRUE),
('Mercedes-Benz', 'GLS', 'SUV', 'lujo', ARRAY['mercedes gls', 'gls'], TRUE),
('Mercedes-Benz', 'Clase C', 'Sedan', 'premium', ARRAY['mercedes c', 'c-class', 'clase c', 'mercedes c300', 'c180', 'c200'], TRUE),
('Mercedes-Benz', 'Clase E', 'Sedan', 'lujo', ARRAY['mercedes e', 'e-class', 'clase e', 'e350'], TRUE),
('Mercedes-Benz', 'Clase S', 'Sedan', 'lujo', ARRAY['mercedes s', 's-class', 'clase s', 's500'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- LEXUS
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Lexus', 'NX', 'SUV', 'premium', ARRAY['lexus nx', 'nx', 'lexus nx 300'], TRUE),
('Lexus', 'RX', 'SUV', 'premium', ARRAY['lexus rx', 'rx', 'lexus rx 350'], TRUE),
('Lexus', 'GX', 'SUV', 'lujo', ARRAY['lexus gx', 'gx', 'lexus gx 460'], TRUE),
('Lexus', 'LX', 'SUV', 'lujo', ARRAY['lexus lx', 'lx', 'lexus lx 570'], TRUE),
('Lexus', 'ES', 'Sedan', 'premium', ARRAY['lexus es', 'es', 'lexus es 350'], TRUE),
('Lexus', 'IS', 'Sedan', 'premium', ARRAY['lexus is', 'is', 'lexus is 300'], TRUE),
('Lexus', 'UX', 'SUV', 'medio', ARRAY['lexus ux', 'ux'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- GEELY
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Geely', 'GX3 Pro', 'SUV', 'economico', ARRAY['geely gx3', 'gx3 pro', 'gx 3', 'geeli gx3', 'gx3pro'], TRUE),
('Geely', 'Coolray', 'SUV', 'medio', ARRAY['geely coolray', 'coolray', 'cool ray', 'cooray', 'culray'], TRUE),
('Geely', 'Coolray NEO', 'SUV', 'medio', ARRAY['coolray neo', 'geely coolray neo', 'coolray n'], TRUE),
('Geely', 'Starray GK', 'SUV', 'medio', ARRAY['geely starray', 'starray', 'starray gk', 'star ray'], TRUE),
('Geely', 'Tugella', 'SUV', 'premium', ARRAY['geely tugella', 'tugella', 'togella'], TRUE),
('Geely', 'Monjaro', 'SUV', 'premium', ARRAY['geely monjaro', 'monjaro', 'monjaro 7'], TRUE),
('Geely', 'Atlas', 'SUV', 'medio', ARRAY['geely atlas', 'atlas', 'atlas pro'], TRUE),
('Geely', 'Emgrand', 'Sedan', 'economico', ARRAY['geely emgrand', 'emgrand'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- JETOUR
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Jetour', 'X70', 'SUV', 'medio', ARRAY['jetour x70', 'x70', 'jetour x 70'], TRUE),
('Jetour', 'X70 FL', 'SUV', 'medio', ARRAY['jetour x70 fl', 'x70 fl', 'x70fl'], TRUE),
('Jetour', 'X70 Plus', 'SUV', 'medio', ARRAY['jetour x70 plus', 'x70 plus'], TRUE),
('Jetour', 'X90', 'SUV', 'medio', ARRAY['jetour x90', 'x90', 'jetour x 90'], TRUE),
('Jetour', 'X90 Plus', 'SUV', 'premium', ARRAY['jetour x90 plus', 'x90 plus'], TRUE),
('Jetour', 'T2', 'SUV', 'medio', ARRAY['jetour t2', 't2', 'jetour ti dos'], TRUE),
('Jetour', 'Dashing', 'SUV', 'medio', ARRAY['jetour dashing', 'dashing', 'jetour dashin'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- FORTHING
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Forthing', 'T5 EVO', 'SUV', 'medio', ARRAY['forthing t5', 't5 evo', 'forthing t5 evo', 't5evo', 'forthing t 5'], TRUE),
('Forthing', 'T5 HEV', 'SUV', 'medio', ARRAY['forthing t5 hev', 't5 hev', 't5hev', 'forthing hibrido'], TRUE),
('Forthing', 'U-Tour', 'Minivan', 'medio', ARRAY['forthing u-tour', 'u-tour', 'utour'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- BESTUNE
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Bestune', 'T99', 'SUV', 'premium', ARRAY['bestune t99', 't99', 'bestiune t99'], TRUE),
('Bestune', 'T77', 'SUV', 'medio', ARRAY['bestune t77', 't77'], TRUE),
('Bestune', 'B70', 'Sedan', 'medio', ARRAY['bestune b70', 'b70'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- HYUNDAI
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Hyundai', 'Tucson', 'SUV', 'medio', ARRAY['hyundai tucson', 'tucson', 'tuscon', 'tusan', 'hunday tucson', 'jundai tucson'], TRUE),
('Hyundai', 'Santa Fe', 'SUV', 'premium', ARRAY['hyundai santa fe', 'santa fe', 'santafe', 'santa-fe'], TRUE),
('Hyundai', 'Elantra', 'Sedan', 'medio', ARRAY['hyundai elantra', 'elantra'], TRUE),
('Hyundai', 'Accent', 'Sedan', 'economico', ARRAY['hyundai accent', 'accent', 'asent'], TRUE),
('Hyundai', 'Creta', 'SUV', 'economico', ARRAY['hyundai creta', 'creta'], TRUE),
('Hyundai', 'Palisade', 'SUV', 'premium', ARRAY['hyundai palisade', 'palisade'], TRUE),
('Hyundai', 'Kona', 'SUV', 'medio', ARRAY['hyundai kona', 'kona'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- HONDA
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Honda', 'Civic', 'Sedan', 'medio', ARRAY['honda civic', 'civic', 'cibic', 'honda cibic'], TRUE),
('Honda', 'Accord', 'Sedan', 'medio', ARRAY['honda accord', 'accord', 'acor'], TRUE),
('Honda', 'CR-V', 'SUV', 'medio', ARRAY['honda crv', 'cr-v', 'crv', 'honda cr-v', 'cer ve'], TRUE),
('Honda', 'HR-V', 'SUV', 'medio', ARRAY['honda hrv', 'hr-v', 'hrv'], TRUE),
('Honda', 'Pilot', 'SUV', 'premium', ARRAY['honda pilot', 'pilot', 'piloto honda'], TRUE),
('Honda', 'Passport', 'SUV', 'premium', ARRAY['honda passport', 'passport'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- TESLA
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Tesla', 'Model 3', 'EV', 'premium', ARRAY['tesla 3', 'model 3', 'tesla model 3', 'tesla tres'], TRUE),
('Tesla', 'Model Y', 'EV', 'premium', ARRAY['tesla y', 'model y', 'tesla model y'], TRUE),
('Tesla', 'Model S', 'EV', 'lujo', ARRAY['tesla s', 'model s', 'tesla model s'], TRUE),
('Tesla', 'Model X', 'EV', 'lujo', ARRAY['tesla x', 'model x', 'tesla model x'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- BYD
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('BYD', 'Atto 3', 'EV', 'medio', ARRAY['byd atto 3', 'atto 3', 'atto3', 'atto'], TRUE),
('BYD', 'Dolphin', 'EV', 'medio', ARRAY['byd dolphin', 'dolphin', 'dolfin'], TRUE),
('BYD', 'Seal', 'EV', 'premium', ARRAY['byd seal', 'seal'], TRUE),
('BYD', 'Song', 'EV', 'medio', ARRAY['byd song', 'song'], TRUE),
('BYD', 'Han', 'EV', 'premium', ARRAY['byd han', 'han'], TRUE),
('BYD', 'Yuan Plus', 'EV', 'medio', ARRAY['byd yuan', 'yuan plus', 'byd yuan plus'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- FORD
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Ford', 'Escape', 'SUV', 'medio', ARRAY['ford escape', 'escape', 'ford escap'], TRUE),
('Ford', 'Explorer', 'SUV', 'premium', ARRAY['ford explorer', 'explorer'], TRUE),
('Ford', 'Edge', 'SUV', 'premium', ARRAY['ford edge', 'edge'], TRUE),
('Ford', 'F-150', 'Pickup', 'premium', ARRAY['ford f150', 'f-150', 'f150', 'ford fifteen'], TRUE),
('Ford', 'Ranger', 'Pickup', 'medio', ARRAY['ford ranger', 'ranger', 'ranjer'], TRUE),
('Ford', 'Mustang', 'Deportivo', 'premium', ARRAY['ford mustang', 'mustang'], TRUE),
('Ford', 'Bronco', 'SUV', 'premium', ARRAY['ford bronco', 'bronco'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- VOLVO
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Volvo', 'XC40', 'SUV', 'premium', ARRAY['volvo xc40', 'xc40'], TRUE),
('Volvo', 'XC60', 'SUV', 'premium', ARRAY['volvo xc60', 'xc60'], TRUE),
('Volvo', 'XC90', 'SUV', 'lujo', ARRAY['volvo xc90', 'xc90'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- PORSCHE
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Porsche', 'Macan', 'SUV', 'lujo', ARRAY['porsche macan', 'macan', 'porshe macan'], TRUE),
('Porsche', 'Cayenne', 'SUV', 'lujo', ARRAY['porsche cayenne', 'cayenne'], TRUE),
('Porsche', '911', 'Deportivo', 'lujo', ARRAY['porsche 911', '911'], TRUE),
('Porsche', 'Taycan', 'EV', 'lujo', ARRAY['porsche taycan', 'taycan'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- MASERATI
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Maserati', 'Levante', 'SUV', 'lujo', ARRAY['maserati levante', 'levante'], TRUE),
('Maserati', 'Ghibli', 'Sedan', 'lujo', ARRAY['maserati ghibli', 'ghibli'], TRUE),
('Maserati', 'Quattroporte', 'Sedan', 'lujo', ARRAY['maserati quattroporte', 'quattroporte'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- JAC
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('JAC', 'JS4', 'SUV', 'economico', ARRAY['jac js4', 'js4'], TRUE),
('JAC', 'JS6', 'SUV', 'medio', ARRAY['jac js6', 'js6'], TRUE),
('JAC', 'JS8', 'SUV', 'medio', ARRAY['jac js8', 'js8'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- PEUGEOT
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Peugeot', '208', 'Sedan', 'economico', ARRAY['peugeot 208', '208', 'peugeot doscientos ocho'], TRUE),
('Peugeot', '2008', 'SUV', 'medio', ARRAY['peugeot 2008', '2008'], TRUE),
('Peugeot', '3008', 'SUV', 'medio', ARRAY['peugeot 3008', '3008'], TRUE),
('Peugeot', '5008', 'SUV', 'medio', ARRAY['peugeot 5008', '5008'], TRUE),
('Peugeot', '508', 'Sedan', 'medio', ARRAY['peugeot 508', '508'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- NISSAN
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Nissan', 'Sentra', 'Sedan', 'medio', ARRAY['nissan sentra', 'sentra', 'nisan sentra'], TRUE),
('Nissan', 'Altima', 'Sedan', 'medio', ARRAY['nissan altima', 'altima'], TRUE),
('Nissan', 'Kicks', 'SUV', 'economico', ARRAY['nissan kicks', 'kicks', 'kiks'], TRUE),
('Nissan', 'X-Trail', 'SUV', 'medio', ARRAY['nissan x-trail', 'x-trail', 'xtrail', 'nissan xtrail'], TRUE),
('Nissan', 'Pathfinder', 'SUV', 'premium', ARRAY['nissan pathfinder', 'pathfinder'], TRUE),
('Nissan', 'Frontier', 'Pickup', 'medio', ARRAY['nissan frontier', 'frontier'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- CHEVROLET
-- ═══════════════════════════════════════════════════════════════════════════
INSERT INTO chm_catalogo (marca, modelo, segmento, rango_precio, aliases, revisado_manual) VALUES
('Chevrolet', 'Tracker', 'SUV', 'medio', ARRAY['chevrolet tracker', 'chevy tracker', 'tracker'], TRUE),
('Chevrolet', 'Captiva', 'SUV', 'medio', ARRAY['chevrolet captiva', 'chevy captiva', 'captiva'], TRUE),
('Chevrolet', 'Silverado', 'Pickup', 'premium', ARRAY['chevrolet silverado', 'chevy silverado', 'silverado'], TRUE),
('Chevrolet', 'Tahoe', 'SUV', 'lujo', ARRAY['chevrolet tahoe', 'chevy tahoe', 'tahoe'], TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- VERIFICACIÓN
-- ═══════════════════════════════════════════════════════════════════════════

-- Contar modelos por marca
SELECT marca, COUNT(*) AS total_modelos
FROM chm_catalogo
WHERE activo = TRUE
GROUP BY marca
ORDER BY marca;

-- Total de modelos en catálogo
SELECT COUNT(*) AS total_modelos_catalogo FROM chm_catalogo WHERE activo = TRUE;
-- Esperado: ~85 modelos

-- Verificar que aliases están bien cargados
SELECT marca, modelo, array_length(aliases, 1) AS cantidad_aliases
FROM chm_catalogo
WHERE activo = TRUE
ORDER BY cantidad_aliases DESC
LIMIT 10;

-- Test de búsqueda fuzzy
-- SELECT * FROM resolver_modelo('vmw');         -- Debería devolver BMW
-- SELECT * FROM resolver_modelo('kia sorente'); -- Debería devolver Kia Sorento
-- SELECT * FROM resolver_modelo('rav cuatro');  -- Debería devolver Toyota RAV4
