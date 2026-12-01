-- ============================================
-- NOMBRE INSTITUCIONAL
-- ============================================
-- El nombre correcto es "Asociación Internacional de Fisicoculturismo Natural".
-- Este script reemplaza las menciones genéricas a "federación" que quedaron
-- en el contenido académico. Es idempotente.

UPDATE lecciones
SET contenido_json = jsonb_set(
  contenido_json,
  '{contenido}',
  to_jsonb(
    replace(
      replace(
        contenido_json->>'contenido',
        'reglas de la federación',
        'reglas de la asociación'
      ),
      'derivar a federación',
      'derivar a la asociación'
    )
  )
)
WHERE contenido_json->>'contenido' ILIKE '%federaci%';

UPDATE temas
SET titulo = replace(titulo, 'WADA y federaciones', 'WADA y asociaciones')
WHERE titulo ILIKE '%federaci%';

UPDATE temas
SET descripcion = replace(descripcion, 'reglas federación', 'reglas de la asociación')
WHERE descripcion ILIKE '%federaci%';
