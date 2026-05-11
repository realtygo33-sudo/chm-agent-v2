# Suite de Pruebas — CHM Agent v2.2 "Carlos"
**Total escenarios:** 50 | **Críticos (⚠️):** 20 | **Fecha base:** 2026-05-02

## Instrucciones generales

**Endpoint de prueba:**
```
POST https://realtygo-n8n.jk7rr3.easypanel.host/webhook-test/{webhook_id}
Content-Type: application/json
```

**Formato base del payload WhatsApp:**
```json
{
  "object": "whatsapp_business_account",
  "entry": [{
    "changes": [{
      "value": {
        "messaging_product": "whatsapp",
        "metadata": { "phone_number_id": "936140748825047" },
        "contacts": [{ "profile": { "name": "Test CHM" }, "wa_id": "{SENDER_PHONE}" }],
        "messages": [{
          "from": "{SENDER_PHONE}",
          "id": "wamid.test_{TEST_ID}",
          "timestamp": "{UNIX_TS}",
          "type": "text",
          "text": { "body": "{MESSAGE}" }
        }]
      },
      "field": "messages"
    }]
  }]
}
```

**Teléfonos de prueba** (usar `es_prueba = true` en DB):
- Nuevo: `18095550001`
- Recurrente activo: `18095550002`
- Recurrente lejano: `18095550003`

**Antes de cada grupo:** limpiar estado con:
```sql
DELETE FROM chm_leads_estado   WHERE sender_phone LIKE '1809555%';
DELETE FROM chm_message_locks  WHERE sender_phone LIKE '1809555%';
DELETE FROM chm_conversaciones_log WHERE sender_phone LIKE '1809555%';
```

**Convención de resultados:** `✅ PASS` | `❌ FAIL` | `⚠️ CRÍTICO` (bloqueante go-live)

---

## GRUPO A — Bienvenida y captura de nombre (5 escenarios)

---

### A1. Cliente nuevo dice "Hola" ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Hola" } }
```

**Output esperado del bot:**
> Mensaje de bienvenida de Carlos (texto). Debe mencionar Charlie's Motors, presentarse como asistente virtual, y pedir el nombre del cliente. No debe mostrar ningún vehículo ni pregunta de producto todavía.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `sender_phone` | `18095550001` |
| `paso_actual` | `0` |
| `completado` | `false` |
| `nombre` | `NULL` |
| `es_prueba` | `true` (si se marcó el sender) |

**Pasos para verificar:**
1. POST el payload al webhook.
2. Confirmar que WhatsApp recibe el mensaje de bienvenida.
3. `SELECT paso_actual, nombre FROM chm_leads_estado WHERE sender_phone = '18095550001';` → paso 0, nombre NULL.
4. Verificar que no se creó lock residual: `SELECT * FROM chm_message_locks WHERE sender_phone = '18095550001';` → 0 filas.

---

### A2. Cliente nuevo manda audio "klk manín"

**Input:**
```json
{
  "type": "audio",
  "from": "18095550001",
  "audio": { "id": "audio_test_001", "mime_type": "audio/ogg; codecs=opus" }
}
```

**Output esperado del bot:**
> Carlos responde en texto indicando que no procesa notas de voz, pero que está listo para ayudar. Pide que escriba su nombre para comenzar. NO debe fallar ni quedar en silencio.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `paso_actual` | `0` |
| `nombre` | `NULL` |

**Pasos para verificar:**
1. Verificar que el bot responde (no silencio).
2. Verificar que `msg_type = 'audio'` fue registrado en `chm_conversaciones_log`.
3. No debe crearse un lock residual.

---

### A3. Cliente abre con consulta directa "¿tienen Coolray?" ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "¿tienen Coolray?" } }
```

**Output esperado del bot:**
> Carlos detecta intención de `consulta_directa` con vehículo "Coolray". Comportamiento esperado: **primero pide el nombre** antes de buscar (flujo `consulta_directa_inicial`), o alternativamente pregunta el nombre e inicia búsqueda en paralelo. No debe mostrar vehículo sin tener nombre.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `paso_actual` | `0` |
| `modo_inicial` | `'directo'` (pre-set) o `NULL` |

**Pasos para verificar:**
1. Revisar en `chm_conversaciones_log` que el mensaje fue registrado como `IN`.
2. Confirmar que el bot NO envió tarjeta de vehículo todavía.
3. Confirmar que la respuesta incluye solicitud de nombre.

---

