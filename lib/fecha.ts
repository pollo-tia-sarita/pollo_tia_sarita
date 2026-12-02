// El negocio opera en Bolivia, pero Supabase y toISOString() trabajan en UTC:
// desde las 20:00 de Bolivia la fecha UTC ya es "mañana".
// Formateador cacheado: toLocaleDateString con opciones es ~20x más lento por llamada.
const formatoBolivia = new Intl.DateTimeFormat('en-CA', { timeZone: 'America/La_Paz' }) // en-CA => YYYY-MM-DD

/** Fecha YYYY-MM-DD en Bolivia del instante `d` (por defecto, ahora). */
export const fechaBolivia = (d: Date = new Date()) => formatoBolivia.format(d)

/** Offset para armar timestamps ISO en hora de Bolivia: UTC-4 todo el año (no tiene horario de verano). */
export const OFFSET_BOLIVIA = '-04:00'
