// Aplica el banco equilibrado de 240 preguntas a Supabase por REST.
//
// Uso:
//   node scripts/apply-evaluaciones.mjs --env-file=ruta/al/archivo.env
//
// Requiere NEXT_PUBLIC_SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY. No escribe
// secretos en el repositorio. El banco se genera con build-evaluaciones.mjs.
import { readFile, readdir } from 'node:fs/promises'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'

const marker = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
const testAttemptId = 'aab50bb9-5ce9-45ca-9147-b62d96dbc3c7'
const dryRun = process.argv.includes('--dry-run')

const envArg = process.argv.find((arg) => arg.startsWith('--env-file='))
if (envArg) {
  const envPath = envArg.slice('--env-file='.length)
  for (const line of (await readFile(envPath, 'utf8')).split(/\r?\n/)) {
    const m = line.match(/^([A-Z0-9_]+)=(.*)$/)
    if (m && process.env[m[1]] === undefined) {
      process.env[m[1]] = m[2].replace(/^"(.*)"$/, '$1')
    }
  }
}

const url = process.env.NEXT_PUBLIC_SUPABASE_URL
const key = process.env.SUPABASE_SERVICE_ROLE_KEY
if (!url || !key) {
  console.error('Faltan NEXT_PUBLIC_SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY.')
  process.exit(1)
}

const headers = {
  apikey: key,
  Authorization: 'Bearer ' + key,
  'Content-Type': 'application/json',
}

async function rest(path, init = {}) {
  const res = await fetch(url + '/rest/v1/' + path, { ...init, headers: { ...headers, ...(init.headers ?? {}) } })
  const text = await res.text()
  let body = null
  if (text) {
    try {
      body = JSON.parse(text)
    } catch {
      body = text
    }
  }
  if (!res.ok) {
    throw new Error(`${init.method ?? 'GET'} ${path} -> ${res.status}: ${typeof body === 'string' ? body : JSON.stringify(body)}`)
  }
  return body
}

function dificultad(nivel) {
  if (nivel === 'recordar') return 'facil'
  if (nivel === 'aplicar') return 'medio'
  if (nivel === 'analizar') return 'dificil'
  throw new Error('Nivel desconocido: ' + nivel)
}

function opcionesDe(pregunta, indice, ordenModulo) {
  const correcta = pregunta.opciones[0]
  const distractores = pregunta.opciones.slice(1)
  const destino = (indice + ordenModulo - 1) % 4
  const opciones = []
  let d = 0
  for (let pos = 0; pos < 4; pos++) {
    opciones.push(pos === destino ? { texto: correcta, es_correcta: true } : { texto: distractores[d++], es_correcta: false })
  }
  return opciones
}

const dir = 'supabase/seed/evaluaciones'
const files = (await readdir(dir)).filter((f) => /^\d+\.mjs$/.test(f)).sort()
const modulos = []
for (const f of files) {
  modulos.push((await import(pathToFileURL(join(process.cwd(), dir, f)).href)).default)
}

const evaluaciones = await rest('evaluaciones?select=id,titulo,modulo_id,descripcion,modulos(orden)')
const porOrden = new Map()
for (const e of evaluaciones) {
  const rel = Array.isArray(e.modulos) ? e.modulos[0] : e.modulos
  if (rel?.orden) porOrden.set(rel.orden, e)
}

// Elimina el intento de prueba en curso, sin respuestas, para no dejar
// referencias a opciones del banco anterior.
if (!dryRun) {
  const [intento] = await rest(`intentos_evaluacion?select=id,estado&id=eq.${testAttemptId}`)
  if (intento && intento.estado === 'en_curso') {
    const respuestas = await rest(`respuestas?select=id&intento_id=eq.${testAttemptId}`)
    if (respuestas.length === 0) {
      await rest(`intentos_evaluacion?id=eq.${testAttemptId}`, { method: 'DELETE', headers: { Prefer: 'return=minimal' } })
      console.log('Intento de prueba eliminado:', testAttemptId)
    }
  }
}