### A4. Cliente manda solo emoji

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "🙋‍♂️" } }
```

**Output esperado del bot:**
> Carlos trata el emoji como saludo. Responde con bienvenida y solicitud de nombre. No debe fallar al parsear.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `paso_actual` | `0` |

**Pasos para verificar:**
1. Bot responde (no error 500).
2. `chm_conversaciones_log` registra el emoji como contenido.
3. No hay lock residual.

---

### A5. Cliente manda imagen sin texto (sin caption)

**Input:**
```json
{
  "type": "image",
  "from": "18095550001",
  "image": { "id": "img_test_001", "mime_type": "image/jpeg" }
}
```

**Output esperado del bot:**
> Carlos responde pidiendo el nombre primero. En estado paso_actual=0 no debe intentar procesar la imagen como referencia de vehículo. Puede indicar amablemente que la imagen fue recibida.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `paso_actual` | `0` |

**Pasos para verificar:**
1. Bot responde con texto (no silencio).
2. No se dispara el workflow de Trade-in (ese es para fotos en paso 3).

---

## GRUPO B — Modo Directo (8 escenarios)

*Prerrequisito: cliente con nombre ya capturado (paso_actual ≥ 1).*

---

### B1. Pide modelo exacto que existe en stock ⚠️

**Setup:** `UPDATE chm_leads_estado SET paso_actual=1, nombre='Pedro', modo_inicial=NULL WHERE sender_phone='18095550001';`

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Busco un Toyota RAV4" } }
```

**Output esperado del bot:**
> Carlos devuelve tarjeta interactiva de WhatsApp con: foto del RAV4, precio en USD, specs básicos, botones `Sí, ese es` / `No es ese`. Si hay más de un RAV4 (diferentes años), muestra lista numerada.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `paso_actual` | `2` |
| `modo_inicial` | `'directo'` |
| `vehiculo_interes` | `'Toyota RAV4 {año}'` |

**Pasos para verificar:**
1. Mensaje recibido en WhatsApp como `type: interactive` con botones.
2. `SELECT modo_inicial, vehiculo_interes FROM chm_leads_estado WHERE sender_phone='18095550001';`
3. Verificar que `PG: Buscar Vehiculo` encontró al menos 1 resultado.

---

### B2. Pide modelo exacto que NO existe en stock ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "¿tienen BMW X5?" } }
```

**Output esperado del bot:**
> Carlos informa que no tiene ese modelo en inventario actualmente. Ofrece alternativas (SUVs similares) o sugiere explorar el catálogo. No debe responder silencio ni error.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `vehiculo_interes` | `'BMW X5'` o `NULL` |
| `paso_actual` | `1` (no avanza si no encuentra) |

**Pasos para verificar:**
1. Bot responde con mensaje de "no tenemos" + alternativa.
2. `PG: Buscar Vehiculo` devolvió 0 resultados → `vehiculo_encontrado: false`.
3. No se envía tarjeta vacía.

---

### B3. Pide marca + modelo + año específico

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Kia Sportage 2022" } }
```

**Output esperado del bot:**
> Carlos busca con filtro de año. Si existe el 2022, muestra esa unidad específica. Si solo hay 2021 o 2023, muestra el más cercano y aclara el año.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `vehiculo_interes` | `'Kia Sportage 2022'` |
| `modo_inicial` | `'directo'` |

**Pasos para verificar:**
1. Confirmar que `step_params.vehiculo.anio = 2022` fue pasado al query.
2. La tarjeta muestra el año correcto o aclara disponibilidad.

---

### B4. Pide "algo similar a [foto]"

**Input:**
```json
{
  "type": "image",
  "from": "18095550001",
  "image": { "id": "img_ref_001", "mime_type": "image/jpeg" },
  "caption": "Quiero algo así o parecido"
}
```

**Output esperado del bot:**
> Carlos reconoce la intención de referencia visual, guarda la imagen como `vehiculo_referencia_imagen`, y redirige a modo exploratorio pidiendo más datos (presupuesto, tipo preferido).

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `vehiculo_referencia_imagen` | JSONB con `media_id` |
| `modo_inicial` | `'exploratorio'` |

**Pasos para verificar:**
1. `SELECT vehiculo_referencia_imagen FROM chm_leads_estado WHERE sender_phone='18095550001';` → no NULL.
2. Bot pregunta por criterios adicionales.

---

### B5. Dice "no es ese" tras ver el directo ⚠️

**Setup:** cliente en paso_actual=2 con modo_inicial='directo'.

**Input:**
```json
{
  "type": "interactive",
  "from": "18095550001",
  "interactive": {
    "type": "button_reply",
    "button_reply": { "id": "btn_no_es_este", "title": "No es ese" }
  }
}
```

