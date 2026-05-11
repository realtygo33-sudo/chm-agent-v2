// ═══════════════════════════════════════════════════════════════════════════
// 04_CODIGO_NODOS.js — CHM Agent v2.2 — Carlos (Charlie's Motors)
// Contiene el código JS de los 9 nodos Code del Workflow Principal
// Cada sección corresponde a un nodo n8n de tipo "Code"
// ═══════════════════════════════════════════════════════════════════════════

// ──────────────────────────────────────────────────────────────────────────
// NODO 1: Parse & Route Webhook
// Posición en workflow: después del Webhook Trigger
// Responsabilidad: deserializar payload Meta, normalizar tipos de mensaje
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_1_PARSE_ROUTE_WEBHOOK:

const body = $input.first().json.body || $input.first().json;

const entry    = body?.entry?.[0];
const change   = entry?.changes?.[0];
const value    = change?.value;
const metadata = value?.metadata;
const contacts = value?.contacts?.[0];
const messages = value?.messages?.[0];
const statuses = value?.statuses?.[0];

// Status updates (sent/delivered/read) — no procesar como mensaje
if (statuses && !messages) {
  return [{
    json: {
      _is_status_update: true,
      status_type: statuses.status,        // sent | delivered | read
      message_id:  statuses.id,
      sender_phone: statuses.recipient_id,
      timestamp:   statuses.timestamp
    }
  }];
}

if (!messages) {
  return [{ json: { _skip: true, reason: 'no_message_object' } }];
}

const phone_number_id = metadata?.phone_number_id || '';
const sender_phone    = messages.from;
const message_id      = messages.id;
const timestamp       = parseInt(messages.timestamp || Date.now() / 1000);
const profile_name    = contacts?.profile?.name || null;

// Determinar tipo y contenido
let msg_type    = 'unknown';
let msg_text    = null;
let msg_audio   = null;
let msg_image   = null;
let msg_button_id    = null;
let msg_button_title = null;

if (messages.type === 'text') {
  msg_type = 'text';
  msg_text = messages.text?.body?.trim() || '';

} else if (messages.type === 'audio') {
  msg_type  = 'audio';
  msg_audio = { id: messages.audio?.id, mime_type: messages.audio?.mime_type };
  msg_text  = messages.audio?._transcription || '[audio sin transcripción]';

} else if (messages.type === 'image') {
  msg_type  = 'image';
  msg_image = {
    id:        messages.image?.id,
    mime_type: messages.image?.mime_type,
    caption:   messages.image?.caption || null
  };
  msg_text = messages.image?.caption || '[imagen]';

} else if (messages.type === 'interactive') {
  const ir = messages.interactive;
  if (ir?.type === 'button_reply') {
    msg_type         = 'interactive';
    msg_button_id    = ir.button_reply?.id;
    msg_button_title = ir.button_reply?.title;
    msg_text         = msg_button_id;
  } else if (ir?.type === 'list_reply') {
    msg_type         = 'interactive';
    msg_button_id    = ir.list_reply?.id;
    msg_button_title = ir.list_reply?.title;
    msg_text         = msg_button_id;
  }
}

// Comandos reservados
const COMANDOS = ['/reset', '/start', '/help', 'menu', 'inicio'];
const is_command = msg_type === 'text' &&
  COMANDOS.includes((msg_text || '').toLowerCase().trim());

return [{
  json: {
    _is_status_update: false,
    _skip: false,
    sender_phone,
    message_id,
    timestamp,
    profile_name,
    phone_number_id,
    msg_type,
    msg_text,
    msg_audio,
    msg_image,
    msg_button_id,
    msg_button_title,
    is_command,
    raw_body: body
  }
}];
*/


// ──────────────────────────────────────────────────────────────────────────
// NODO 2: Rate Limiter
// Posición: después de adquirir lock, antes de cargar estado
// Responsabilidad: verificar que el sender no excede 30 msgs/min
// Input: incluye msg_count de la query SQL de mensajes recientes
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_2_RATE_LIMITER:

const item        = $input.first().json;
const msg_count   = parseInt(item.msg_count || item.count || 0);
const LIMIT       = 30;
const sender_phone = item.sender_phone;

if (msg_count >= LIMIT) {
  return [{
    json: {
      ...item,
      _rate_limited: true,
      rate_msg_count: msg_count,
      warning_message: `⚠️ Has enviado muchos mensajes en poco tiempo. Por favor espera un momento antes de continuar.`
    }
  }];
}

return [{
  json: {
    ...item,
    _rate_limited: false,
    rate_msg_count: msg_count
  }
}];
*/


// ──────────────────────────────────────────────────────────────────────────
// NODO 3: Load Lead State
// Posición: después de cargar estado desde DB
// Responsabilidad: procesar fila chm_leads_estado, calcular contexto temporal
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_3_LOAD_LEAD_STATE:

const item       = $input.first().json;
const dbRow      = item;  // Viene directo del Postgres node (puede ser null/vacío)
const now_ts     = Math.floor(Date.now() / 1000);

