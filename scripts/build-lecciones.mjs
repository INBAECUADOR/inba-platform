/**
 * Genera supabase/seed/019_lecciones_ampliadas.sql a partir de los archivos
 * de contenido en supabase/seed/contenido/*.txt.
 *
 * Formato de cada lección:
 * @@LECCION
 * modulo: 1
 * tema: 1
 * orden: 1
 * titulo: ...
 * duracion: 60
 * objetivos: objetivo 1 | objetivo 2
 * ---CONTENIDO---
 * texto...
 * @@FIN
 */
import { readFile, readdir, writeFile } from 'node:fs/promises'
import { join } from 'node:path'

const dir = 'supabase/seed/contenido'
const files = (await readdir(dir)).filter((f) => f.endsWith('.txt')).sort()

const lecciones = []

for (const file of files) {
  const raw = (await readFile(join(dir, file), 'utf8')).replace(/\r\n/g, '\n')
  const partes = raw.split('@@LECCION').slice(1)
  for (const parte of partes) {
    const cuerpo = parte.split('@@FIN')[0]
    const [cabecera, contenidoRaw] = cuerpo.split('---CONTENIDO---')
    if (!contenidoRaw) throw new Error(`Lección sin contenido en ${file}`)
    const meta = {}
    for (const linea of cabecera.split('\n')) {
      const m = linea.match(/^([a-z]+):\s*(.*)$/)
      if (m) meta[m[1]] = m[2].trim()
    }
    const contenido = contenidoRaw.replace(/^\n+/, '').replace(/\s+$/, '')
    if (!meta.modulo || !meta.tema || !meta.orden || !meta.titulo) {
      throw new Error(`Metadatos incompletos en ${file}: ${JSON.stringify(meta)}`)
    }
    const objetivos = (meta.objetivos ?? '')
      .split('|')
      .map((o) => o.trim())
      .filter(Boolean)
    lecciones.push({
      modulo: Number(meta.modulo),
      tema: Number(meta.tema),
      orden: Number(meta.orden),
      titulo: meta.titulo,
      duracion: Number(meta.duracion ?? 60),
      objetivos,
      contenido,
      archivo: file,
      palabras: contenido.split(/\s+/).filter(Boolean).length,
    })
  }
}

// Validaciones
const claves = new Set()
for (const l of lecciones) {
  const clave = `${l.modulo}-${l.tema}-${l.orden}`
  if (claves.has(clave)) throw new Error(`Lección duplicada: ${clave}`)
  claves.add(clave)
  if (l.palabras < 250) throw new Error(`Lección demasiado corta (${l.palabras} palabras): ${l.titulo}`)
  if (l.objetivos.length < 2) throw new Error(`Lección sin objetivos suficientes: ${l.titulo}`)
  for (const seccion of ['## Objetivo', '## Desarrollo', '## Ejemplo práctico', '## Cierre']) {
    if (!l.contenido.includes(seccion)) throw new Error(`Falta "${seccion}" en: ${l.titulo}`)
  }
  if (l.contenido.includes('$txt$') || l.contenido.includes('$obj$')) {
    throw new Error(`Contenido con delimitador reservado: ${l.titulo}`)
  }
}

if (lecciones.length !== 52) throw new Error(`Se esperaban 52 lecciones, hay ${lecciones.length}`)

lecciones.sort((a, b) => a.modulo - b.modulo || a.tema - b.tema || a.orden - b.orden)

const bloques = lecciones.map((l) => {
  const objetivos = JSON.stringify(l.objetivos)
  return `  -- Módulo ${l.modulo}, tema ${l.tema}, lección ${l.orden}: ${l.titulo}
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$${l.contenido}$txt$,
        'objetivos', $obj$${objetivos}$obj$::jsonb
      ),
      duracion_minutos = ${l.duracion}
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = ${l.modulo}
    AND t.orden = ${l.tema}
    AND l.orden = ${l.orden};`
})

const sql = `-- ============================================================
-- 019. CONTENIDO AMPLIADO DE LAS 52 LECCIONES
-- Generado por scripts/build-lecciones.mjs. No editar a mano.
-- Cada lección incluye objetivo, desarrollo, ejemplo práctico y cierre.
-- Idempotente: se puede ejecutar varias veces.
-- ============================================================

DO $$
DECLARE
  v_curso_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  IF v_curso_id IS NULL THEN
    RAISE EXCEPTION 'No existe el curso CERT-ENT-2026';
  END IF;

${bloques.join('\n\n')}
END $$;
`

await writeFile('supabase/seed/019_lecciones_ampliadas.sql', sql, 'utf8')

const porModulo = {}
for (const l of lecciones) {
  porModulo[l.modulo] ??= { lecciones: 0, palabras: 0, min: Infinity, max: 0 }
  const m = porModulo[l.modulo]
  m.lecciones++
  m.palabras += l.palabras
  m.min = Math.min(m.min, l.palabras)
  m.max = Math.max(m.max, l.palabras)
}

console.log('Lecciones:', lecciones.length)
console.log('Palabras totales:', lecciones.reduce((a, l) => a + l.palabras, 0))
console.log('Promedio por lección:', Math.round(lecciones.reduce((a, l) => a + l.palabras, 0) / lecciones.length))
for (const [modulo, m] of Object.entries(porModulo)) {
  console.log(`M${modulo}: ${m.lecciones} lecciones, ${m.palabras} palabras, rango ${m.min}-${m.max}`)
}