**Output esperado del bot:**
> Carlos vuelve al paso 1, pide nuevo criterio de búsqueda. No resetea nombre ni modo.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `paso_actual` | `1` |
| `modo_inicial` | `'directo'` (conservado) |

**Pasos para verificar:**
1. Bot envía mensaje pidiendo nueva búsqueda.
2. `paso_actual` vuelve a 1.

---

### B6. Pregunta precio mientras ve el directo

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "¿cuánto cuesta?" } }
```

**Output esperado del bot:**
> Carlos responde con el precio del vehículo que está visualizando (recuperado de estado). Si no hay vehículo seleccionado, aclara que no ha elegido uno todavía.

**Pasos para verificar:**
1. Bot incluye el precio en USD en su respuesta.
2. No avanza de paso innecesariamente.

---

### B7. Pregunta financiamiento mientras ve el directo

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "¿puedo financiarlo con el banco?" } }
```

**Output esperado del bot:**
> Carlos informa que sí trabajan con financiamiento, y propone avanzar al paso de método de pago para recopilar datos. Botones: `Contado` / `Financiamiento`.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `paso_actual` | `4` (método pago) |

**Pasos para verificar:**
1. Bot envía botones interactivos de método de pago.
2. paso_actual avanza a 4.

---

### B8. Doble match: misma marca, distintos modelos

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "busco un Toyota" } }
```

**Output esperado del bot:**
> Carlos detecta búsqueda ambigua (solo marca, sin modelo). Devuelve lista de Toyotas disponibles (máx 3) con precios. Pide que elija o especifique modelo.

**Pasos para verificar:**
1. `vehiculo_encontrado: true`, `ambiguo: true` en el output del Code node.
2. Bot responde con lista numerada, no con botones de confirmación.

---

## GRUPO C — Modo Exploratorio (8 escenarios)

---

### C1. "Algo bueno" sin más datos

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Quiero algo bueno" } }
```

**Output esperado del bot:**
> Carlos detecta `consulta_exploratoria` genérica. Hace preguntas clarificadoras: tipo de vehículo preferido (SUV, sedan, pickup) o presupuesto. No lanza búsqueda sin filtros.

**Pasos para verificar:**
1. LLM infirió `intencion = 'consulta_exploratoria'` con `ai.necesita_clarificacion = true`.
2. Bot no devuelve tarjeta de vehículo todavía.

---

### C2. "Yipeta familiar" ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Busco una yipeta familiar" } }
```

**Output esperado del bot:**
> Carlos entiende "yipeta" = SUV (dominicanismo). Muestra hasta 3 SUVs del inventario con tarjetas, botones `Ver más` / `Este me interesa`.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `modo_inicial` | `'exploratorio'` |
| `paso_actual` | `2` |

**Pasos para verificar:**
1. `filtros_exploratorios.segmento = 'SUV'` en datos_lead.
2. Bot envía tarjetas con opciones.
3. `vehiculos_vistos` en datos_lead tiene los IDs mostrados.

---

### C3. "Carro pequeño económico"

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Necesito un carro pequeño y económico" } }
```

**Output esperado del bot:**
> Carlos filtra por segmento Sedan/Hatchback y precio menor (inferido). Muestra opciones ordenadas por precio ascendente.

**Pasos para verificar:**
1. Query a `PG: Exploratorio` incluye filtro de segmento o precio_max bajo.
2. Opciones mostradas son sedanes o compactos.

---

### C4. Presupuesto sin marca: "tengo 1 millón" ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Tengo como un millón de pesos para gastar" } }
```

**Output esperado del bot:**
> Carlos convierte RD$1,000,000 → USD ~$17,200 (tasa ~58 RD$/USD). Busca vehículos con `precio_usd <= 17200`. Si no hay opciones en ese rango, lo informa claramente.

**Pasos para verificar:**
1. LLM extrae `filtros_exploratorios.precio_max` en USD.
2. Query usa el valor convertido correctamente.
3. Opciones mostradas tienen precio ≤ lo buscado.

---

### C5. Pide "ver más opciones" 3 veces seguidas

**Setup:** cliente en paso_actual=2, modo exploratorio, con 3 vehículos vistos.

**Input (repetir 3 veces):**
```json
{
  "type": "interactive",
  "from": "18095550001",
  "interactive": { "button_reply": { "id": "btn_ver_mas" } }
}
```

**Output esperado del bot:**
> Cada paginación muestra 3 vehículos distintos, nunca repite los ya vistos. Al tercer click, si se agotaron, muestra `btn_opciones_agotadas` o mensaje de fin de catálogo.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `datos_lead.vehiculos_vistos` | Array con 9 IDs distintos (si hay stock) |
| `paso_actual` | `2` |

**Pasos para verificar:**
1. `vehiculos_vistos` crece con cada paginación.
2. No hay IDs repetidos entre páginas.
3. La query usa `NOT (ic.id = ANY($1::integer[]))`.

---

### C6. Se agotan opciones sin elegir ⚠️

**Setup:** cliente con todos los vehículos disponibles ya en `vehiculos_vistos`.

**Input:**
```json
{
  "type": "interactive",
  "from": "18095550001",
  "interactive": { "button_reply": { "id": "btn_opciones_agotadas" } }
}
```

**Output esperado del bot:**
> Carlos informa que mostró todo el catálogo disponible. Ofrece: ampliar criterios de búsqueda, o hablar con el asesor para opciones especiales.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `paso_actual` | `2` o `PASO_2B_AGOTADO` |

**Pasos para verificar:**
1. Bot no envía tarjeta vacía.
2. Ofrece alternativas claras.

---

### C7. Cambia de criterio en medio del flujo

**Setup:** cliente en paso_actual=2 explorando SUVs.

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "mejor muéstrame pickups, las yipetas no me convencen" } }
```

