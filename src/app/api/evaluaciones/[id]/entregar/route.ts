import { NextResponse } from 'next/server'
import { createClient } from '@/lib/supabase/server'
import { createAdminClient } from '@/lib/supabase/admin'

export const dynamic = 'force-dynamic'

// Margen para absorber la latencia del autoenvío al llegar a cero.
const GRACE_MS = 2 * 60 * 1000

interface IntentoRow {
  id: string
  evaluacion_id: string
  matricula_id: string
  estado: string
  iniciado_at: string | null
  numero_intento: number
  matriculas: { user_id: string } | { user_id: string }[] | null
}

interface OpcionRow {
  id: string
  es_correcta: boolean
}

interface PreguntaRow {
  id: string
  tipo: string
  puntaje: number
  orden: number
  opciones_respuesta: OpcionRow[] | null
}

interface RespuestaBody {
  intento_id?: string
  respuestas?: Record<string, string>
}

function propietario(intento: IntentoRow): string | null {
  const relacion = intento.matriculas
  if (!relacion) return null
  if (Array.isArray(relacion)) return relacion[0]?.user_id ?? null
  return relacion.user_id ?? null
}

/**
 * Entrega y califica un intento en servidor. Aplica el tiempo límite y las
 * fechas, y califica las preguntas objetivas. Las respuestas abiertas quedan
 * pendientes de revisión docente.
 */
export async function POST(request: Request, { params }: { params: { id: string } }) {
  const supabase = await createClient()
  const {
    data: { user },
  } = await supabase.auth.getUser()

  if (!user) {
    return NextResponse.json({ error: 'Debes iniciar sesión.' }, { status: 401 })
  }

  let body: RespuestaBody
  try {
    body = (await request.json()) as RespuestaBody
  } catch {
    return NextResponse.json({ error: 'Datos inválidos.' }, { status: 400 })
  }

  const intentoId = body.intento_id
  const respuestas = body.respuestas ?? {}

  if (!intentoId) {
    return NextResponse.json({ error: 'Falta el intento.' }, { status: 400 })
  }

  const admin = createAdminClient()

  const { data: intentoData, error: intentoError } = await admin
    .from('intentos_evaluacion')
    .select('id, evaluacion_id, matricula_id, estado, iniciado_at, numero_intento, matriculas!inner(user_id)')
    .eq('id', intentoId)
    .eq('evaluacion_id', params.id)
    .maybeSingle()

  if (intentoError) {
    return NextResponse.json({ error: 'No se pudo leer el intento.' }, { status: 500 })
  }

  const intento = intentoData as unknown as IntentoRow | null

  if (!intento || propietario(intento) !== user.id) {
    return NextResponse.json({ error: 'Intento no encontrado.' }, { status: 404 })
  }

  if (intento.estado !== 'en_curso') {
    return NextResponse.json({ error: 'Este intento ya fue entregado.' }, { status: 409 })
  }

  const { data: evaluacion, error: evaluacionError } = await admin
    .from('evaluaciones')
    .select('id, fecha_fin, tiempo_limite_minutos')
    .eq('id', params.id)
    .maybeSingle()

  if (evaluacionError || !evaluacion) {
    return NextResponse.json({ error: 'Evaluación no encontrada.' }, { status: 404 })
  }

  const ahora = Date.now()

  if (evaluacion.fecha_fin && ahora > new Date(evaluacion.fecha_fin).getTime()) {
    return NextResponse.json({ error: 'La evaluación ya cerró.' }, { status: 409 })
  }

  if (evaluacion.tiempo_limite_minutos && intento.iniciado_at) {
    const limite =
      new Date(intento.iniciado_at).getTime() + evaluacion.tiempo_limite_minutos * 60_000 + GRACE_MS
    if (ahora > limite) {
      return NextResponse.json({ error: 'El tiempo límite de la evaluación ya venció.' }, { status: 409 })
    }
  }

  const { data: preguntasData, error: preguntasError } = await admin
    .from('preguntas')
    .select('id, tipo, puntaje, orden, opciones_respuesta(id, es_correcta)')
    .eq('evaluacion_id', params.id)
    .order('orden')

  if (preguntasError) {
    return NextResponse.json({ error: 'No se pudieron leer las preguntas.' }, { status: 500 })
  }

  const preguntas = (preguntasData ?? []) as unknown as PreguntaRow[]

  if (preguntas.length === 0) {
    return NextResponse.json({ error: 'La evaluación no tiene preguntas.' }, { status: 500 })
  }

  const filas: {
    intento_id: string
    pregunta_id: string
    respuesta_json: { valor: string | null }
    puntaje_obtenido: number | null
  }[] = []

  let total = 0
  let obtenido = 0
  let pendientes = 0
  let correctas = 0

  for (const pregunta of preguntas) {
    total += pregunta.puntaje
    const valor = typeof respuestas[pregunta.id] === 'string' ? respuestas[pregunta.id].trim() : ''
    let puntaje: number | null = null

    if (pregunta.tipo === 'opcion_multiple' || pregunta.tipo === 'verdadero_falso') {
      const opcion = (pregunta.opciones_respuesta ?? []).find((item) => item.id === valor)
      puntaje = opcion?.es_correcta ? pregunta.puntaje : 0
    }

    if (puntaje === null) {
      pendientes += 1
    } else {
      obtenido += puntaje
      if (puntaje > 0) correctas += 1
    }

    filas.push({
      intento_id: intentoId,
      pregunta_id: pregunta.id,
      respuesta_json: { valor: valor || null },
      puntaje_obtenido: puntaje,
    })
  }

  const { error: borradoError } = await admin.from('respuestas').delete().eq('intento_id', intentoId)
  if (borradoError) {
    return NextResponse.json({ error: 'No se pudieron guardar las respuestas.' }, { status: 500 })
  }

  const { error: insercionError } = await admin.from('respuestas').insert(filas)
  if (insercionError) {
    return NextResponse.json({ error: 'No se pudieron guardar las respuestas.' }, { status: 500 })
  }

  if (pendientes > 0) {
    const { error: pendienteError } = await admin
      .from('intentos_evaluacion')
      .update({ estado: 'entregado', entregado_at: new Date().toISOString() })
      .eq('id', intentoId)

    if (pendienteError) {
      return NextResponse.json({ error: 'No se pudo cerrar el intento.' }, { status: 500 })
    }

    return NextResponse.json({
      estado: 'entregado',
      nota_final: null,
      pendientes,
      total_preguntas: preguntas.length,
    })
  }

  const nota = total > 0 ? Math.round((obtenido / total) * 10000) / 100 : 0
  const { error: cierreError } = await admin
    .from('intentos_evaluacion')
    .update({
      estado: 'calificado',
      entregado_at: new Date().toISOString(),
      calificado_at: new Date().toISOString(),
      nota_final: nota,
    })
    .eq('id', intentoId)

  if (cierreError) {
    return NextResponse.json({ error: 'No se pudo cerrar el intento.' }, { status: 500 })
  }

  return NextResponse.json({
    estado: 'calificado',
    nota_final: nota,
    correctas,
    total_preguntas: preguntas.length,
    pendientes: 0,
  })
}