// Determinar si es cliente nuevo
const is_new = !dbRow || !dbRow.sender_phone;

if (is_new) {
  return [{
    json: {
      ...item,
      is_new: true,
      tipo_recurrencia: null,
      paso_actual: 0,
      datos_lead: {},
      modo_inicial: null,
      vehiculo_interes: null,
      handoff_activo: false,
      completado: false,
      conversaciones_previas: 0,
      ventana_temporal: null,
      lead_score: 0
    }
  }];
}

// Cliente existente — calcular ventana temporal
const completado_at = dbRow.completado_at ? new Date(dbRow.completado_at).getTime() / 1000 : null;
const updated_at    = dbRow.updated_at    ? new Date(dbRow.updated_at).getTime()    / 1000 : null;
const created_at    = dbRow.created_at    ? new Date(dbRow.created_at).getTime()    / 1000 : null;

const last_activity = completado_at || updated_at || created_at || 0;
const elapsed_secs  = now_ts - last_activity;
const elapsed_min   = elapsed_secs / 60;
const elapsed_days  = elapsed_secs / 86400;

let ventana_temporal = null;
let tipo_recurrencia = null;

if (!dbRow.completado) {
  // Lead incompleto — ventana según última actividad
  if (elapsed_min < 30)       ventana_temporal = 'activo';
  else if (elapsed_min < 360) ventana_temporal = '30min_6h';
  else if (elapsed_days < 7)  ventana_temporal = '6h_7d';
  else if (elapsed_days < 180) ventana_temporal = '7d_6m';
  else                         ventana_temporal = 'mas_6m';
  tipo_recurrencia = 'incompleto';
} else {
  // Lead completado anteriormente
  if (elapsed_days < 180) {
    ventana_temporal = elapsed_days < 7 ? '6h_7d' : '7d_6m';
    tipo_recurrencia = 'completado';
  } else {
    ventana_temporal = 'mas_6m';
    tipo_recurrencia = 'lejano';
  }
}

// Parsear datos_lead JSONB
let datos_lead = {};
try {
  datos_lead = typeof dbRow.datos_lead === 'string'
    ? JSON.parse(dbRow.datos_lead)
    : (dbRow.datos_lead || {});
} catch(e) { datos_lead = {}; }

return [{
  json: {
    ...item,
    is_new: false,
    tipo_recurrencia,
    ventana_temporal,
    paso_actual:         dbRow.paso_actual  || 0,
    datos_lead,
    nombre:              dbRow.nombre       || datos_lead.nombre || null,
    modo_inicial:        dbRow.modo_inicial || null,
    vehiculo_interes:    dbRow.vehiculo_interes || null,
    handoff_activo:      dbRow.handoff_activo || false,
    completado:          dbRow.completado   || false,
    conversaciones_previas: dbRow.conversaciones_previas || 0,
    lead_score:          dbRow.lead_score   || 0,
    elapsed_min:         Math.round(elapsed_min),
    elapsed_days:        Math.round(elapsed_days)
  }
}];
*/


// ──────────────────────────────────────────────────────────────────────────
// NODO 4: Decisor de Paso ⚠️ CRÍTICO — 18 transiciones
// Posición: después del AI Agent + Parse AI Output
// Responsabilidad: decidir siguiente_paso de forma 100% determinística
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_4_DECISOR_DE_PASO:

const item     = $input.first().json;
const estado   = item;  // contiene todo el estado + ai_output
const ai       = item.ai_parsed || {};
const intencion      = ai.intencion || 'otro';
const paso_actual    = estado.paso_actual || 0;
const is_new         = estado.is_new;
const tipo_recurrencia = estado.tipo_recurrencia;
const ventana        = estado.ventana_temporal;
const nombre         = estado.nombre || ai.datos_extraidos?.nombre || null;
const is_command     = estado.is_command;
const msg_type       = estado.msg_type;
const msg_button_id  = estado.msg_button_id;

// Helper: construir resultado de transición
const go = (step, action, params = {}) => [{
  json: { ...item, siguiente_paso: step, accion: action, step_params: params }
}];

// ─── CASO 0: Comandos reservados → siempre reset
if (is_command) {
  return go('PASO_0', 'reset_y_bienvenida', { reset: true });
}

// ─── CASO 18: Handoff explícito — gana sobre todo
if (intencion === 'handoff_humano') {
  return go('PASO_HANDOFF', 'handoff_humano', { nombre });
}

// ─── CASO 15: Solicitud de ubicación
if (intencion === 'ubicacion' || ai.es_solicitud_ubicacion) {
  return go('PASO_UBICACION', 'enviar_ubicacion', { nombre });
}