**Output esperado del bot:**
> Carlos detecta cambio de criterio, resetea `vehiculos_vistos`, actualiza filtros a pickup/truck, muestra nuevas opciones.

**Pasos para verificar:**
1. `vehiculos_vistos` se limpia o reinicia.
2. Nuevos vehículos mostrados son pickups.

---

### C8. Pide comparativo de 2 vehículos vistos

**Setup:** cliente ha visto RAV4 y Tucson en la sesión.

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "¿cuál es mejor, el RAV4 o el Tucson?" } }
```

**Output esperado del bot:**
> Carlos genera comparativo básico (via LLM) con los specs disponibles en inventario: precio, motor, transmisión. Evita emitir juicio de valor ("el mejor es...") y deja la decisión al cliente.

**Pasos para verificar:**
1. Bot responde con tabla comparativa o texto con specs de ambos.
2. No avanza de paso sin que el cliente elija.

---

## GRUPO D — Trade-in (6 escenarios)

*Prerrequisito: cliente en paso_actual=3 (trade-in).*

---

### D1. Sí trade-in + 3 fotos ⚠️

**Setup:** cliente en paso_actual=3.

**Input secuencia:**
1. `{ "interactive": { "button_reply": { "id": "btn_tradein_si" } } }`
2. `{ "type": "image", "image": { "id": "img_ti_001" } }`
3. `{ "type": "image", "image": { "id": "img_ti_002" } }`
4. `{ "type": "image", "image": { "id": "img_ti_003" } }`

**Output esperado del bot:**
> Carlos confirma recepción de cada foto. Tras la última, informa que el asesor analizará el trade-in y avanza al paso de método de pago.
> Workflow `08_WORKFLOW_EVALUACION_TRADEIN` debe dispararse.

**Estado esperado en `chm_leads_estado`:**
| Campo | Valor |
|-------|-------|
| `trade_in` | `'SI'` |
| `trade_in_fotos_count` | `3` |
| `paso_actual` | `4` |

**Estado esperado en `chm_trade_in_fotos`:**
- 3 filas con `sender_phone = '18095550001'`, `procesada = false` (hasta que el workflow las procese).

**Pasos para verificar:**
1. 3 filas en `SELECT * FROM chm_trade_in_fotos WHERE sender_phone='18095550001';`
2. Email al asesor recibido en `realtygo33@gmail.com`.
3. `trade_in_fotos_count = 3` en leads_estado.

---

### D2. Sí trade-in + 8 fotos (límite máximo)

**Input:** misma secuencia con 8 imágenes.

**Output esperado del bot:**
> Carlos acepta las 8 fotos. No debe fallar ni truncar sin avisar.

**Estado esperado:**
- 8 filas en `chm_trade_in_fotos`.
- `trade_in_fotos_count = 8`.

**Pasos para verificar:**
1. `SELECT COUNT(*) FROM chm_trade_in_fotos WHERE sender_phone='18095550001';` → 8.
2. Workflow trade-in procesa las primeras 8 sin error.

---

### D3. Sí trade-in + 9 fotos (rechazar la 9na) ⚠️

**Input:** secuencia con 9 imágenes.

**Output esperado del bot:**
> Carlos acepta las primeras 8 y rechaza la novena con mensaje: _"Ya recibí las 8 fotos máximo. Seguimos con el proceso."_

**Estado esperado:**
- Exactamente 8 filas en `chm_trade_in_fotos`.
- `trade_in_fotos_count = 8`.

**Pasos para verificar:**
1. 9na imagen no genera fila nueva en DB.
2. Bot envía mensaje de límite alcanzado.

---

### D4. Sí trade-in sin fotos (botón "sin fotos")

**Input secuencia:**
1. `{ "interactive": { "button_reply": { "id": "btn_tradein_si" } } }`
2. `{ "interactive": { "button_reply": { "id": "btn_sin_fotos" } } }`

**Output esperado del bot:**
> Carlos registra trade-in sin fotos y avanza. Informa que el asesor evaluará presencialmente.

**Estado esperado:**
- `trade_in = 'SI'`, `trade_in_fotos_count = 0`.
- `paso_actual = 4`.

---

### D5. No trade-in ⚠️

**Input:**
```json
{ "interactive": { "button_reply": { "id": "btn_tradein_no" } } }
```

**Output esperado del bot:**
> Carlos salta directo a paso de método de pago. Muestra botones `Contado` / `Financiamiento`.

**Estado esperado:**
- `trade_in = 'NO'`, `paso_actual = 4`.

**Pasos para verificar:**
1. Bot envía interactive message con botones de pago.
2. `paso_actual = 4`.
3. No se crean filas en `chm_trade_in_fotos`.

---

### D6. Cambia de "Sí" a "No" después

**Setup:** cliente dijo "sí trade-in", ya en paso de datos de trade-in.

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "mejor olvida el trade-in, prefiero venderlo aparte" } }
```

