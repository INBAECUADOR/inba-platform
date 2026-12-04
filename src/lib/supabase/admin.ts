import { createClient } from '@supabase/supabase-js'

/**
 * Cliente con service role para operaciones de solo servidor.
 *
 * No importar desde componentes de cliente: la clave no lleva el prefijo
 * NEXT_PUBLIC y no debe llegar al navegador. Se usa para leer datos que las
 * políticas RLS no exponen al estudiante, como la explicación de una pregunta
 * después de entregar el intento.
 */
export function createAdminClient() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL
  const key = process.env.SUPABASE_SERVICE_ROLE_KEY

  if (!url || !key) {
    throw new Error('Faltan NEXT_PUBLIC_SUPABASE_URL o SUPABASE_SERVICE_ROLE_KEY')
  }

  return createClient(url, key, {
    auth: {
      persistSession: false,
      autoRefreshToken: false,
    },
  })
}