// ─── CLIENTES RECURRENTES (casos 3-7)
if (!is_new) {
  // Caso 3: Recurrente activo (<30min) — continuar donde estaba
  if (ventana === 'activo' && tipo_recurrencia === 'incompleto') {
    // No interrumpir — dejar fluir al paso actual
    // (no return aquí, dejamos caer a la lógica de pasos)
  }

  // Caso 4: Recurrente 30min-6h — preguntar si continuar
  if (ventana === '30min_6h' && tipo_recurrencia === 'incompleto' && paso_actual > 0) {
    if (msg_button_id === 'btn_continuar') {
      // Cliente eligió continuar — retomar paso actual
    } else if (msg_button_id === 'btn_nueva_consulta') {
      return go('PASO_0', 'nueva_consulta_recurrente', { reset_parcial: true });
    } else if (paso_actual > 1) {
      return go('PASO_BIENVENIDA_RECURRENTE', 'bienvenida_incompleto', {
        vehiculo: estado.vehiculo_interes,
        paso_retomar: paso_actual
      });
    }
  }

  // Caso 5: Recurrente 6h-7d — bienvenida nueva (inicio limpio del embudo)
  if ((ventana === '6h_7d') && paso_actual > 0 && !msg_button_id) {
    return go('PASO_BIENVENIDA_RECURRENTE', 'bienvenida_nueva', {
      tipo: tipo_recurrencia, nombre
    });
  }

  // Caso 6: Recurrente >7d — bienvenida lejano
  if (ventana === '7d_6m' && !msg_button_id) {
    return go('PASO_BIENVENIDA_RECURRENTE', 'bienvenida_lejano', {
      vehiculo: estado.vehiculo_interes, nombre
    });
  }

  // Caso 7: >6 meses — reset completo
  if (ventana === 'mas_6m') {
    return go('PASO_0', 'reset_completo_lejano', { reset: true });
  }
}

// ─── CASO 2: Cliente nuevo abre con consulta directa (sin nombre aún)
if (is_new && !nombre && intencion === 'consulta_directa' && ai.vehiculo_detectado?.marca) {
  return go('PASO_2A_SEARCH', 'consulta_directa_inicial', {
    vehiculo: ai.vehiculo_detectado,
    pedir_nombre_despues: true
  });
}

// ─── CASO 1: Cliente nuevo — bienvenida y pedir nombre
if (is_new || paso_actual === 0) {
  if (intencion === 'saludo' || intencion === 'otro' || !nombre) {
    return go('PASO_0', 'bienvenida_nuevo', {});
  }
}

// ─── FLUJO NORMAL — transiciones por paso_actual + intención

// Paso 0 completo: ya tenemos nombre
if (paso_actual === 0 && (intencion === 'nombre' || nombre)) {
  return go('PASO_1_DONE', 'guardar_nombre_ir_intencion', {
    nombre: ai.datos_extraidos?.nombre || nombre
  });
}

// Paso 1: detección de intención
if (paso_actual <= 1) {
  if (intencion === 'consulta_directa' && ai.vehiculo_detectado?.marca) {
    return go('PASO_2A_SEARCH', 'buscar_vehiculo_directo', {
      vehiculo: ai.vehiculo_detectado
    });
  }
  if (intencion === 'consulta_exploratoria') {
    return go('PASO_2B_SEARCH', 'buscar_exploratorio', {
      filtros: ai.filtros_exploratorios
    });
  }
  if (ai.necesita_clarificacion) {
    return go('PASO_1_CLARIFY', 'pedir_clarificacion', {
      razon: ai.razon_clarificacion
    });
  }
}

// ─── CASO 16: Cliente confundido (3+ veces necesita_clarificacion)
const intentos_clarif = (estado.datos_lead?.intentos_clarif || 0);
if (intentos_clarif >= 2) {
  return go('PASO_HANDOFF', 'handoff_confundido', { nombre });
}

// Paso 2A: cliente confirma "¿Es este el que deseas?" → ir a trade-in
if (paso_actual === 2 && estado.modo_inicial === 'directo') {
  if (msg_button_id === 'btn_es_este' || intencion === 'consulta_directa') {
    return go('PASO_3_TRADEIN', 'preguntar_tradein', {});
  }
  // ─── CASO 8: Cliente dice "no es ese" → volver a PASO 1
  if (msg_button_id === 'btn_no_es_este' || msg_text?.toLowerCase()?.includes('no es')) {
    return go('PASO_1_DONE', 'volver_a_buscar', {});
  }
}

// Paso 2B exploratorio: paginación
if (paso_actual === 2 && estado.modo_inicial === 'exploratorio') {
  // ─── CASO 9: Ver más opciones
  if (msg_button_id === 'btn_ver_mas') {
    return go('PASO_2B_SEARCH', 'paginar_exploratorio', {
      filtros: estado.datos_lead?.filtros_exploratorios
    });
  }
  // ─── CASO 10: Opciones agotadas → 3 botones de salida
  if (msg_button_id === 'btn_opciones_agotadas' || item.all_exhausted) {
    return go('PASO_2B_AGOTADO', 'mostrar_salidas_exploratorio', {});
  }
  // Cliente elige uno de los vistos
  if (msg_button_id?.startsWith('btn_quiero_') || intencion === 'consulta_directa') {
    return go('PASO_3_TRADEIN', 'preguntar_tradein', {});
  }
  // Financiar / comprar contado
  if (msg_button_id === 'btn_financiar' || msg_button_id === 'btn_contado') {
    return go('PASO_2B_ELEGIR', 'preguntar_cual_te_interesa', {});
  }
}

