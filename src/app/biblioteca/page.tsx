import type { Metadata } from 'next'
import Link from 'next/link'
import { BookOpen, ExternalLink, GraduationCap, Info, Library, Target } from 'lucide-react'
import { biblioteca } from '@/content/biblioteca'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Badge } from '@/components/ui/badge'

export const metadata: Metadata = {
  title: 'Biblioteca y lecturas - INBA Ecuador',
  description:
    'Fuentes de estudio del programa de Certificación de Entrenadores de INBA Ecuador: libros, revisiones científicas y documentos oficiales por módulo.',
}

const TIPO_LABEL: Record<string, string> = {
  libro: 'Libro',
  articulo: 'Artículo científico',
  guia: 'Documento oficial',
  web: 'Recurso web',
}

const modulos = Object.values(biblioteca).sort((a, b) => a.orden - b.orden)
const totalLecturas = modulos.reduce((total, modulo) => total + modulo.lecturas.length, 0)

export default function BibliotecaPage() {
  return (
    <main>
      <section className="section-inba border-b border-border bg-muted/30">
        <div className="container-inba">
          <div className="mx-auto max-w-3xl space-y-4 text-center">
            <p className="inline-flex items-center gap-2 rounded-full border border-primary/30 bg-primary/10 px-4 py-1 text-sm font-medium text-primary">
              <Library className="h-4 w-4" aria-hidden="true" />
              Biblioteca de estudio
            </p>
            <h1 className="text-3xl font-bold text-foreground sm:text-4xl">
              Dónde leer cada tema del programa
            </h1>
            <p className="text-lg text-muted-foreground">
              {totalLecturas} fuentes organizadas en {modulos.length} módulos: libros de referencia,
              revisiones científicas y documentos oficiales. Cada lectura indica autor, año y para qué
              sirve, para que puedas profundizar sin perderte.
            </p>
            <div className="flex flex-col items-center justify-center gap-3 sm:flex-row">
              <Link href="/formacion/certificacion" className="btn-primary gap-2">
                <GraduationCap className="h-4 w-4" aria-hidden="true" />
                Ver la certificación
              </Link>
              <Link href="/contacto" className="btn-outline gap-2">
                <BookOpen className="h-4 w-4" aria-hidden="true" />
                Consultar por el programa
              </Link>
            </div>
          </div>
        </div>
      </section>

      <section className="section-inba">
        <div className="container-inba grid gap-8 lg:grid-cols-[260px_1fr]">
          <aside className="lg:sticky lg:top-24 lg:self-start">
            <Card>
              <CardHeader>
                <CardTitle className="text-sm uppercase tracking-wide text-muted-foreground">
                  Módulos
                </CardTitle>
              </CardHeader>
              <CardContent>
                <nav aria-label="Índice de módulos">
                  <ol className="space-y-1.5 text-sm">
                    {modulos.map((modulo) => (
                      <li key={modulo.orden}>
                        <a
                          href={`#modulo-${modulo.orden}`}
                          className="flex gap-2 rounded px-2 py-1 text-muted-foreground transition-colors hover:bg-muted hover:text-primary"
                        >
                          <span className="font-semibold text-primary">{modulo.orden}.</span>
                          <span>{modulo.titulo}</span>
                        </a>
                      </li>
                    ))}
                  </ol>
                </nav>
              </CardContent>
            </Card>
          </aside>

          <div className="space-y-8">
            <Card className="border-primary/30 bg-primary/5">
              <CardContent className="flex gap-3 p-5 text-sm text-muted-foreground">
                <Info className="mt-0.5 h-5 w-5 flex-shrink-0 text-primary" aria-hidden="true" />
                <div className="space-y-1">
                  <p className="font-medium text-foreground">Cómo usar esta biblioteca</p>
                  <p>
                    Las lecturas complementan las lecciones; no las reemplazan. Algunos artículos
                    científicos están en acceso abierto y otros requieren suscripción institucional:
                    en ese caso basta con leer el resumen y las conclusiones. Los documentos oficiales
                    (reglamento, WADA, leyes) son de consulta gratuita.
                  </p>
                </div>
              </CardContent>
            </Card>

            {modulos.map((modulo) => (
              <section key={modulo.orden} id={`modulo-${modulo.orden}`} aria-label={`Módulo ${modulo.orden}`}>
                <Card>
                  <CardHeader className="space-y-2">
                    <div className="flex flex-wrap items-center gap-2">
                      <Badge variant="outline">Módulo {modulo.orden}</Badge>
                      <Badge variant="secondary">{modulo.lecturas.length} lecturas</Badge>
                    </div>
                    <CardTitle className="text-xl">{modulo.titulo}</CardTitle>
                    <p className="text-sm text-muted-foreground">{modulo.resumen}</p>
                  </CardHeader>
                  <CardContent className="space-y-6">
                    <div className="space-y-2">
                      <h3 className="flex items-center gap-2 text-sm font-semibold text-foreground">
                        <Target className="h-4 w-4 text-primary" aria-hidden="true" />
                        Conceptos que debes dominar
                      </h3>
                      <ul className="list-disc space-y-1.5 pl-5 text-sm text-muted-foreground">
                        {modulo.conceptosClave.map((concepto) => (
                          <li key={concepto}>{concepto}</li>
                        ))}
                      </ul>
                    </div>

                    <div className="space-y-3">
                      <h3 className="flex items-center gap-2 text-sm font-semibold text-foreground">
                        <BookOpen className="h-4 w-4 text-primary" aria-hidden="true" />
                        Dónde leer más
                      </h3>
                      <ul className="divide-y divide-border">
                        {modulo.lecturas.map((lectura) => (
                          <li key={`${lectura.titulo}-${lectura.anio ?? ''}`} className="space-y-1 py-3">
                            <div className="flex flex-wrap items-baseline gap-x-2">
                              {lectura.url ? (
                                <a
                                  href={lectura.url}
                                  target="_blank"
                                  rel="noopener noreferrer"
                                  className="inline-flex items-center gap-1 font-medium text-primary hover:underline"
                                >
                                  {lectura.titulo}
                                  <ExternalLink className="h-3.5 w-3.5" aria-hidden="true" />
                                </a>
                              ) : (
                                <span className="font-medium text-foreground">{lectura.titulo}</span>
                              )}
                              <span className="text-xs uppercase tracking-wide text-muted-foreground">
                                {TIPO_LABEL[lectura.tipo] ?? lectura.tipo}
                                {lectura.anio ? ` · ${lectura.anio}` : ''}
                              </span>
                            </div>
                            {lectura.autores && (
                              <p className="text-sm text-muted-foreground">{lectura.autores}</p>
                            )}
                            {lectura.nota && (
                              <p className="text-sm text-muted-foreground">{lectura.nota}</p>
                            )}
                          </li>
                        ))}
                      </ul>
                    </div>
                  </CardContent>
                </Card>
              </section>
            ))}

            <Card className="border-border bg-muted/40">
              <CardContent className="space-y-2 p-5 text-sm text-muted-foreground">
                <p className="font-medium text-foreground">Sobre las fuentes</p>
                <p>
                  Priorizamos revisiones sistemáticas, posicionamientos de sociedades científicas
                  (ACSM, NSCA, ISSN, IOC, WADA) y documentos oficiales del deporte ecuatoriano. Cuando
                  una recomendación cambie con la evidencia, actualizaremos esta biblioteca y la
                  versión vigente del material del curso.
                </p>
                <p>
                  ¿Detectaste un enlace caído o una fuente desactualizada?{' '}
                  <Link href="/contacto" className="text-primary hover:underline">
                    Escríbenos
                  </Link>
                  .
                </p>
              </CardContent>
            </Card>
          </div>
        </div>
      </section>
    </main>
  )
}
