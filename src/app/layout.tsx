import './globals.css'
import { Header } from '@/components/layout/header'
import { Footer } from '@/components/layout/footer'
import { SiteChrome } from '@/components/layout/site-chrome'
import { Providers } from '@/components/providers'
import type { Metadata } from 'next'
import { ReactNode } from 'react'

export const metadata: Metadata = {
  metadataBase: new URL(process.env.NEXT_PUBLIC_APP_URL || 'https://inba-platform.vercel.app'),
  title: 'INBA Ecuador | Asociación Internacional de Fisicoculturismo Natural',
  description:
    'Asociación Internacional de Fisicoculturismo Natural en Ecuador. Formación certificada de entrenadores, competencias naturales y verificación pública de certificados.',
  openGraph: {
    type: 'website',
    locale: 'es_EC',
    siteName: 'INBA Ecuador',
    title: 'INBA Ecuador | Asociación Internacional de Fisicoculturismo Natural',
    description:
      'Formación certificada de entrenadores, competencias naturales y verificación pública de certificados.',
    url: '/',
  },
  twitter: {
    card: 'summary_large_image',
    title: 'INBA Ecuador | Asociación Internacional de Fisicoculturismo Natural',
    description:
      'Formación certificada de entrenadores, competencias naturales y verificación pública de certificados.',
  },
}

export default function RootLayout({
  children,
}: {
  children: ReactNode
}) {
  return (
    <html lang="es" suppressHydrationWarning>
      <body className="flex min-h-screen flex-col">
        <Providers>
          <SiteChrome header={<Header />} footer={<Footer />}>
            {children}
          </SiteChrome>
        </Providers>
      </body>
    </html>
  )
}
