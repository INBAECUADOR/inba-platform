import Image from 'next/image'
import { cn } from '@/utils/cn'

interface LogoProps {
  className?: string
  priority?: boolean
}

/**
 * Emblema oficial: INBA + globo con la bandera y el escudo del Ecuador +
 * leyenda circular + ECUADOR. Se usa como imagen para no reinterpretar la marca.
 */
export function InbaEmblem({ className, priority = false }: LogoProps) {
  return (
    <Image
      src="/brand/inba-logo.svg"
      alt="INBA Ecuador — International Natural Bodybuilding Association"
      width={900}
      height={1120}
      unoptimized
      priority={priority}
      className={cn('h-auto select-none', className)}
    />
  )
}

/** Versión horizontal para barras de navegación. */
export function InbaLogo({ className, priority = false }: LogoProps) {
  return (
    <Image
      src="/brand/inba-logo-horizontal.svg"
      alt="INBA Ecuador"
      width={560}
      height={152}
      unoptimized
      priority={priority}
      className={cn('h-10 w-auto select-none', className)}
    />
  )
}

/** Globo suelto, para favicon, avatares y fondos. */
export function InbaIcon({ className, priority = false }: LogoProps) {
  return (
    <Image
      src="/brand/inba-icon.svg"
      alt="INBA Ecuador"
      width={660}
      height={660}
      unoptimized
      priority={priority}
      className={cn('h-10 w-10 select-none', className)}
    />
  )
}
