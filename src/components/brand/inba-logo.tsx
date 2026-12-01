import Image from 'next/image'
import { cn } from '@/utils/cn'

interface LogoProps {
  className?: string
  priority?: boolean
}

/**
 * Logo oficial entregado por INBA Ecuador (public/brand/inba-logo.png).
 * Se sirve el archivo original sin recortes, retoques ni reinterpretaciones.
 * El emblema tiene fondo blanco, por eso se presenta sobre una placa clara.
 */
const LOGO_SRC = '/brand/inba-logo.png'
const LOGO_WIDTH = 1200
const LOGO_HEIGHT = 1500
const LOGO_ALT =
  'INBA Ecuador — Asociación Internacional de Fisicoculturismo Natural'

/** Emblema completo, para portada, pie de página y pantallas de acceso. */
export function InbaEmblem({ className, priority = false }: LogoProps) {
  return (
    <span
      className={cn(
        'inline-block rounded-2xl bg-white p-1.5 shadow-sm ring-1 ring-black/5',
        className
      )}
    >
      <Image
        src={LOGO_SRC}
        alt={LOGO_ALT}
        width={LOGO_WIDTH}
        height={LOGO_HEIGHT}
        unoptimized
        priority={priority}
        className="h-auto w-full select-none"
      />
    </span>
  )
}

/** Versión compacta para barras de navegación. Mismo archivo original. */
export function InbaLogo({
  className,
  priority = false,
  heightClass = 'h-12 sm:h-14',
}: LogoProps & { heightClass?: string }) {
  return (
    <span
      className={cn(
        'inline-flex shrink-0 items-center justify-center rounded-md bg-white p-0.5 shadow-sm ring-1 ring-black/5',
        className
      )}
    >
      <Image
        src={LOGO_SRC}
        alt="INBA Ecuador"
        width={LOGO_WIDTH}
        height={LOGO_HEIGHT}
        unoptimized
        priority={priority}
        className={cn('w-auto select-none', heightClass)}
      />
    </span>
  )
}

/** El mismo logo para avatares y espacios cuadrados. */
export function InbaIcon({ className, priority = false }: LogoProps) {
  return (
    <Image
      src={LOGO_SRC}
      alt="INBA Ecuador"
      width={LOGO_WIDTH}
      height={LOGO_HEIGHT}
      unoptimized
      priority={priority}
      className={cn('h-10 w-auto select-none', className)}
    />
  )
}