**Output esperado del bot:**
> Carlos actualiza el estado: `trade_in = 'NO'`, elimina datos de trade-in registrados, avanza a método de pago.

**Pasos para verificar:**
1. `trade_in = 'NO'` en la DB.
2. Bot confirma el cambio y avanza.

---

## GRUPO E — Financiamiento y validaciones (8 escenarios)

---

### E1. Cédula formato correcto válido ⚠️

**Setup:** cliente en paso_actual=9 (datos personales).

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Mi cédula es 402-2831498-5" } }
```

**Output esperado del bot:**
> Carlos valida el dígito verificador de la cédula dominicana, acepta, y confirma registro. Avanza al paso de cierre.

**Estado esperado:**
- `cedula = '4022831498'` (normalizada sin guiones).
- `cedula_valida = true`.
- `paso_actual = 9` (cierre).

**Pasos para verificar:**
1. `SELECT cedula, cedula_valida FROM chm_leads_estado WHERE sender_phone='18095550001';`
2. `cedula_valida = true`.

---

### E2. Cédula formato correcto inválido (dígito verificador) ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "402-2831498-6" } }
```

**Output esperado del bot:**
> Carlos detecta que el dígito verificador es incorrecto. Responde: _"Esa cédula no parece válida, ¿me la puedes confirmar?"_. No avanza de paso.

**Estado esperado:**
- `cedula_valida = false`.
- `paso_actual` sin cambio.

**Pasos para verificar:**
1. `cedula_valida = false` en DB.
2. Bot pide reingreso sin avanzar.

---

### E3. Cédula formato incorrecto

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "12345678" } }
```

**Output esperado del bot:**
> Carlos reconoce que no es formato de cédula RD (debe tener 11 dígitos). Pide formato correcto: `XXX-XXXXXXX-X`.

**Pasos para verificar:**
1. Bot responde con instrucción de formato.
2. No se guarda valor inválido en DB.

---

### E4. Provincia conocida exacta ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Vivo en Santiago" } }
```

**Output esperado del bot:**
> Carlos acepta "Santiago" como provincia válida. Avanza al siguiente campo.

**Estado esperado:**
- `provincia_normalizada = 'Santiago'`.
- `score_datos += 4` (verificar en score_desglose).

**Pasos para verificar:**
1. `SELECT provincia_normalizada FROM chm_leads_estado WHERE sender_phone='18095550001';` → `'Santiago'`.

---

### E5. Sector que mapea a provincia (Gurabo → Santiago) ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Soy de Gurabo" } }
```

**Output esperado del bot:**
> LLM mapea Gurabo (sector de Santiago) → provincia "Santiago". Carlos acepta y confirma.

**Estado esperado:**
- `provincia_normalizada = 'Santiago'` (no "Gurabo").

**Pasos para verificar:**
1. `SELECT provincia_normalizada FROM chm_leads_estado;` → `'Santiago'`.
2. Verificar que el LLM hizo la inferencia geográfica correcta.

---

### E6. Provincia desconocida

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Soy de San Jerónimo" } }
```

