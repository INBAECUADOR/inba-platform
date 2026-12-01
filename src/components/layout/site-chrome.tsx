'use client'

import { usePathname } from 'next/navigation'
import { ReactNode } from 'react'

interface Props {
  header: ReactNode
  footer: ReactNode
  children: ReactNode
}

/**
 * El área privada (/app) tiene su propia navegación (barra lateral).
 * Ocultar el header y el footer públicos evita que se superpongan al panel.
 */
export function SiteChrome({ header, footer, children }: Props) {
  const pathname = usePathname()
  const isPrivateArea = pathname?.startsWith('/app')

  if (isPrivateArea) {
    return <main className="flex-1">{children}</main>
  }

  return (
    <>
      {header}
      <main className="flex-1">{children}</main>
      {footer}
    </>
  )
}