// Paso 3: respuesta trade-in
if (paso_actual === 3) {
  if (msg_button_id === 'btn_tradein_si' || intencion === 'trade_in') {
    return go('PASO_3_DATOS', 'pedir_datos_tradein', {});
  }
  if (msg_button_id === 'btn_tradein_no') {
    return go('PASO_4_PAGO', 'preguntar_metodo_pago', {});
  }
  if (intencion === 'trade_in' && ai.datos_extraidos?.trade_in_marca) {
    // ─── CASO 11: Tiene trade-in, preguntar por fotos
    return go('PASO_3_FOTOS', 'preguntar_fotos_tradein', {
      trade_in: ai.datos_extraidos
    });
  }
  if (msg_button_id === 'btn_enviar_fotos') {
    return go('PASO_3_ESPERANDO_FOTOS', 'esperar_fotos_tradein', {});
  }
  if (msg_button_id === 'btn_sin_fotos' || msg_type === 'image') {
    return go('PASO_4_PAGO', 'preguntar_metodo_pago', {});
  }
  if (intencion === 'trade_in_fotos' || (msg_type === 'image' && paso_actual === 3)) {
    return go('PASO_3_FOTO_RECIBIDA', 'procesar_foto_tradein', {
      image: estado.msg_image
    });
  }
}

// Paso 4: método de pago
if (paso_actual === 4) {
  if (msg_button_id === 'btn_contado' || intencion === 'metodo_pago') {
    if (msg_button_id === 'btn_contado' || ai.datos_extraidos?.metodo === 'CONTADO') {
      // ─── CASO 12: Contado → saltar a PASO 8
      return go('PASO_8_DATOS', 'contado_saltar_datos', { metodo: 'CONTADO' });
    }
    // ─── CASO 13: Financiamiento → continuar 5-7B
    return go('PASO_5_LABORAL', 'preguntar_situacion_laboral', { metodo: 'FINANCIAMIENTO' });
  }
}

// Pasos 5-7B pre-calificación
if (paso_actual === 5 && intencion === 'laboral') {
  return go('PASO_6_INGRESOS', 'preguntar_ingresos', { laboral: ai.datos_extraidos?.situacion_laboral });
}
if (paso_actual === 6 && intencion === 'ingresos') {
  return go('PASO_7_CREDITO', 'preguntar_credito', { ingresos: ai.datos_extraidos?.ingresos });
}
if (paso_actual === 7 && intencion === 'credito') {
  return go('PASO_7B_INICIAL', 'preguntar_inicial', { credito: ai.datos_extraidos?.credito });
}
if (paso_actual === 8 && intencion === 'inicial') {
  return go('PASO_8_DATOS', 'pedir_datos_personales', { inicial: ai.datos_extraidos?.inicial_monto });
}

// Paso 8: datos personales
if (paso_actual === 8 || paso_actual === 9) {
  if (intencion === 'datos_personales') {
    return go('PASO_9_CIERRE', 'procesar_datos_y_cerrar', {
      cedula:   ai.datos_extraidos?.cedula,
      provincia: ai.datos_extraidos?.provincia
    });
  }
}

// ─── CASO 17: Post-cierre <48h — sugerencias
if (estado.completado && ventana === 'activo') {
  return go('PASO_POST_CIERRE', 'sugerencias_post_cierre', { nombre });
}

// Fallback: no matches — continuar en mismo paso con mensaje AI
return go(`PASO_${paso_actual}_CONTINUAR`, 'responder_con_ai', {
  respuesta_ai: estado.ai_message,
  paso: paso_actual
});
*/


// ──────────────────────────────────────────────────────────────────────────
// NODO 5: Validador Cédula RD
// Responsabilidad: algoritmo Luhn modificado dominicano
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_5_VALIDADOR_CEDULA:

const item   = $input.first().json;
const cedula_raw = item.step_params?.cedula || item.datos_lead?.cedula || '';

// Limpiar guiones y espacios
const cedula = cedula_raw.replace(/[-\s]/g, '');

if (!cedula || cedula.length !== 11) {
  return [{ json: { ...item,
    cedula_valida: false,
    cedula_limpia: cedula_raw,
    cedula_error: 'Formato incorrecto. Debe tener 11 dígitos. Ejemplo: 031-0407547-8'
  }}];
}

if (!/^\d{11}$/.test(cedula)) {
  return [{ json: { ...item,
    cedula_valida: false,
    cedula_limpia: cedula_raw,
    cedula_error: 'Solo debe contener dígitos.'
  }}];
}