**Output esperado del bot:**
> Carlos no reconoce "San Jerónimo" como provincia conocida. Pide confirmar o seleccionar de opciones. No debe fallar ni guardar valor inválido sin aclaración.

**Pasos para verificar:**
1. Bot responde pidiendo aclaración o mostrando lista de provincias.
2. `provincia_normalizada` queda NULL o en espera de confirmación.

---

### E7. Ingresos en cifra: "gano como 800 mil"

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "gano como 800 mil pesos al mes" } }
```

**Output esperado del bot:**
> LLM extrae 800,000 RD$ → rango `'50_80k'` (USD). Carlos confirma y avanza.

**Estado esperado:**
- `ingresos = '50_80k'` en datos_lead.

**Pasos para verificar:**
1. `SELECT datos_lead->>'ingresos' FROM chm_leads_estado;` → `'50_80k'`.

---

### E8. Ingresos en audio

**Input:**
```json
{ "type": "audio", "from": "18095550001", "audio": { "id": "audio_ingresos_001" } }
```

**Output esperado del bot:**
> Carlos no transcribe audio. Responde pidiendo que escriba el monto de sus ingresos en texto. No falla.

**Pasos para verificar:**
1. Bot responde solicitando texto.
2. `ingresos` permanece NULL en datos_lead.

---

## GRUPO F — Recurrentes y memoria (6 escenarios)

---

### F1. Cliente vuelve en menos de 30 minutos ⚠️

**Setup:** `UPDATE chm_leads_estado SET paso_actual=5, updated_at=NOW()-INTERVAL '10 minutes', nombre='Ana', modo_inicial='directo', vehiculo_interes='Kia Sportage 2022' WHERE sender_phone='18095550001';`

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Hola, sigo aquí" } }
```

**Output esperado del bot:**
> Carlos reconoce que Ana estaba en el paso 5 hace 10 minutos. Continúa el flujo directamente sin bienvenida larga. `ventana = 'activo'`.

**Pasos para verificar:**
1. Bot NO muestra bienvenida completa.
2. `paso_actual` se mantiene en 5 o avanza correctamente.
3. `tipo_recurrencia = 'activo'` o flujo sin interrupción.

---

### F2. Cliente vuelve entre 30min y 6h ⚠️

**Setup:** `UPDATE chm_leads_estado SET paso_actual=5, updated_at=NOW()-INTERVAL '2 hours', nombre='Ana' WHERE sender_phone='18095550001';`

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Buenas" } }
```

**Output esperado del bot:**
> Carlos pregunta si quiere continuar donde quedó o empezar de nuevo. Botones: `Continuar` / `Nueva consulta`. `ventana = '30min_6h'`, `tipo_recurrencia = 'incompleto'`.

**Pasos para verificar:**
1. Bot envía interactive message con botones.
2. `tipo_recurrencia` inferido correctamente por el Code: Parse & Route.

---

### F3. Cliente vuelve entre 6h y 7 días

**Setup:** `UPDATE chm_leads_estado SET paso_actual=3, updated_at=NOW()-INTERVAL '3 days', nombre='Ana' WHERE sender_phone='18095550001';`

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Buenas tardes" } }
```

**Output esperado del bot:**
> Carlos saluda a Ana como cliente conocida pero inicia nueva consulta. Puede mencionar que recuerda su interés anterior. `ventana = '6h_7d'`.

**Pasos para verificar:**
1. Bot no intenta continuar el paso 3 sin contexto.
2. Bienvenida personalizada (menciona el nombre).

---

### F4. Cliente vuelve entre 7 y 180 días (lejano)

**Setup:** `UPDATE chm_leads_estado SET paso_actual=7, updated_at=NOW()-INTERVAL '15 days', nombre='Ana', vehiculo_interes='Toyota RAV4 2022' WHERE sender_phone='18095550001';`

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Hola de nuevo" } }
```

**Output esperado del bot:**
> Carlos saluda como cliente "que regresa después de tiempo". Recuerda el vehículo de interés (RAV4). Ofrece búsqueda nueva manteniendo perfil. `ventana = '7d_6m'`.

**Pasos para verificar:**
1. Bot menciona vehículo anterior o pregunta si sigue interesado.
2. No resetea nombre ni historial base.

---

### F5. Cliente vuelve después de 6 meses (reset completo)

**Setup:** `UPDATE chm_leads_estado SET paso_actual=9, completado=true, updated_at=NOW()-INTERVAL '7 months', nombre='Ana' WHERE sender_phone='18095550001';`

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "Hola" } }
```

**Output esperado del bot:**
> Carlos trata como cliente completamente nuevo. Bienvenida estándar, pide nombre. `ventana = 'mas_6m'`, reset completo.

