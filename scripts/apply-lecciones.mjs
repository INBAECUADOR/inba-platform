/**
 * Aplica el contenido de supabase/seed/contenido/*.txt a la base de datos.
 *
 * Uso:
 *   node scripts/apply-lecciones.mjs            (lee .env.local)
 *   ENV_FILE=ruta/al/env node scripts/apply-lecciones.mjs
 *
 * Requiere NEXT_PUBLIC_SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY.
 * No imprime claves. Solo actualiza contenido_json y duracion_minutos.
 */
import { readFile, readdir } from 'node:fs/promises'
import { join } from 'node:path'

const envFile = process.env.ENV_FILE ?? '.env.local'
const env = {}
for (const linea of (await readFile(envFile, 'utf8')).split(/\r?\n/)) {
  const m = linea.match(/^([A-Z0-9_]+)=(.*)$/)
  if (!m) continue
  env[m[1]] = m[2].replace(/^"(.*)"$/, '$1')
}

const url = env.NEXT_PUBLIC_SUPABASE_URL
const key = env.SUPABASE_SERVICE_ROLE_KEY
if (!url || !key) throw new Error('Faltan NEXT_PUBLIC_SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY')
if (url.includes('127.0.0.1') || url.includes('localhost')) {
  console.warn('Aviso: la URL apunta a Supabase local.')
}

const headers = {
  apikey: key,
  Authorization: `Bearer ${key}`,
  'Content-Type': 'application/json',
  Prefer: 'return=minimal',
}

async function rest(path, init = {}) {
  const res = await fetch(`${url}/rest/v1/${path}`, { ...init, headers: { ...headers, ...(init.headers ?? {}) } })
  if (!res.ok) throw new Error(`${init.method ?? 'GET'} ${path}: ${res.status} ${await res.text()}`)
  const text = await res.text()
  return text ? JSON.parse(text) : null
}

// Parsear contenido
const dir = 'supabase/seed/contenido'
const lecciones = []
for (const file of (await readdir(dir)).filter((f) => f.endsWith('.txt')).sort()) {
  const raw = (await readFile(join(dir, file), 'utf8')).replace(/\r\n/g, '\n')
  for (const parte of raw.split('@@LECCION').slice(1)) {
    const cuerpo = parte.split('@@FIN')[0]
    const [cabecera, contenidoRaw] = cuerpo.split('---CONTENIDO---')
    const meta = {}
    for (const linea of cabecera.split('\n')) {
      const m = linea.match(/^([a-z]+):\s*(.*)$/)
      if (m) meta[m[1]] = m[2].trim()
    }
    lecciones.push({
      modulo: Number(meta.modulo),
      tema: Number(meta.tema),
      orden: Number(meta.orden),
      titulo: meta.titulo,
      duracion: Number(meta.duracion ?? 60),
      objetivos: (meta.objetivos ?? '').split('|').map((o) => o.trim()).filter(Boolean),
      contenido: contenidoRaw.replace(/^\n+/, '').replace(/\s+$/, ''),
    })
  }
}

// Curso
const cursos = await rest('cursos?codigo=eq.CERT-ENT-2026&select=id,codigo')
if (!cursos?.length) throw new Error('No se encontró el curso CERT-ENT-2026')
const cursoId = cursos[0].id

// Lecciones con su módulo y tema
const filas = await rest(
  `lecciones?select=id,orden,titulo,tema_id,temas!inner(orden,modulos!inner(orden,curso_id))&temas.modulos.curso_id=eq.${cursoId}`
)

const indice = new Map()
for (const fila of filas) {
  const tema = Array.isArray(fila.temas) ? fila.temas[0] : fila.temas
  const modulo = Array.isArray(tema?.modulos) ? tema.modulos[0] : tema?.modulos
  if (!tema || !modulo) continue
  indice.set(`${modulo.orden}-${tema.orden}-${fila.orden}`, fila.id)
}

let actualizadas = 0
const faltantes = []
for (const l of lecciones) {
  const clave = `${l.modulo}-${l.tema}-${l.orden}`
  const id = indice.get(clave)
  if (!id) { faltantes.push(`${clave} ${l.titulo}`); continue }
  await rest(`lecciones?id=eq.${id}`, {
    method: 'PATCH',
    body: JSON.stringify({
      contenido_json: { contenido: l.contenido, objetivos: l.objetivos },
      duracion_minutos: l.duracion,
    }),
  })
  actualizadas++
}

console.log(`Curso: ${cursoId}`)
console.log(`Lecciones encontradas en la base: ${indice.size}`)
console.log(`Actualizadas: ${actualizadas}`)
if (faltantes.length) console.log('Sin coincidencia:\n' + faltantes.join('\n'))

// Verificación
const verificacion = await rest(
  `lecciones?select=id,contenido_json,temas!inner(modulos!inner(curso_id))&temas.modulos.curso_id=eq.${cursoId}`
)
const conEjemplo = verificacion.filter((l) => (l.contenido_json?.contenido ?? '').includes('## Ejemplo práctico')).length
const conCierre = verificacion.filter((l) => (l.contenido_json?.contenido ?? '').includes('## Cierre')).length
console.log(`Verificación: ${verificacion.length} lecciones, ${conEjemplo} con ejemplo, ${conCierre} con cierre`)