// Secuencias obvias inválidas
const INVALIDAS = ['12345678901','11111111111','00000000000','99999999999',
                   '22222222222','33333333333','44444444444','55555555555'];
if (INVALIDAS.includes(cedula)) {
  return [{ json: { ...item,
    cedula_valida: false,
    cedula_limpia: cedula,
    cedula_error: 'Cédula no válida. Por favor verifica el número.'
  }}];
}

// Algoritmo de dígito verificador dominicano (Luhn modificado)
// Multiplicadores: 1,2 alternando desde posición 0
const multiplicadores = [1,2,1,2,1,2,1,2,1,2];
let suma = 0;
for (let i = 0; i < 10; i++) {
  let prod = parseInt(cedula[i]) * multiplicadores[i];
  if (prod > 9) prod -= 9;
  suma += prod;
}
const digito_calc  = (10 - (suma % 10)) % 10;
const digito_real  = parseInt(cedula[10]);

if (digito_calc !== digito_real) {
  return [{ json: { ...item,
    cedula_valida: false,
    cedula_limpia: cedula,
    cedula_error: 'Cédula no válida. Verifica que esté bien escrita.'
  }}];
}

// Formatear con guiones: XXX-XXXXXXX-X
const cedula_formateada = `${cedula.slice(0,3)}-${cedula.slice(3,10)}-${cedula[10]}`;

return [{ json: { ...item,
  cedula_valida: true,
  cedula_limpia: cedula_formateada,
  cedula_error: null
}}];
*/


// ──────────────────────────────────────────────────────────────────────────
// NODO 6: Mapeo Provincia/Sector
// Responsabilidad: normalizar barrios/sectores → provincia oficial RD
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_6_MAPEO_PROVINCIA:

const item       = $input.first().json;
const raw        = (item.step_params?.provincia || item.datos_lead?.provincia || '').trim();
const rawLower   = raw.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '');

// 32 provincias oficiales RD
const PROVINCIAS = [
  'Azua','Bahoruco','Barahona','Dajabón','Distrito Nacional','Duarte',
  'El Seibo','Elías Piña','Espaillat','Hato Mayor','Hermanas Mirabal',
  'Independencia','La Altagracia','La Romana','La Vega','María Trinidad Sánchez',
  'Monseñor Nouel','Monte Cristi','Monte Plata','Pedernales','Peravia',
  'Puerto Plata','Samaná','San Cristóbal','San José de Ocoa','San Juan',
  'San Pedro de Macorís','Sánchez Ramírez','Santiago','Santiago Rodríguez',
  'Santo Domingo','Valverde'
];

// Mapeo sectores → provincia
const SECTORES = {
  // Santiago
  'gurabo': 'Santiago', 'cerros de gurabo': 'Santiago', 'jacagua': 'Santiago',
  'pontezuela': 'Santiago', 'tamboril': 'Santiago', 'villa bisono': 'Santiago',
  'navarrete': 'Santiago', 'pekin': 'Santiago', 'la otra banda': 'Santiago',
  'cienfuegos': 'Santiago', 'bella vista santiago': 'Santiago',
  // Distrito Nacional
  'piantini': 'Distrito Nacional', 'naco': 'Distrito Nacional',
  'gazcue': 'Distrito Nacional', 'arroyo hondo': 'Distrito Nacional',
  'evaristo morales': 'Distrito Nacional', 'serralles': 'Distrito Nacional',
  'bella vista dn': 'Distrito Nacional', 'quisqueya': 'Distrito Nacional',
  'mirador norte': 'Distrito Nacional', 'los cacicazgos': 'Distrito Nacional',
  // Santo Domingo
  'los mina': 'Santo Domingo', 'villa mella': 'Santo Domingo',
  'san isidro': 'Santo Domingo', 'boca chica': 'Santo Domingo',
  'la caleta': 'Santo Domingo', 'guerra': 'Santo Domingo',
  'sabana perdida': 'Santo Domingo', 'herrera': 'Santo Domingo',
  'capotillo': 'Santo Domingo', 'gualey': 'Santo Domingo',
  // La Altagracia
  'bavaro': 'La Altagracia', 'punta cana': 'La Altagracia',
  'higüey': 'La Altagracia', 'higuey': 'La Altagracia',
  'bayahibe': 'La Altagracia', 'cap cana': 'La Altagracia',
  // Puerto Plata
  'sosua': 'Puerto Plata', 'cabarete': 'Puerto Plata',
  'san felipe': 'Puerto Plata', 'luperon': 'Puerto Plata',
  // La Vega
  'moca': 'Espaillat', 'cotui': 'Sánchez Ramírez',
  'bonao': 'Monseñor Nouel', 'constanza': 'La Vega',
  'jarabacoa': 'La Vega',
  // San Pedro
  'la romana': 'La Romana', 'san pedro': 'San Pedro de Macorís',
};