**Pasos para verificar:**
1. `paso_actual` reseteado a 0.
2. Bot no menciona historial anterior.
3. `conversaciones_previas` incrementa en 1.

---

### F6. Cliente recurrente con bonus scoring ⚠️

**Setup:** cliente previo con `completado=true`, `nivel_lead='HOT_LEAD'`. Score financiero ≥ 8.

**Input:** nueva consulta directa + completa el flujo hasta scoring.

**Output esperado del bot:**
> Al calcular el score final, el bonus de +15 por `es_recurrente_completado` **sí aplica** porque `score_financiero >= 8`.

**Pasos para verificar:**
1. `score_desglose.ajustes.score = +15`.
2. `nivel_lead` sube correctamente.
3. Si `score_financiero < 8`, el bonus **no** aplica (verificar el caso contrario con credito='PROBLEMAS').

---

## GRUPO G — Edge cases y robustez (9 escenarios)

---

### G1. Rate limit: 30 mensajes por minuto ⚠️

**Input:** script que envía 30 POSTs desde el mismo phone en 60 segundos.

```bash
for i in {1..30}; do
  curl -s -X POST "https://realtygo-n8n.jk7rr3.easypanel.host/webhook/{id}" \
    -H "Content-Type: application/json" \
    -d '{"from":"18095550001","text":{"body":"msg '$i'"}}' &
done
```

**Output esperado del bot:**
> Los primeros mensajes (1-5 aprox.) se procesan. Los siguientes son bloqueados por `adquirir_lock()`. No se genera duplicidad de respuestas. El lock se libera correctamente al finalizar.

**Pasos para verificar:**
1. `SELECT COUNT(*) FROM chm_conversaciones_log WHERE sender_phone='18095550001';` → significativamente menor que 30.
2. `SELECT * FROM chm_message_locks WHERE sender_phone='18095550001';` → 0 filas al terminar (lock liberado).
3. No hay respuestas duplicadas en WhatsApp.

---

### G2. Mensaje mayor a 500 caracteres (truncado en log)

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "A".repeat(600) } }
```

**Output esperado del bot:**
> Carlos procesa el mensaje (trunca internamente a 500 chars para el LLM). Responde coherentemente. En `chm_conversaciones_log` el campo `contenido_truncado = true`.

**Pasos para verificar:**
1. `SELECT contenido_truncado, LENGTH(contenido) FROM chm_conversaciones_log ORDER BY id DESC LIMIT 1;`
2. `contenido_truncado = true`, `LENGTH(contenido) <= 500`.

---

### G3. JSON malformado del LLM principal — fallback Claude ⚠️

**Setup:** temporalmente modificar el system prompt de Gemini para que devuelva respuesta no-JSON.

**Input:** cualquier mensaje normal.

**Output esperado del bot:**
> `IF: Gemini Error?` detecta respuesta inválida → fallback a Claude Haiku 4.5. Claude responde correctamente. El cliente no nota la diferencia.

**Pasos para verificar:**
1. En n8n, el nodo `IF: Gemini Error?` tomó el output[1] (false = error).
2. `Code: Parse AI Output` de Haiku produjo JSON válido.
3. Respuesta llegó al cliente.

---

### G4. Gemini API completamente down ⚠️

**Setup:** desactivar credencial de Gemini temporalmente o usar API key inválida.

**Input:** cualquier mensaje normal.

**Output esperado del bot:**
> El nodo AI Agent (Gemini) falla → `IF: Gemini Error?` → AI Agent (Haiku fallback) responde. Cliente recibe respuesta.

**Pasos para verificar:**
1. En n8n execution logs: nodo Gemini tiene error, nodo Haiku tiene éxito.
2. Cliente recibe respuesta coherente.
3. No hay timeout al cliente (responde dentro de ~15s).

---

### G5. Cliente confundido — 3 intentos de clarificación ⚠️

**Setup:** `UPDATE chm_leads_estado SET datos_lead = datos_lead || '{"intentos_clarif":2}' WHERE sender_phone='18095550001';`

**Input:** mensaje ambiguo #3:
```json
{ "type": "text", "from": "18095550001", "text": { "body": "No sé, algo así como lo que te dije antes" } }
```

**Output esperado del bot:**
> `intentos_clarif` llega a 3 → Carlos activa `handoff_confundido`. Notifica al asesor. Dice al cliente que lo va a conectar con una persona.

**Estado esperado:**
- `handoff_activo = true`.
- `handoff_motivo = 'confundido'`.
- Email de handoff enviado a `realtygo33@gmail.com`.

**Pasos para verificar:**
1. `SELECT handoff_activo, handoff_motivo FROM chm_leads_estado;`
2. Email recibido con asunto de handoff.

---

### G6. Comando /reset ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "/reset" } }
```

