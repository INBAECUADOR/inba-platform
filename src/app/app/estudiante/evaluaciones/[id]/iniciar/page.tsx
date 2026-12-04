'use client'

import { useCallback, useEffect, useRef, useState } from 'react'
import { useRouter } from 'next/navigation'
import { createClient } from '@/lib/supabase/client'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'
import { AlertCircle, ArrowLeft, CheckCircle2, ClipboardCheck, Clock, Play, Send } from 'lucide-react'
import Link from 'next/link'
import { cn } from '@/utils/cn'

interface Opcion {
  id: string
  texto: string
}

interface Pregunta {
  id: string
  enunciado: string
  tipo: 'opcion_multiple' | 'verdadero_falso' | 'respuesta_corta' | 'archivo'
  puntaje: number
  opciones: Opcion[]
}

interface Evaluacion {
  id: string
  titulo: string
  descripcion: string | null
  tiempo_limite_minutos: number | null
  intentos_permitidos: number
  curso_id: string
}

interface IntentoResumen {
  id: string
  numero_intento: number
  estado: string
  iniciado_at: string | null
  nota_final: number | null
}

interface IntentoMeta {
  id: string
  numero_intento: number
  iniciado_at: string
}

type Fase = 'previa' | 'cargando' | 'activa' | 'enviando'

// Las respuestas abiertas guardan la respuesta esperada como opcion para la
// calificacion por conceptos, pero nunca deben mostrarse como alternativas.
function mostrarOpciones(pregunta: Pregunta) {
  return (
    (pregunta.tipo === 'opcion_multiple' || pregunta.tipo === 'verdadero_falso') && pregunta.opciones.length > 0
  )
}

function formatearTiempo(segundos: number) {
  const minutos = Math.floor(segundos / 60)
  const resto = segundos % 60
  return `${minutos}:${String(resto).padStart(2, '0')}`
}

function notasDe(intentos: IntentoResumen[]) {
  return intentos
    .map((intento) => (intento.nota_final === null ? null : Number(intento.nota_final)))
    .filter((nota): nota is number => typeof nota === 'number' && !Number.isNaN(nota))
}

