// Ejecutar con: node lib/fecha.test.mjs
import assert from 'node:assert/strict'
import { fechaBolivia, OFFSET_BOLIVIA } from './fecha.ts'

assert.equal(fechaBolivia(new Date('2026-12-03T00:30:00Z')), '2026-12-02') // 20:30 en Bolivia sigue siendo el día 2
assert.equal(fechaBolivia(new Date('2026-12-02T03:59:59.999Z')), '2026-12-01') // 23:59 del día 1
assert.equal(fechaBolivia(new Date('2026-12-02T04:00:00Z')), '2026-12-02') // medianoche del día 2
assert.equal(fechaBolivia(new Date('2026-12-02T23:30:00.123456+00:00')), '2026-12-02') // formato timestamptz de Supabase
assert.equal(new Date(`2026-12-02T00:00:00${OFFSET_BOLIVIA}`).toISOString(), '2026-12-02T04:00:00.000Z')
console.log('fecha.test.mjs OK')