// 1. Buscar en provincias oficiales directamente
for (const prov of PROVINCIAS) {
  const provLower = prov.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '');
  if (rawLower === provLower || rawLower.includes(provLower) || provLower.includes(rawLower)) {
    return [{ json: { ...item,
      provincia_normalizada: prov,
      sector_detectado: null,
      provincia_valida: true
    }}];
  }
}

// 2. Buscar en mapeo de sectores
for (const [sector, provincia] of Object.entries(SECTORES)) {
  const sectorLower = sector.normalize('NFD').replace(/[̀-ͯ]/g, '');
  if (rawLower.includes(sectorLower) || sectorLower.includes(rawLower)) {
    return [{ json: { ...item,
      provincia_normalizada: provincia,
      sector_detectado: raw,
      provincia_valida: true
    }}];
  }
}

// 3. No se pudo normalizar
return [{ json: { ...item,
  provincia_normalizada: raw,  // guardar tal como vino
  sector_detectado: null,
  provincia_valida: false,
  provincia_warning: `Provincia "${raw}" no reconocida. Se guardará tal cual.`
}}];
*/


// ──────────────────────────────────────────────────────────────────────────
// NODO 7: Búsqueda Vehículo
// Responsabilidad: procesar resultados de buscar_vehiculo_inventario(),
//   construir card data con URLs de media (fotos/GIF/video)
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_7_BUSQUEDA_VEHICULO:

const item       = $input.first().json;
const rows       = Array.isArray(item) ? item : (item.rows || [item]);
const MEDIA_BASE = 'https://realtygo-n8n.jk7rr3.easypanel.host/media/vehiculos';

if (!rows || rows.length === 0 || (rows.length === 1 && !rows[0]?.id)) {
  return [{ json: { ...item,
    vehiculo_encontrado: false,
    candidatos: [],
    mensaje_no_encontrado: 'No encontré ese vehículo en el inventario. ¿Quieres que busquemos algo similar?'
  }}];
}

// Múltiples candidatos (ambigüedad) — top 3
if (rows.length > 1) {
  const candidatos = rows.slice(0, 3).map(r => ({
    id:        r.id,
    vehicle_id: r.vehicle_id,
    nombre:    `${r.marca} ${r.modelo} ${r.anio}`,
    precio:    r.precio_usd ? `USD $${Number(r.precio_usd).toLocaleString()}` : 'Consultar',
    marca:     r.marca,
    modelo:    r.modelo,
    anio:      r.anio,
    url_web:   r.url_web
  }));
  return [{ json: { ...item,
    vehiculo_encontrado: true,
    ambiguo: true,
    candidatos,
    vehiculo: null
  }}];
}

// Vehículo único encontrado
const v = rows[0];
const vid = v.vehicle_id || String(v.id);

// Parsear fotos_extra
let fotos = [];
try {
  fotos = typeof v.fotos_extra === 'string' ? JSON.parse(v.fotos_extra) : (v.fotos_extra || []);
} catch(e) { fotos = []; }

// URLs de media (si existen, fallback a fotos del sitio)
const gif_url   = v.gif_path   ? `${MEDIA_BASE}/${vid}/galeria.gif`  : null;
const video_url = v.video_path ? `${MEDIA_BASE}/${vid}/video.mp4`    : null;
const foto1_url = fotos[0] || v.url_imagen || null;
const foto2_url = fotos[1] || null;
const foto3_url = fotos[2] || null;

// Armar card de datos
const precio_fmt = v.precio_usd
  ? `USD $${Number(v.precio_usd).toLocaleString()}`
  : 'Precio a consultar';

const specs_parts = [
  v.motor       ? `Motor ${v.motor}` : null,
  v.transmision ? v.transmision      : null,
  v.traccion    ? v.traccion         : null,
].filter(Boolean).join(' | ');

const card_text = [
  `🚗 ${v.marca} ${v.modelo} ${v.anio}`,
  `💰 Precio: ${precio_fmt}`,
  specs_parts ? `🔧 ${specs_parts}` : null,
  v.url_web ? `🔗 Ver ficha: ${v.url_web}` : null,
].filter(Boolean).join('\n');

return [{ json: { ...item,
  vehiculo_encontrado: true,
  ambiguo: false,
  candidatos: [],
  vehiculo: {
    id:          v.id,
    vehicle_id:  vid,
    nombre:      `${v.marca} ${v.modelo} ${v.anio}`,
    marca:       v.marca,
    modelo:      v.modelo,
    anio:        v.anio,
    precio_usd:  v.precio_usd,
    precio_fmt,
    motor:       v.motor,
    transmision: v.transmision,
    traccion:    v.traccion,
    combustible: v.combustible,
    condicion:   v.condicion,
    url_web:     v.url_web,
    foto1_url, foto2_url, foto3_url,
    gif_url, video_url,
    card_text,
    fotos_extra: fotos
  }
}}];
*/


// ──────────────────────────────────────────────────────────────────────────
// NODO 8: Paginación Exploratoria
// Responsabilidad: gestionar estado de chm_exploraciones,
//   determinar qué batch mostrar, detectar agotamiento
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_8_PAGINACION_EXPLORATORIA:

const item          = $input.first().json;
const rows          = Array.isArray(item) ? item : (item.rows || []);
const sender_phone  = item.sender_phone;
const accion        = item.accion;
const MEDIA_BASE    = 'https://realtygo-n8n.jk7rr3.easypanel.host/media/vehiculos';

// IDs ya vistos (de chm_exploraciones)
const vehiculos_vistos = item.vehiculos_vistos || [];

// Vehículos del batch actual (de buscar_inventario_exploratorio)
const batch = rows.filter(r => r && r.id);

if (batch.length === 0) {
  return [{ json: { ...item,
    vehiculos_batch: [],
    has_more: false,
    all_exhausted: true,
    total_vistos: vehiculos_vistos.length,
    msg_agotado: '¡Esas son todas las opciones disponibles que coinciden con tu búsqueda!'
  }}];
}

// Mapear batch a formato de cards
const cards = batch.map(v => {
  let fotos = [];
  try {
    fotos = typeof v.fotos_extra === 'string' ? JSON.parse(v.fotos_extra) : (v.fotos_extra || []);
  } catch(e) {}
  const vid = v.vehicle_id || String(v.id);
  return {
    id:          v.id,
    vehicle_id:  vid,
    nombre:      `${v.marca} ${v.modelo} ${v.anio}`,
    precio_fmt:  v.precio_usd ? `USD $${Number(v.precio_usd).toLocaleString()}` : 'Consultar',
    motor:       v.motor,
    transmision: v.transmision,
    traccion:    v.traccion,
    foto_url:    fotos[0] || v.url_imagen || null,
    url_web:     v.url_web
  };
});

// Actualizar lista de vistos
const nuevos_vistos = [...new Set([...vehiculos_vistos, ...batch.map(v => v.id)])];

return [{ json: { ...item,
  vehiculos_batch: cards,
  has_more: batch.length >= 3,  // si devolvió 3, probablemente hay más
  all_exhausted: false,
  total_vistos: nuevos_vistos.length,
  vehiculos_vistos_actualizados: nuevos_vistos
}}];
*/


