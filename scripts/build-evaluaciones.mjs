// Genera supabase/seed/020_evaluaciones_equilibradas.sql a partir de los
// módulos de supabase/seed/evaluaciones/*.mjs.
//
// Reglas del banco:
// - 20 preguntas por evaluación: 12 de opción múltiple y 8 de verdadero/falso.
// - Una sola respuesta correcta por pregunta.
// - La opción correcta rota de posición para que cada letra reciba 3 preguntas
//   por módulo (36 por letra en todo el curso).
// - Verdadero/falso equilibrado: 4 verdaderas y 4 falsas por módulo.
// - Nivel convertido a dificultad: recordar -> facil, aplicar -> medio,
//   analizar -> dificil.
// - Explicación con el módulo a repasar.
import { readdir, writeFile } from 'node:fs/promises'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'

const dir = 'supabase/seed/evaluaciones'
const outFile = 'supabase/seed/020_evaluaciones_equilibradas.sql'
const marker = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'

const files = (await readdir(dir)).filter((f) => /^\d+\.mjs$/.test(f)).sort()
const modulos = []
for (const f of files) {
  modulos.push((await import(pathToFileURL(join(process.cwd(), dir, f)).href)).default)
}

function sql(text) {
  return "'" + String(text).replace(/'/g, "''") + "'"
}

function dificultad(nivel) {
  if (nivel === 'recordar') return 'facil'
  if (nivel === 'aplicar') return 'medio'
  if (nivel === 'analizar') return 'dificil'
  throw new Error('Nivel desconocido: ' + nivel)
}

function rotar(pregunta, indice, ordenModulo) {
  const correcta = pregunta.opciones[0]
  const distractores = pregunta.opciones.slice(1)
  const destino = (indice + ordenModulo - 1) % 4
  const opciones = []
  let d = 0
  for (let pos = 0; pos < 4; pos++) {
    if (pos === destino) {
      opciones.push({ texto: correcta, correcta: true })
    } else {
      opciones.push({ texto: distractores[d++], correcta: false })
    }
  }
  return opciones
}

const bloques = []
const resumen = []

for (const m of modulos) {
  const mc = m.preguntas.filter((p) => p.tipo === 'mc')
  const vf = m.preguntas.filter((p) => p.tipo === 'vf')
  if (mc.length !== 12 || vf.length !== 8 || m.preguntas.length !== 20) {
    throw new Error(`M${m.orden}: se esperaban 12 MC + 8 VF`)
  }

  const preguntasSql = []
  const opcionesSql = []
  let orden = 1
  let mcIndex = 0

  for (const p of m.preguntas) {
    if (p.tipo === 'mc') {
      preguntasSql.push(
        `  (v_eval_id, ${sql(p.q)}, 'opcion_multiple', 1, ${orden}, ${sql(p.exp)}, ${sql(dificultad(p.nivel))}, v_modulo_id)`,
      )
      const opciones = rotar(p, mcIndex, m.orden)
      opciones.forEach((o, i) => {
        opcionesSql.push(`    (${orden}::smallint, ${sql(o.texto)}::text, ${o.correcta ? 'TRUE' : 'FALSE'}::boolean, ${i + 1}::smallint)`)
      })
      mcIndex++
    } else {
      preguntasSql.push(
        `  (v_eval_id, ${sql(p.q)}, 'verdadero_falso', 1, ${orden}, ${sql(p.exp)}, ${sql(dificultad(p.nivel))}, v_modulo_id)`,
      )
      opcionesSql.push(`    (${orden}::smallint, 'Verdadero'::text, ${p.correcta ? 'TRUE' : 'FALSE'}::boolean, 1::smallint)`)
      opcionesSql.push(`    (${orden}::smallint, 'Falso'::text, ${p.correcta ? 'FALSE' : 'TRUE'}::boolean, 2::smallint)`)
    }
    orden++
  }

  const bloque = `-- Módulo ${m.orden}: ${m.titulo}
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = ${m.orden}
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo ${m.orden}';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = ${sql(marker)}
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = ${sql(marker)},
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
${preguntasSql.join(',\n')};

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
${opcionesSql.join(',\n')}
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;
`

  bloques.push(bloque)
  const posiciones = [0, 0, 0, 0]
  for (let i = 0; i < 12; i++) posiciones[(i + m.orden - 1) % 4]++
  resumen.push({
    modulo: m.orden,
    titulo: m.titulo,
    mc: mc.length,
    vf: vf.length,
    verdaderas: vf.filter((p) => p.correcta).length,
    posiciones,
  })
}

const header = `-- ============================================================
-- 020 - BANCO EQUILIBRADO DE 240 PREGUNTAS
-- ============================================================
-- 12 preguntas de opción múltiple y 8 de verdadero/falso por módulo.
-- Cada pregunta vale 1 punto y tiene una sola respuesta correcta.
-- La opción correcta rota de posición: 3 por letra en cada módulo.
-- Verdadero/falso: 4 verdaderas y 4 falsas por módulo.
-- La explicación de cada respuesta indica el módulo a repasar.
--
-- Es idempotente: si la evaluación ya tiene este banco (20 preguntas,
-- 12 de opción múltiple y 8 de verdadero/falso, con la descripción nueva),
-- no se modifica ni se borran respuestas de intentos existentes.
--
-- Al reemplazar preguntas se eliminan las respuestas vinculadas a las
-- preguntas anteriores (ON DELETE CASCADE). Aplicar solo cuando no haya
-- intentos calificados en curso sobre el banco viejo.
-- ============================================================

`

await writeFile(outFile, header + bloques.join('\n'), 'utf8')
console.log('Generado:', outFile)
for (const r of resumen) {
  console.log(`M${r.modulo} ${r.titulo}: ${r.mc} MC, ${r.vf} VF (${r.verdaderas}V/${r.vf - r.verdaderas}F), posiciones ${r.posiciones.join('/')}`)
}