for (const m of modulos) {
  const evaluacion = porOrden.get(m.orden)
  if (!evaluacion) {
    console.log(`M${m.orden}: sin evaluación, se omite`)
    continue
  }

  const actuales = await rest(`preguntas?select=id,tipo&evaluacion_id=eq.${evaluacion.id}`)
  const mc = actuales.filter((p) => p.tipo === 'opcion_multiple').length
  const vf = actuales.filter((p) => p.tipo === 'verdadero_falso').length
  if (evaluacion.descripcion === marker && actuales.length === 20 && mc === 12 && vf === 8) {
    console.log(`M${m.orden}: ya tiene el banco nuevo, se omite`)
    continue
  }

  const preguntas = m.preguntas.map((p, index) => ({
    evaluacion_id: evaluacion.id,
    enunciado: p.q,
    tipo: p.tipo === 'mc' ? 'opcion_multiple' : 'verdadero_falso',
    puntaje: 1,
    orden: index + 1,
    explicacion: p.exp,
    dificultad: dificultad(p.nivel),
    modulo_id: evaluacion.modulo_id,
  }))

  if (dryRun) {
    console.log(`M${m.orden}: ${preguntas.length} preguntas listas (dry-run)`)
    continue
  }

  await rest(`preguntas?evaluacion_id=eq.${evaluacion.id}`, { method: 'DELETE', headers: { Prefer: 'return=minimal' } })

  const insertadas = await rest('preguntas?select=id,orden', {
    method: 'POST',
    headers: { Prefer: 'return=representation' },
    body: JSON.stringify(preguntas),
  })
  const idPorOrden = new Map(insertadas.map((p) => [p.orden, p.id]))

  const opciones = []
  let mcIndex = 0
  m.preguntas.forEach((p, index) => {
    const preguntaId = idPorOrden.get(index + 1)
    if (!preguntaId) throw new Error(`M${m.orden}: no se recuperó la pregunta ${index + 1}`)
    if (p.tipo === 'mc') {
      opcionesDe(p, mcIndex, m.orden).forEach((o, i) => {
        opciones.push({ pregunta_id: preguntaId, texto: o.texto, es_correcta: o.es_correcta, orden: i + 1 })
      })
      mcIndex++
    } else {
      opciones.push({ pregunta_id: preguntaId, texto: 'Verdadero', es_correcta: p.correcta === true, orden: 1 })
      opciones.push({ pregunta_id: preguntaId, texto: 'Falso', es_correcta: p.correcta === false, orden: 2 })
    }
  })

  await rest('opciones_respuesta', {
    method: 'POST',
    headers: { Prefer: 'return=minimal' },
    body: JSON.stringify(opciones),
  })

  await rest(`evaluaciones?id=eq.${evaluacion.id}`, {
    method: 'PATCH',
    headers: { Prefer: 'return=minimal' },
    body: JSON.stringify({
      descripcion: marker,
      tiempo_limite_minutos: 30,
      mostrar_respuestas_despues: true,
    }),
  })

  console.log(`M${m.orden}: ${preguntas.length} preguntas y ${opciones.length} opciones aplicadas`)
}

// Verificación final.
const finales = await rest('evaluaciones?select=id,descripcion,modulos(orden)')
const preguntas = await rest('preguntas?select=id,tipo,evaluacion_id,explicacion')
const opciones = await rest('opciones_respuesta?select=pregunta_id,es_correcta,orden')
const correctasPorPregunta = new Map()
for (const o of opciones) {
  const acc = correctasPorPregunta.get(o.pregunta_id) ?? { total: 0, correctas: 0 }
  acc.total++
  if (o.es_correcta) acc.correctas++
  correctasPorPregunta.set(o.pregunta_id, acc)
}

const porEval = new Map()
for (const p of preguntas) {
  const acc = porEval.get(p.evaluacion_id) ?? { mc: 0, vf: 0, sinExp: 0, sinCorrecta: 0 }
  if (p.tipo === 'opcion_multiple') acc.mc++
  if (p.tipo === 'verdadero_falso') acc.vf++
  if (!p.explicacion || !p.explicacion.includes('Repasa el Módulo')) acc.sinExp++
  const c = correctasPorPregunta.get(p.id)
  if (!c || c.correctas !== 1) acc.sinCorrecta++
  porEval.set(p.evaluacion_id, acc)
}

console.log('\nVerificación final:')
for (const e of finales) {
  const rel = Array.isArray(e.modulos) ? e.modulos[0] : e.modulos
  const acc = porEval.get(e.id) ?? { mc: 0, vf: 0, sinExp: 0, sinCorrecta: 0 }
  console.log(
    `  M${rel?.orden}: ${acc.mc} MC, ${acc.vf} VF, sin explicación ${acc.sinExp}, sin una correcta ${acc.sinCorrecta}`,
  )
}
