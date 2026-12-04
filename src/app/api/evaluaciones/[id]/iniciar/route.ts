import { NextResponse } from 'next/server'
import { createClient } from '@/lib/supabase/server'
import { createAdminClient } from '@/lib/supabase/admin'

export const dynamic = 'force-dynamic'

interface IntentoRow {
  id: string
  numero_intento: number
  estado: string
  iniciado_at: string | null
  nota_final: number | null
}

/**
 * Inicia o reanuda un intento aplicando en servidor las fechas de apertura y
 * cierre y el tiempo límite. Un intento abierto que ya venció se cierra con 0
 * para que no pueda reanudarse indefinidamente.
 */
export async function POST(_request: Request, { params }: { params: { id: string } }) {
  const supabase = await createClient()
  const {
    data: { user },
  } = await supabase.auth.getUser()

  if (!user) {
    return NextResponse.json({ error: 'Debes iniciar sesión.' }, { status: 401 })
  }

  const admin = createAdminClient()

  const { data: evaluacion, error: evaluacionError } = await admin
    .from('evaluaciones')
    .select('id, curso_id, estado, fecha_inicio, fecha_fin, tiempo_limite_minutos, intentos_permitidos')
    .eq('id', params.id)
    .maybeSingle()

  if (evaluacionError) {
    return NextResponse.json({ error: 'No se pudo leer la evaluación.' }, { status: 500 })
  }

  if (!evaluacion || evaluacion.estado !== 'publicado') {
    return NextResponse.json({ error: 'Evaluación no disponible.' }, { status: 404 })
  }

  const ahora = Date.now()

  if (evaluacion.fecha_inicio && ahora < new Date(evaluacion.fecha_inicio).getTime()) {
    return NextResponse.json({ error: 'La evaluación aún no está abierta.' }, { status: 409 })
  }

  if (evaluacion.fecha_fin && ahora > new Date(evaluacion.fecha_fin).getTime()) {
    return NextResponse.json({ error: 'La evaluación ya cerró.' }, { status: 409 })
  }

  const { data: matricula, error: matriculaError } = await admin
    .from('matriculas')
    .select('id')
    .eq('user_id', user.id)
    .eq('curso_id', evaluacion.curso_id)
    .eq('estado', 'activa')
    .order('created_at', { ascending: false })
    .limit(1)
    .maybeSingle()

  if (matriculaError) {
    return NextResponse.json({ error: 'No se pudo verificar tu matrícula.' }, { status: 500 })
  }

  if (!matricula) {
    return NextResponse.json({ error: 'No tienes matrícula activa en este curso.' }, { status: 403 })
  }

  const { data: intentos, error: intentosError } = await admin
    .from('intentos_evaluacion')
    .select('id, numero_intento, estado, iniciado_at, nota_final')
    .eq('evaluacion_id', params.id)
    .eq('matricula_id', matricula.id)
    .order('numero_intento', { ascending: false })

  if (intentosError) {
    return NextResponse.json({ error: 'No se pudieron leer tus intentos.' }, { status: 500 })
  }

  const limite = evaluacion.tiempo_limite_minutos
  const filas = (intentos ?? []) as IntentoRow[]
  const enCurso = filas.find((intento) => intento.estado === 'en_curso')

  if (enCurso) {
    const inicio = enCurso.iniciado_at ? new Date(enCurso.iniciado_at).getTime() : null
    const vencido = Boolean(limite && inicio && ahora > inicio + limite * 60_000)

    if (!vencido) {
      return NextResponse.json({
        intento_id: enCurso.id,
        numero_intento: enCurso.numero_intento,
        iniciado_at: enCurso.iniciado_at,
        intentos_permitidos: evaluacion.intentos_permitidos,
        tiempo_limite_minutos: limite,
        reanudado: true,
      })
    }

    const { error: cierreError } = await admin
      .from('intentos_evaluacion')
      .update({
        estado: 'calificado',
        entregado_at: new Date().toISOString(),
        calificado_at: new Date().toISOString(),
        nota_final: 0,
      })
      .eq('id', enCurso.id)
      .eq('estado', 'en_curso')

    if (cierreError) {
      return NextResponse.json({ error: 'No se pudo cerrar el intento vencido.' }, { status: 500 })
    }
  }

  const usados = filas.length
  const permitidos = evaluacion.intentos_permitidos ?? 1

  if (permitidos > 0 && usados >= permitidos) {
    return NextResponse.json({ error: 'Ya usaste los intentos permitidos para esta evaluación.' }, { status: 409 })
  }

  const siguiente = Math.max(0, ...filas.map((intento) => intento.numero_intento ?? 0)) + 1

  const { data: nuevo, error: insertError } = await admin
    .from('intentos_evaluacion')
    .insert({
      evaluacion_id: params.id,
      matricula_id: matricula.id,
      numero_intento: siguiente,
      estado: 'en_curso',
    })
    .select('id, numero_intento, iniciado_at')
    .single()

  if (insertError || !nuevo) {
    return NextResponse.json({ error: 'No se pudo iniciar el intento.' }, { status: 500 })
  }

  return NextResponse.json({
    intento_id: nuevo.id,
    numero_intento: nuevo.numero_intento,
    iniciado_at: nuevo.iniciado_at,
    intentos_permitidos: permitidos,
    tiempo_limite_minutos: limite,
    reanudado: false,
  })
}