export default function IniciarEvaluacionPage({ params }: { params: { id: string } }) {
  const router = useRouter()
  const [evaluacion, setEvaluacion] = useState<Evaluacion | null>(null)
  const [intentos, setIntentos] = useState<IntentoResumen[]>([])
  const [intento, setIntento] = useState<IntentoMeta | null>(null)
  const [preguntas, setPreguntas] = useState<Pregunta[]>([])
  const [respuestas, setRespuestas] = useState<Record<string, string>>({})
  const [fase, setFase] = useState<Fase>('previa')
  const [previaLista, setPreviaLista] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [ahora, setAhora] = useState(() => Date.now())
  const autoEntregado = useRef(false)
  const autoguardadoListo = useRef(false)

  const cargar = useCallback(async () => {
    const supabase = createClient()
    setError(null)

    try {
      const {
        data: { user },
      } = await supabase.auth.getUser()

      if (!user) {
        setError('Debes iniciar sesión.')
        return
      }

      const { data: evaluacionData, error: evaluacionError } = await supabase
        .from('evaluaciones')
        .select('id, titulo, descripcion, tiempo_limite_minutos, intentos_permitidos, curso_id')
        .eq('id', params.id)
        .maybeSingle()

      if (evaluacionError || !evaluacionData) {
        setError('No se encontró la evaluación o no tienes acceso a ella.')
        return
      }

      setEvaluacion(evaluacionData as Evaluacion)

      const { data: matricula } = await supabase
        .from('matriculas')
        .select('id')
        .eq('user_id', user.id)
        .eq('curso_id', evaluacionData.curso_id)
        .eq('estado', 'activa')
        .order('created_at', { ascending: false })
        .limit(1)
        .maybeSingle()

      if (!matricula) {
        setError('No tienes matrícula activa en este curso.')
        return
      }

      const { data: intentosData } = await supabase
        .from('intentos_evaluacion')
        .select('id, numero_intento, estado, iniciado_at, nota_final')
        .eq('evaluacion_id', params.id)
        .eq('matricula_id', matricula.id)
        .order('numero_intento', { ascending: false })

      setIntentos((intentosData ?? []) as IntentoResumen[])
    } catch {
      setError('No se pudo cargar la evaluación.')
    } finally {
      setPreviaLista(true)
    }
  }, [params.id])

  useEffect(() => {
    void cargar()
  }, [cargar])

  const limiteMinutos = evaluacion?.tiempo_limite_minutos ?? null
  const deadline =
    intento && limiteMinutos ? new Date(intento.iniciado_at).getTime() + limiteMinutos * 60_000 : null
  const segundosRestantes = deadline ? Math.max(0, Math.ceil((deadline - ahora) / 1000)) : null

  useEffect(() => {
    const id = window.setInterval(() => setAhora(Date.now()), 1000)
    return () => window.clearInterval(id)
  }, [])

  const comenzar = useCallback(async () => {
    setFase('cargando')
    setError(null)
    autoguardadoListo.current = false

    try {
      const respuesta = await fetch(`/api/evaluaciones/${params.id}/iniciar`, { method: 'POST' })
      const data = (await respuesta.json()) as {
        error?: string
        intento_id?: string
        numero_intento?: number
        iniciado_at?: string
      }

      if (!respuesta.ok || !data.intento_id || !data.iniciado_at) {
        setError(data.error ?? 'No se pudo iniciar el intento.')
        setFase('previa')
        return
      }

      setIntento({
        id: data.intento_id,
        numero_intento: data.numero_intento ?? 1,
        iniciado_at: data.iniciado_at,
      })

      const supabase = createClient()
      const { data: preguntasData, error: preguntasError } = await supabase.rpc('obtener_preguntas_intento', {
        p_intento_id: data.intento_id,
      })

      if (preguntasError) {
        setError(preguntasError.message)
        setFase('previa')
        return
      }

      const lista = (preguntasData as Pregunta[]) ?? []
      setPreguntas(lista)

      let restauradas: Record<string, string> = {}
      try {
        const guardado = window.localStorage.getItem(`inba-intento-${data.intento_id}`)
        if (guardado) {
          const parsed = JSON.parse(guardado) as Record<string, string>
          for (const pregunta of lista) {
            if (typeof parsed[pregunta.id] === 'string') {
              restauradas[pregunta.id] = parsed[pregunta.id]
            }
          }
        }
      } catch {
        restauradas = {}
      }

      setRespuestas(restauradas)
      autoguardadoListo.current = true
      setAhora(Date.now())
      autoEntregado.current = false
      setFase('activa')
    } catch {
      setError('No se pudo conectar con el servidor.')
      setFase('previa')
    }
  }, [params.id])

  const entregar = useCallback(
    async (automatico = false) => {
      if (!intento) return

      if (!automatico) {
        const sinResponder = preguntas.filter((pregunta) => !respuestas[pregunta.id]?.trim())
        if (sinResponder.length > 0) {
          setError(`Faltan ${sinResponder.length} preguntas por responder.`)
          return
        }
      }

      setError(null)
      setFase('enviando')

      try {
        const respuesta = await fetch(`/api/evaluaciones/${params.id}/entregar`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ intento_id: intento.id, respuestas }),
        })
        const data = (await respuesta.json()) as { error?: string }

        if (!respuesta.ok) {
          setError(data.error ?? 'No se pudo entregar la evaluación.')
          setFase('activa')
          return
        }

        try {
          window.localStorage.removeItem(`inba-intento-${intento.id}`)
        } catch {
          // Sin almacenamiento local: no es bloqueante.
        }

        router.replace(`/app/estudiante/evaluaciones/${params.id}/resultado`)
      } catch {
        setError('No se pudo conectar con el servidor.')
        setFase('activa')
      }
    },
    [intento, preguntas, respuestas, params.id, router],
  )

  useEffect(() => {
    if (fase !== 'activa' || segundosRestantes === null) return
    if (segundosRestantes <= 0 && !autoEntregado.current) {
      autoEntregado.current = true
      void entregar(true)
    }
  }, [fase, segundosRestantes, entregar])

  useEffect(() => {
    if (!intento || !autoguardadoListo.current) return
    try {
      window.localStorage.setItem(`inba-intento-${intento.id}`, JSON.stringify(respuestas))
    } catch {
      // Sin almacenamiento local: las respuestas siguen en memoria.
    }
  }, [respuestas, intento])

  const actualizarRespuesta = (preguntaId: string, valor: string) => {
    setRespuestas((prev) => ({ ...prev, [preguntaId]: valor }))
  }

  if (fase === 'cargando' || (fase === 'previa' && !previaLista)) {
    return (
      <div className="container-inba py-8">
        <div className="flex h-64 flex-col items-center justify-center gap-4 text-center">
          <svg className="h-12 w-12 animate-spin text-primary" fill="none" viewBox="0 0 24 24" aria-hidden="true">
            <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
            <path
              className="opacity-75"
              fill="currentColor"
              d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"
            />
          </svg>
          <p className="text-muted-foreground">
            {fase === 'cargando' ? 'Preparando tu evaluación...' : 'Cargando evaluación...'}
          </p>
        </div>
      </div>
    )
  }

  if (fase === 'previa') {
    const notas = notasDe(intentos)
    const mejorNota = notas.length > 0 ? Math.max(...notas) : null
    const aprobado = mejorNota !== null && mejorNota >= 70
    const permitidos = evaluacion?.intentos_permitidos ?? 1
    const usados = intentos.length
    const restantes = permitidos > 0 ? Math.max(0, permitidos - usados) : Number.POSITIVE_INFINITY
    const enCurso = intentos.find((item) => item.estado === 'en_curso') ?? null
    const enCursoVencido = Boolean(
      enCurso &&
        limiteMinutos &&
        enCurso.iniciado_at &&
        ahora > new Date(enCurso.iniciado_at).getTime() + limiteMinutos * 60_000,
    )
    const puedeComenzar = !aprobado && restantes > 0
    const continuar = enCurso && !enCursoVencido

    return (
      <div className="container-inba max-w-3xl space-y-6 py-8">
        <Link
          href="/app/estudiante/evaluaciones"
          className="inline-flex items-center gap-1 text-sm font-medium text-muted-foreground transition-colors hover:text-primary"
        >
          <ArrowLeft className="h-4 w-4" aria-hidden="true" />
          Volver a evaluaciones
        </Link>

        <header className="space-y-3">
          <h1 className="text-2xl font-bold text-foreground sm:text-3xl">{evaluacion?.titulo}</h1>
          {evaluacion?.descripcion && <p className="text-muted-foreground">{evaluacion.descripcion}</p>}
          <div className="flex flex-wrap gap-2">
            <Badge variant="outline" className="gap-1">
              <ClipboardCheck className="h-3.5 w-3.5" aria-hidden="true" />
              20 preguntas
            </Badge>
            {limiteMinutos && (
              <Badge variant="outline" className="gap-1">
                <Clock className="h-3.5 w-3.5" aria-hidden="true" />
                Límite: {limiteMinutos} min
              </Badge>
            )}
            <Badge variant="outline">
              Intento {continuar ? enCurso?.numero_intento : usados + 1} de{' '}
              {permitidos > 0 ? permitidos : '∞'}
            </Badge>
            <Badge variant="outline">Aprueba con 70/100</Badge>
          </div>
        </header>

        {error && (
          <div className="flex items-start gap-2 rounded-lg border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
            <AlertCircle className="mt-0.5 h-4 w-4 flex-shrink-0" aria-hidden="true" />
            <span>{error}</span>
          </div>
        )}

        <Card>
          <CardHeader>
            <CardTitle className="text-lg">Antes de comenzar</CardTitle>
          </CardHeader>
          <CardContent className="space-y-4 text-sm text-muted-foreground">
            <ul className="list-disc space-y-2 pl-5">
              <li>La evaluación tiene 20 preguntas de opción múltiple y verdadero/falso.</li>
              <li>Se califica automáticamente al entregar; la nota mínima de aprobación es 70/100.</li>
              {limiteMinutos && (
                <li>
                  El cronómetro de {limiteMinutos} minutos empieza al comenzar. Si llega a cero, la evaluación se
                  entrega automáticamente con lo que hayas respondido.
                </li>
              )}
              <li>Puedes cerrar la pestaña y continuar después, pero el tiempo sigue corriendo.</li>
            </ul>

            {aprobado ? (
              <div className="flex flex-col gap-3 rounded-lg border border-primary/30 bg-primary/5 p-4 sm:flex-row sm:items-center sm:justify-between">
                <p className="flex items-center gap-2 font-medium text-foreground">
                  <CheckCircle2 className="h-5 w-5 text-green-600" aria-hidden="true" />
                  Ya aprobaste esta evaluación con {mejorNota?.toFixed(2)}/100.
                </p>
                <Link href={`/app/estudiante/evaluaciones/${params.id}/resultado`} className="btn-outline justify-center">
                  Ver resultado
                </Link>
              </div>
            ) : continuar ? (
              <div className="space-y-3">
                <p className="rounded-lg border border-primary/30 bg-primary/5 p-3 text-foreground">
                  Tienes un intento en curso (#{enCurso?.numero_intento}). Puedes continuar donde lo dejaste.
                </p>
                <Button onClick={comenzar} className="gap-2" size="lg">
                  <Play className="h-4 w-4" aria-hidden="true" />
                  Continuar intento {enCurso?.numero_intento}
                </Button>
              </div>
            ) : enCurso && enCursoVencido ? (
              <div className="space-y-3">
                <p className="rounded-lg border border-amber-500/40 bg-amber-500/10 p-3 text-foreground">
                  El intento #{enCurso.numero_intento} superó el tiempo límite y se cerrará con 0. Todavía puedes
                  comenzar otro intento.
                </p>
                <Button onClick={comenzar} className="gap-2" size="lg">
                  <Play className="h-4 w-4" aria-hidden="true" />
                  Comenzar nuevo intento
                </Button>
              </div>
            ) : puedeComenzar ? (
              <div className="space-y-3">
                <p className="rounded-lg border border-border bg-muted/40 p-3 text-foreground">
                  Al comenzar se creará el intento {usados + 1} de {permitidos > 0 ? permitidos : '∞'} y el
                  cronómetro empezará a correr.
                </p>
                <Button onClick={comenzar} className="gap-2" size="lg">
                  <Play className="h-4 w-4" aria-hidden="true" />
                  Comenzar evaluación
                </Button>
              </div>
            ) : (
              <div className="space-y-3">
                <p className="rounded-lg border border-border bg-muted/40 p-3 text-foreground">
                  No te quedan intentos disponibles para esta evaluación.
                </p>
                <Link href="/app/estudiante/evaluaciones" className="btn-outline inline-flex justify-center">
                  Volver a evaluaciones
                </Link>
              </div>
            )}
          </CardContent>
        </Card>
      </div>
    )
  }

  const respondidas = preguntas.filter((pregunta) => respuestas[pregunta.id]?.trim()).length
  const porcentaje = preguntas.length > 0 ? Math.round((respondidas / preguntas.length) * 100) : 0
  const enviando = fase === 'enviando'
  const tiempoAgotado = segundosRestantes !== null && segundosRestantes <= 0
  const tiempoCritico = segundosRestantes !== null && segundosRestantes <= 300

  return (
    <div className="container-inba max-w-3xl space-y-6 py-8">
      <Link
        href="/app/estudiante/evaluaciones"
        className="inline-flex items-center gap-1 text-sm font-medium text-muted-foreground transition-colors hover:text-primary"
      >
        <ArrowLeft className="h-4 w-4" aria-hidden="true" />
        Volver a evaluaciones
      </Link>

      <header className="space-y-3">
        <h1 className="text-2xl font-bold text-foreground sm:text-3xl">{evaluacion?.titulo}</h1>
        <div className="flex flex-wrap items-center gap-2">
          <Badge variant="outline" className="gap-1">
            <ClipboardCheck className="h-3.5 w-3.5" aria-hidden="true" />
            Intento {intento?.numero_intento} de{' '}
            {evaluacion?.intentos_permitidos && evaluacion.intentos_permitidos > 0
              ? evaluacion.intentos_permitidos
              : '∞'}
          </Badge>
          {segundosRestantes !== null ? (
            <Badge
              variant={tiempoCritico ? 'destructive' : 'outline'}
              className="gap-1"
              aria-live="polite"
            >
              <Clock className="h-3.5 w-3.5" aria-hidden="true" />
              {tiempoAgotado ? 'Tiempo agotado' : formatearTiempo(segundosRestantes)}
            </Badge>
          ) : (
            <Badge variant="outline" className="gap-1">
              <Clock className="h-3.5 w-3.5" aria-hidden="true" />
              Sin límite de tiempo
            </Badge>
          )}
        </div>

        <div className="space-y-2">
          <div className="flex items-center justify-between text-sm text-muted-foreground">
            <span>
              {respondidas} de {preguntas.length} respondidas
            </span>
            <span>{porcentaje}%</span>
          </div>
          <div
            className="h-2 w-full overflow-hidden rounded-full bg-muted"
            role="progressbar"
            aria-valuemin={0}
            aria-valuemax={preguntas.length}
            aria-valuenow={respondidas}
            aria-label="Progreso de la evaluación"
          >
            <div
              className="h-full rounded-full bg-primary transition-all"
              style={{ width: `${porcentaje}%` }}
            />
          </div>
        </div>
      </header>

      {tiempoAgotado && (
        <div className="flex items-start gap-2 rounded-lg border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
          <Clock className="mt-0.5 h-4 w-4 flex-shrink-0" aria-hidden="true" />
          <span>El tiempo límite terminó. La evaluación se está entregando con las respuestas registradas.</span>
        </div>
      )}

      <div className={cn('space-y-4', enviando && 'pointer-events-none opacity-70')}>
        {preguntas.map((pregunta, index) => (
          <Card key={pregunta.id}>
            <CardHeader className="pb-3">
              <CardTitle className="text-base font-semibold">
                <span className="mr-2 text-primary">{index + 1}.</span>
                {pregunta.enunciado}
              </CardTitle>
            </CardHeader>
            <CardContent className="space-y-3">
              {mostrarOpciones(pregunta) ? (
                <fieldset className="space-y-2">
                  <legend className="sr-only">{pregunta.enunciado}</legend>
                  {pregunta.opciones.map((opcion) => (
                    <label
                      key={opcion.id}
                      className="flex cursor-pointer items-start gap-2 rounded-lg border border-border p-3 text-sm transition-colors hover:bg-muted/50"
                    >
                      <input
                        type="radio"
                        name={`pregunta-${pregunta.id}`}
                        value={opcion.id}
                        checked={respuestas[pregunta.id] === opcion.id}
                        onChange={() => actualizarRespuesta(pregunta.id, opcion.id)}
                        disabled={enviando || tiempoAgotado}
                        className="mt-0.5 h-4 w-4 accent-[hsl(var(--primary))]"
                      />
                      <span className="text-foreground">{opcion.texto}</span>
                    </label>
                  ))}
                </fieldset>
              ) : (
                <div className="space-y-2">
                  <label htmlFor={`respuesta-${pregunta.id}`} className="sr-only">
                    Respuesta
                  </label>
                  <textarea
                    id={`respuesta-${pregunta.id}`}
                    value={respuestas[pregunta.id] ?? ''}
                    onChange={(event) => actualizarRespuesta(pregunta.id, event.target.value)}
                    rows={3}
                    disabled={enviando || tiempoAgotado}
                    className="w-full rounded-md border border-input bg-background px-3 py-2 text-sm ring-offset-background placeholder:text-muted-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2"
                    placeholder="Escribe tu respuesta"
                  />
                  {pregunta.tipo !== 'respuesta_corta' && (
                    <p className="text-xs text-muted-foreground">
                      Esta pregunta se responde por escrito y será revisada por el docente.
                    </p>
                  )}
                </div>
              )}
            </CardContent>
          </Card>
        ))}
      </div>

      {error && (
        <div className="flex items-start gap-2 rounded-lg border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
          <AlertCircle className="mt-0.5 h-4 w-4 flex-shrink-0" aria-hidden="true" />
          <span>{error}</span>
        </div>
      )}

      <div className="flex flex-col gap-3 sm:flex-row">
        <Button
          onClick={() => void entregar(false)}
          disabled={enviando || preguntas.length === 0 || tiempoAgotado}
          className="gap-2"
        >
          <Send className="h-4 w-4" aria-hidden="true" />
          {enviando ? 'Enviando...' : 'Entregar evaluación'}
        </Button>
        <Link href="/app/estudiante/evaluaciones" className="btn-outline text-center">
          Salir (puedes continuar después)
        </Link>
      </div>
    </div>
  )
}