// ──────────────────────────────────────────────────────────────────────────
// NODO 9: Lead Scoring Dinámico ⚠️ CRÍTICO
// Responsabilidad: calcular score 0-100 con 5 componentes ponderados
//   Retorna: score, nivel_lead (4 niveles), clasificacion (3 legacy)
// ──────────────────────────────────────────────────────────────────────────
/*
NODO_9_LEAD_SCORING:

const item   = $input.first().json;
const datos  = item.datos_lead || {};
const estado = item;

// ──── COMPONENTE 1: Intención (0-20)
// Directo específico (marca+modelo+año) = 20
// Consulta directa general = 15
// Exploratorio = 10
// Ambiguo/otro = 5
let score_intencion = 5;
if (datos.modo_inicial === 'directo') {
  score_intencion = datos.vehiculo_anio ? 20 : 15;
} else if (datos.modo_inicial === 'exploratorio') {
  score_intencion = 10;
}

// Bono: si el cliente abrió con consulta directa inicial (sin saludo previo)
if (datos.es_consulta_directa_inicial) score_intencion = Math.min(20, score_intencion + 3);

// ──── COMPONENTE 2: Datos completos (0-25)
// Cédula válida: +8 | Nombre completo: +5 | Provincia: +4 | Ingresos: +4 | Laboral: +4
let score_datos = 0;
if (datos.cedula && datos.cedula_valida !== false)     score_datos += 8;
if (datos.nombre && datos.nombre.includes(' '))        score_datos += 5;
else if (datos.nombre)                                 score_datos += 3;
if (datos.provincia_normalizada)                       score_datos += 4;
if (datos.ingresos)                                    score_datos += 4;
if (datos.situacion_laboral)                           score_datos += 4;
score_datos = Math.min(25, score_datos);

// ──── COMPONENTE 3: Engagement (0-20)
// Respuestas rápidas (<30s promedio): +10
// Conversación sin abandono: +5
// No solicitó asesor inmediato: +5
// Penalizar preguntas repetidas
let score_engagement = 0;
const tiempo_prom = datos.tiempo_respuesta_promedio_seg || 999;
if (tiempo_prom < 30)  score_engagement += 10;
else if (tiempo_prom < 120) score_engagement += 5;
else if (tiempo_prom < 300) score_engagement += 2;

if (!datos.abandono_detectado)   score_engagement += 5;
if (!datos.solicito_asesor_temp) score_engagement += 5;

const preguntas_rep = datos.intentos_clarif || 0;
if (preguntas_rep >= 3) score_engagement -= 10;
else if (preguntas_rep >= 1) score_engagement -= 4;

score_engagement = Math.max(0, Math.min(20, score_engagement));

// ──── COMPONENTE 4: Capacidad financiera (0-20)
// Contado: +20 | Financiamiento con buen crédito: +15 | Regular: +8
// Bono por inicial alta (>=30%): +5
let score_financiero = 0;
if (datos.metodo_pago === 'CONTADO') {
  score_financiero = 20;
} else if (datos.metodo_pago === 'FINANCIAMIENTO') {
  if (datos.credito === 'EXCELENTE')        score_financiero = 15;
  else if (datos.credito === 'REGULAR')     score_financiero = 8;
  else if (datos.credito === 'PROBLEMAS')   score_financiero = 3;
  else                                      score_financiero = 5;  // no dijo

  // Bono ingresos
  if (datos.ingresos === 'mas_80k')    score_financiero = Math.min(20, score_financiero + 5);
  else if (datos.ingresos === '50_80k') score_financiero = Math.min(20, score_financiero + 3);

  // Bono inicial
  if ((datos.inicial_porcentaje || 0) >= 30) score_financiero = Math.min(20, score_financiero + 3);
}
score_financiero = Math.min(20, score_financiero);

// ──── COMPONENTE 5: Trade-in (0-15)
// Tiene trade-in con fotos: +15 | Solo datos, sin fotos: +10 | Sin trade-in: 0
let score_tradein = 0;
if (datos.trade_in === true || datos.trade_in_marca) {
  score_tradein = (datos.trade_in_fotos_count || 0) > 0 ? 15 : 10;
}

// ──── SCORE TOTAL (0-100)
const score_raw = score_intencion + score_datos + score_engagement + score_financiero + score_tradein;
const score     = Math.max(0, Math.min(100, score_raw));

// ──── AJUSTES ESPECIALES
let score_final = score;
// Recurrente completado = señal muy fuerte
if (datos.es_recurrente_completado) score_final = Math.min(100, score_final + 15);
// Duración larga = señal negativa
const duracion = datos.duracion_minutos || 0;
if (duracion > 20) score_final = Math.max(0, score_final - 8);

score_final = Math.max(0, Math.min(100, score_final));

// ──── CLASIFICACIÓN (4 niveles Blueprint)
let nivel_lead, clasificacion;
if (score_final >= 86) {
  nivel_lead = 'HOT_LEAD'; clasificacion = 'VIP';
} else if (score_final >= 61) {
  nivel_lead = 'CALIENTE'; clasificacion = 'VIP';
} else if (score_final >= 31) {
  nivel_lead = 'TIBIO';    clasificacion = 'TIBIO';
} else {
  nivel_lead = 'FRIO';     clasificacion = 'FRIO';
}

// ──── DESGLOSE para email
const desglose = {
  intencion:    { score: score_intencion,  max: 20, detalle: datos.modo_inicial },
  datos:        { score: score_datos,      max: 25, detalle: `cédula:${!!datos.cedula} nombre:${!!datos.nombre} prov:${!!datos.provincia}` },
  engagement:   { score: score_engagement, max: 20, detalle: `tiempo_prom:${tiempo_prom}s rep:${preguntas_rep}` },
  financiero:   { score: score_financiero, max: 20, detalle: `pago:${datos.metodo_pago} credito:${datos.credito}` },
  tradein:      { score: score_tradein,    max: 15, detalle: `fotos:${datos.trade_in_fotos_count || 0}` },
  ajustes:      { score: score_final - score_raw, detalle: 'recurrente/duracion' }
};

// ──── CASOS DE PRUEBA (5 perfiles):
// Perfil A — Pedro, contado, Kia Sportage directo, cédula, prov, fotos trade-in:
//   intencion:20 datos:22 engagement:18 financiero:20 tradein:15 = 95 → HOT_LEAD
//
// Perfil B — María, financiamiento, EXCELENTE, exploratorio, ingresos altos:
//   intencion:10 datos:17 engagement:15 financiero:18 tradein:0 = 60 → TIBIO
//
// Perfil C — Juan, solo saluda, no da datos, múltiples confusiones:
//   intencion:5 datos:3 engagement:0 financiero:0 tradein:0 = 8 → FRIO
//
// Perfil D — Ana, contado, consulta directa inicial, nombre solo:
//   intencion:23(cap20) datos:8 engagement:12 financiero:20 tradein:0 = 60 → TIBIO
//
// Perfil E — Roberto, recurrente completado, financiamiento, regular crédito:
//   intencion:15 datos:25 engagement:15 financiero:8 tradein:10 +15rec = 88 → HOT_LEAD

return [{ json: { ...item,
  lead_score:      score_final,
  nivel_lead,
  clasificacion,
  score_desglose:  desglose
}}];
*/

// ═══════════════════════════════════════════════════════════════════════════
// FIN 04_CODIGO_NODOS.js
// Los bloques entre /* */ son el código real de cada nodo.
// En n8n, pegar el contenido de cada bloque (sin los comentarios /* */)
// en el campo jsCode del nodo Code correspondiente.
// ═══════════════════════════════════════════════════════════════════════════