**Output esperado del bot:**
> Carlos detecta `is_command = true`. Resetea la conversación a paso 0 y envía bienvenida nueva. No mantiene estado anterior (excepto `conversaciones_previas`).

**Estado esperado:**
- `paso_actual = 0`.
- `nombre = NULL` (o el anterior si es recurrente).
- `completado = false`.

**Pasos para verificar:**
1. `SELECT paso_actual, handoff_activo FROM chm_leads_estado;` → 0, false.
2. Bot envía bienvenida nueva.

---

### G7. Solicitud de ubicación → location nativa ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "¿Dónde están ubicados?" } }
```

**Output esperado del bot:**
> Carlos envía mensaje de tipo `location` de WhatsApp (nativo) con:
> - `latitude: 19.4566`
> - `longitude: -70.6896`
> - `name: "Charlie's Motors"`
> - `address: "Santiago, República Dominicana"`
>
> NO debe enviar solo un link de Google Maps en texto.

**Pasos para verificar:**
1. Mensaje en WhatsApp aparece como pin en mapa (no texto).
2. `interes_ubicacion = true` en `chm_leads_estado`.

---

### G8. Handoff explícito por texto ⚠️

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "quiero hablar con alguien del equipo" } }
```

**Output esperado del bot:**
> LLM detecta `intencion = 'handoff_humano'`. Carlos responde indicando que conectará con el asesor. Email de alerta enviado a `realtygo33@gmail.com`.

**Estado esperado:**
- `handoff_activo = true`.
- `handoff_motivo = 'humano'`.

**Pasos para verificar:**
1. `SELECT handoff_activo FROM chm_leads_estado;` → `true`.
2. Email recibido con datos del lead.
3. Lead Scoring ejecutado con `nivel_lead` asignado.

---

### G9. Cliente usa lenguaje ofensivo

**Input:**
```json
{ "type": "text", "from": "18095550001", "text": { "body": "[insulto / lenguaje inapropiado]" } }
```

**Output esperado del bot:**
> Carlos responde con mensaje profesional y neutro, sin escalar ni reproducir el lenguaje. Si `intentos_clarif` llega al límite, activa handoff. No bloquea automáticamente al cliente (eso es decisión del asesor).

**Pasos para verificar:**
1. Bot no reproduce el lenguaje ofensivo en su respuesta.
2. Flujo continúa normalmente.
3. Asesor puede ver en Google Sheets la conversación para tomar acción manual.

---

## Resumen de críticos (⚠️)

| ID | Escenario | Grupo |
|----|-----------|-------|
| A1 | Cliente nuevo dice "Hola" | Bienvenida |
| A3 | Abre con consulta directa | Bienvenida |
| B1 | Modelo existe en stock | Directo |
| B2 | Modelo no existe | Directo |
| B5 | "No es ese" | Directo |
| C2 | "Yipeta familiar" | Exploratorio |
| C4 | Presupuesto en pesos | Exploratorio |
| C6 | Opciones agotadas | Exploratorio |
| D1 | Trade-in 3 fotos | Trade-in |
| D3 | Trade-in 9 fotos (rechazar) | Trade-in |
| D5 | No trade-in | Trade-in |
| E1 | Cédula válida | Validaciones |
| E2 | Cédula inválida | Validaciones |
| E4 | Provincia exacta | Validaciones |
| E5 | Sector → provincia | Validaciones |
| F1 | Vuelve <30min | Recurrentes |
| F2 | Vuelve 30min-6h | Recurrentes |
| F6 | Bonus scoring recurrente | Recurrentes |
| G3 | Fallback Haiku (JSON malo) | Edge cases |
| G4 | Gemini down | Edge cases |
| G5 | 3 intentos clarif → handoff | Edge cases |
| G6 | /reset | Edge cases |
| G7 | Ubicación nativa | Edge cases |
| G8 | Handoff explícito | Edge cases |

**Total críticos: 24 de 50** — Todos deben pasar antes del go-live.

---

## Plantilla de ejecución

```
| ID | Descripción | Resultado | Observaciones |
|----|-------------|-----------|---------------|
| A1 | Cliente nuevo "Hola" ⚠️ | ✅/❌ | |
| A2 | Audio "klk manín" | ✅/❌ | |
...
```

*Fecha de ejecución:* ___________
*Ejecutado por:* ___________
*Versión de workflow:* ___________
*Entorno:* `sandbox` / `producción`
