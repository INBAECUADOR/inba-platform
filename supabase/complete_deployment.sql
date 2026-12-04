-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================
-- USUARIOS Y AUTENTICACIÓN
-- ============================================

CREATE TABLE profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL,
  full_name TEXT,
  avatar_url TEXT,
  phone TEXT,
  dni TEXT,
  birth_date DATE,
  address TEXT,
  emergency_contact TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  deleted_at TIMESTAMPTZ
);

CREATE TABLE roles (
  id SMALLSERIAL PRIMARY KEY,
  name TEXT UNIQUE NOT NULL,
  description TEXT
);

INSERT INTO roles (name, description) VALUES
  ('admin_general', 'Acceso total al sistema, gestión de usuarios, roles, configuración global'),
  ('admin_academico', 'Gestión académica: cursos, módulos, evaluaciones, docentes, matrículas'),
  ('docente', 'Gestión de sus cursos asignados: evaluaciones, calificaciones, prácticas'),
  ('estudiante', 'Acceso a sus cursos, evaluaciones, calificaciones, certificados'),
  ('afiliado', 'Gestión de su afiliación, beneficios, renovaciones');

CREATE TABLE user_roles (
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  role_id SMALLINT NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
  assigned_by UUID REFERENCES profiles(id),
  assigned_at TIMESTAMPTZ DEFAULT NOW(),
  PRIMARY KEY (user_id, role_id)
);

-- ============================================
-- HELPERS DE AUTORIZACION
-- ============================================
-- IMPORTANTE: estas funciones son SECURITY DEFINER para que puedan leer
-- user_roles sin disparar su propia politica RLS. Sin esto, cualquier
-- politica que consulte user_roles provoca:
--   ERROR: infinite recursion detected in policy for relation "user_roles"

CREATE OR REPLACE FUNCTION is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM user_roles ur
    JOIN roles r ON r.id = ur.role_id
    WHERE ur.user_id = auth.uid()
      AND r.name IN ('admin_general', 'admin_academico')
  )
$$;

CREATE OR REPLACE FUNCTION is_staff()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM user_roles ur
    JOIN roles r ON r.id = ur.role_id
    WHERE ur.user_id = auth.uid()
      AND r.name IN ('admin_general', 'admin_academico', 'docente')
  )
$$;

-- ============================================
-- AFILIACIONES
-- ============================================

CREATE TABLE afiliacion_tipos (
  id SMALLSERIAL PRIMARY KEY,
  nombre TEXT NOT NULL,
  descripcion TEXT,
  requisitos_json JSONB,
  duracion_meses SMALLINT DEFAULT 12,
  costo_referencial NUMERIC(10,2),
  activo BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE afiliacion_solicitudes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  tipo_id SMALLINT NOT NULL REFERENCES afiliacion_tipos(id),
  estado TEXT NOT NULL DEFAULT 'pendiente' CHECK (estado IN ('pendiente', 'aprobada', 'rechazada', 'vencida')),
  documentos_json JSONB,
  observaciones_admin TEXT,
  revisado_por UUID REFERENCES profiles(id),
  revisado_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE afiliaciones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  tipo_id SMALLINT NOT NULL REFERENCES afiliacion_tipos(id),
  estado TEXT NOT NULL DEFAULT 'activa' CHECK (estado IN ('activa', 'suspendida', 'vencida', 'cancelada')),
  fecha_inicio DATE NOT NULL DEFAULT CURRENT_DATE,
  fecha_fin DATE,
  numero_afiliado TEXT UNIQUE NOT NULL,
  renovaciones_json JSONB DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- CATÁLOGO ACADÉMICO
-- ============================================

CREATE TABLE cursos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  codigo TEXT UNIQUE NOT NULL,
  nombre TEXT NOT NULL,
  descripcion TEXT NOT NULL,
  objetivos TEXT NOT NULL,
  requisitos TEXT,
  duracion_horas INTEGER NOT NULL,
  modalidad TEXT NOT NULL CHECK (modalidad IN ('virtual', 'hibrido', 'presencial')),
  estado TEXT NOT NULL DEFAULT 'borrador' CHECK (estado IN ('borrador', 'publicado', 'archivado')),
  version INTEGER DEFAULT 1,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  published_at TIMESTAMPTZ
);

CREATE TABLE modulos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  curso_id UUID NOT NULL REFERENCES cursos(id) ON DELETE CASCADE,
  orden SMALLINT NOT NULL,
  nombre TEXT NOT NULL,
  descripcion TEXT,
  objetivos TEXT,
  duracion_horas INTEGER,
  es_obligatorio BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (curso_id, orden)
);

CREATE TABLE temas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  modulo_id UUID NOT NULL REFERENCES modulos(id) ON DELETE CASCADE,
  orden SMALLINT NOT NULL,
  titulo TEXT NOT NULL,
  descripcion TEXT,
  objetivos TEXT,
  duracion_minutos INTEGER,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (modulo_id, orden)
);

CREATE TABLE lecciones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tema_id UUID NOT NULL REFERENCES temas(id) ON DELETE CASCADE,
  orden SMALLINT NOT NULL,
  titulo TEXT NOT NULL,
  descripcion TEXT,
  tipo TEXT NOT NULL CHECK (tipo IN ('video', 'texto', 'pdf', 'embed')),
  contenido_json JSONB,
  video_url TEXT,
  video_provider TEXT,
  duracion_minutos INTEGER,
  es_obligatoria BOOLEAN DEFAULT TRUE,
  prerequisito_leccion_id UUID REFERENCES lecciones(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (tema_id, orden)
);

CREATE TABLE recursos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  leccion_id UUID NOT NULL REFERENCES lecciones(id) ON DELETE CASCADE,
  tipo TEXT NOT NULL CHECK (tipo IN ('pdf', 'enlace', 'documento', 'imagen')),
  titulo TEXT NOT NULL,
  url TEXT NOT NULL,
  orden SMALLINT DEFAULT 0,
  es_descargable BOOLEAN DEFAULT TRUE,
  tamano_bytes BIGINT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- MATRÍCULAS Y PROGRESO
-- ============================================

CREATE TABLE matriculas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  curso_id UUID NOT NULL REFERENCES cursos(id) ON DELETE CASCADE,
  estado TEXT NOT NULL DEFAULT 'pendiente' CHECK (estado IN ('pendiente', 'activa', 'completada', 'abandonada', 'cancelada')),
  fecha_inicio DATE,
  fecha_fin_estimada DATE,
  fecha_completada DATE,
  aprobado_por UUID REFERENCES profiles(id),
  aprobado_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE UNIQUE INDEX unique_active_enrollment ON matriculas (user_id, curso_id) WHERE estado IN ('pendiente', 'activa');

CREATE TABLE progreso_lecciones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  matricula_id UUID NOT NULL REFERENCES matriculas(id) ON DELETE CASCADE,
  leccion_id UUID NOT NULL REFERENCES lecciones(id) ON DELETE CASCADE,
  estado TEXT NOT NULL DEFAULT 'no_iniciada' CHECK (estado IN ('no_iniciada', 'en_progreso', 'completada')),
  tiempo_visto_segundos INTEGER DEFAULT 0,
  completada_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (matricula_id, leccion_id)
);

-- ============================================
-- EVALUACIONES
-- ============================================

CREATE TABLE evaluaciones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  curso_id UUID NOT NULL REFERENCES cursos(id) ON DELETE CASCADE,
  modulo_id UUID REFERENCES modulos(id) ON DELETE SET NULL,
  titulo TEXT NOT NULL,
  descripcion TEXT,
  tipo TEXT NOT NULL CHECK (tipo IN ('cuestionario', 'tarea', 'practica', 'examen_final')),
  ponderacion SMALLINT NOT NULL DEFAULT 0 CHECK (ponderacion BETWEEN 0 AND 100),
  tiempo_limite_minutos INTEGER,
  intentos_permitidos SMALLINT DEFAULT 1,
  orden_aleatorio BOOLEAN DEFAULT FALSE,
  mostrar_respuestas_despues BOOLEAN DEFAULT FALSE,
  fecha_inicio TIMESTAMPTZ,
  fecha_fin TIMESTAMPTZ,
  criterio_aprobacion_json JSONB,
  estado TEXT NOT NULL DEFAULT 'borrador' CHECK (estado IN ('borrador', 'publicado', 'cerrado')),
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE preguntas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  evaluacion_id UUID NOT NULL REFERENCES evaluaciones(id) ON DELETE CASCADE,
  enunciado TEXT NOT NULL,
  tipo TEXT NOT NULL CHECK (tipo IN ('opcion_multiple', 'verdadero_falso', 'respuesta_corta', 'archivo')),
  puntaje SMALLINT NOT NULL DEFAULT 1,
  orden SMALLINT DEFAULT 0,
  explicacion TEXT,
  tags TEXT[],
  dificultad TEXT CHECK (dificultad IN ('facil', 'medio', 'dificil')),
  modulo_id UUID REFERENCES modulos(id),
  tema_id UUID REFERENCES temas(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE opciones_respuesta (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  pregunta_id UUID NOT NULL REFERENCES preguntas(id) ON DELETE CASCADE,
  texto TEXT NOT NULL,
  es_correcta BOOLEAN NOT NULL DEFAULT FALSE,
  orden SMALLINT DEFAULT 0
);

CREATE TABLE intentos_evaluacion (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  evaluacion_id UUID NOT NULL REFERENCES evaluaciones(id) ON DELETE CASCADE,
  matricula_id UUID NOT NULL REFERENCES matriculas(id) ON DELETE CASCADE,
  numero_intento SMALLINT NOT NULL,
  estado TEXT NOT NULL DEFAULT 'en_curso' CHECK (estado IN ('en_curso', 'entregado', 'calificado')),
  iniciado_at TIMESTAMPTZ DEFAULT NOW(),
  entregado_at TIMESTAMPTZ,
  calificado_at TIMESTAMPTZ,
  calificado_por UUID REFERENCES profiles(id),
  nota_final NUMERIC(5,2),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE respuestas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  intento_id UUID NOT NULL REFERENCES intentos_evaluacion(id) ON DELETE CASCADE,
  pregunta_id UUID NOT NULL REFERENCES preguntas(id) ON DELETE CASCADE,
  respuesta_json JSONB,
  puntaje_obtenido NUMERIC(5,2),
  calificado_por UUID REFERENCES profiles(id),
  calificado_at TIMESTAMPTZ,
  observaciones_docente TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE rubricas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  evaluacion_id UUID NOT NULL REFERENCES evaluaciones(id) ON DELETE CASCADE,
  nombre TEXT NOT NULL,
  descripcion TEXT,
  criterios JSONB NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- PRÁCTICAS PRESENCIALES
-- ============================================

CREATE TABLE practicas_sesiones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  curso_id UUID NOT NULL REFERENCES cursos(id) ON DELETE CASCADE,
  modulo_id UUID REFERENCES modulos(id) ON DELETE SET NULL,
  titulo TEXT NOT NULL,
  descripcion TEXT,
  fecha_inicio TIMESTAMPTZ NOT NULL,
  fecha_fin TIMESTAMPTZ NOT NULL,
  sede TEXT NOT NULL,
  direccion TEXT,
  coordenadas_json JSONB,
  docente_id UUID REFERENCES profiles(id) ON DELETE SET NULL,
  cupo_maximo INTEGER,
  materiales_json JSONB,
  instrucciones TEXT,
  estado TEXT NOT NULL DEFAULT 'programada' CHECK (estado IN ('programada', 'en_curso', 'finalizada', 'cancelada')),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE practicas_inscripciones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sesion_id UUID NOT NULL REFERENCES practicas_sesiones(id) ON DELETE CASCADE,
  matricula_id UUID NOT NULL REFERENCES matriculas(id) ON DELETE CASCADE,
  estado TEXT NOT NULL DEFAULT 'inscrito' CHECK (estado IN ('inscrito', 'asistio', 'falto', 'justificado')),
  confirmado_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (sesion_id, matricula_id)
);

CREATE TABLE asistencias (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sesion_id UUID NOT NULL REFERENCES practicas_sesiones(id) ON DELETE CASCADE,
  matricula_id UUID NOT NULL REFERENCES matriculas(id) ON DELETE CASCADE,
  registrada_por UUID REFERENCES profiles(id),
  hora_entrada TIMESTAMPTZ,
  hora_salida TIMESTAMPTZ,
  observaciones TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (sesion_id, matricula_id)
);

CREATE TABLE calificaciones_practica (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  evaluacion_id UUID NOT NULL REFERENCES evaluaciones(id) ON DELETE CASCADE,
  matricula_id UUID NOT NULL REFERENCES matriculas(id) ON DELETE CASCADE,
  docente_id UUID NOT NULL REFERENCES profiles(id),
  rubrica_id UUID REFERENCES rubricas(id),
  puntuaciones_json JSONB,
  nota_final NUMERIC(5,2),
  observaciones TEXT,
  creado_at TIMESTAMPTZ DEFAULT NOW(),
  actualizado_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (evaluacion_id, matricula_id)
);

-- ============================================
-- CERTIFICADOS
-- ============================================

CREATE TABLE certificados (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  uuid_publico UUID NOT NULL DEFAULT gen_random_uuid() UNIQUE,
  matricula_id UUID NOT NULL REFERENCES matriculas(id) ON DELETE CASCADE,
  curso_id UUID NOT NULL REFERENCES cursos(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  numero_serie TEXT UNIQUE NOT NULL,
  fecha_emision DATE NOT NULL DEFAULT CURRENT_DATE,
  autoridad_emite_id UUID NOT NULL REFERENCES profiles(id),
  autoridad_nombre TEXT NOT NULL,
  autoridad_cargo TEXT NOT NULL,
  pdf_url TEXT,
  qr_code_url TEXT,
  estado TEXT NOT NULL DEFAULT 'vigente' CHECK (estado IN ('vigente', 'anulado', 'revocado')),
  motivo_anulacion TEXT,
  anulado_por UUID REFERENCES profiles(id),
  anulado_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE UNIQUE INDEX unique_vigente_certificado ON certificados (matricula_id) WHERE estado = 'vigente';

CREATE TABLE certificado_config (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  curso_id UUID NOT NULL REFERENCES cursos(id) ON DELETE CASCADE UNIQUE,
  requiere_todos_modulos BOOLEAN DEFAULT TRUE,
  requiere_examen_final BOOLEAN DEFAULT TRUE,
  requiere_practicas BOOLEAN DEFAULT FALSE,
  nota_minima_modulos SMALLINT DEFAULT 70 CHECK (nota_minima_modulos BETWEEN 0 AND 100),
  nota_minima_final SMALLINT DEFAULT 70 CHECK (nota_minima_final BETWEEN 0 AND 100),
  plantilla_pdf TEXT,
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- EVENTOS DEPORTIVOS
-- ============================================

CREATE TABLE eventos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  titulo TEXT NOT NULL,
  descripcion TEXT,
  fecha_inicio TIMESTAMPTZ NOT NULL,
  fecha_fin TIMESTAMPTZ NOT NULL,
  sede TEXT NOT NULL,
  direccion TEXT,
  categorias_json JSONB,
  reglamento_url TEXT,
  estado TEXT NOT NULL DEFAULT 'borrador' CHECK (estado IN ('borrador', 'publicado', 'finalizado', 'cancelado')),
  requiere_inscripcion BOOLEAN DEFAULT FALSE,
  cupo_maximo INTEGER,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE evento_inscripciones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  evento_id UUID NOT NULL REFERENCES eventos(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  categoria TEXT,
  estado TEXT NOT NULL DEFAULT 'pendiente' CHECK (estado IN ('pendiente', 'confirmada', 'cancelada')),
  documentos_json JSONB,
  pago_referencia TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (evento_id, user_id)
);

CREATE TABLE evento_resultados (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  evento_id UUID NOT NULL REFERENCES eventos(id) ON DELETE CASCADE,
  categoria TEXT NOT NULL,
  posicion SMALLINT NOT NULL,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  puntaje NUMERIC(6,2),
  observaciones TEXT,
  publicado BOOLEAN DEFAULT FALSE,
  publicado_por UUID REFERENCES profiles(id),
  publicado_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- CMS INSTITUCIONAL
-- ============================================

CREATE TABLE paginas_contenido (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT UNIQUE NOT NULL,
  titulo TEXT NOT NULL,
  contenido_json JSONB NOT NULL,
  seo_json JSONB,
  estado TEXT NOT NULL DEFAULT 'borrador' CHECK (estado IN ('borrador', 'publicado', 'archivado')),
  version INTEGER DEFAULT 1,
  created_by UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  published_at TIMESTAMPTZ
);

CREATE TABLE noticias (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  titulo TEXT NOT NULL,
  resumen TEXT,
  contenido_json JSONB,
  imagen_url TEXT,
  autor_id UUID REFERENCES profiles(id),
  estado TEXT NOT NULL DEFAULT 'borrador' CHECK (estado IN ('borrador', 'publicado', 'archivado')),
  published_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE documentos_institucionales (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  titulo TEXT NOT NULL,
  descripcion TEXT,
  archivo_url TEXT NOT NULL,
  categoria TEXT,
  version TEXT,
  vigente_desde DATE,
  vigente_hasta DATE,
  creado_por UUID REFERENCES profiles(id),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- AUDITORÍA Y NOTIFICACIONES
-- ============================================

CREATE TABLE audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES profiles(id),
  accion TEXT NOT NULL,
  entidad TEXT NOT NULL,
  entidad_id UUID,
  datos_anteriores_json JSONB,
  datos_nuevos_json JSONB,
  ip INET,
  user_agent TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_audit_logs_entidad ON audit_logs(entidad, entidad_id);
CREATE INDEX idx_audit_logs_user ON audit_logs(user_id, created_at DESC);

CREATE TABLE notificaciones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  tipo TEXT NOT NULL,
  titulo TEXT NOT NULL,
  mensaje TEXT NOT NULL,
  datos_json JSONB,
  leida BOOLEAN DEFAULT FALSE,
  leida_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- CONFIGURACIÓN INSTITUCIONAL
-- ============================================

CREATE TABLE configuracion_institucional (
  clave TEXT PRIMARY KEY,
  valor JSONB NOT NULL,
  descripcion TEXT,
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  updated_by UUID REFERENCES profiles(id)
);

-- ============================================
-- RLS POLICIES
-- ============================================

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE cursos ENABLE ROW LEVEL SECURITY;
ALTER TABLE modulos ENABLE ROW LEVEL SECURITY;
ALTER TABLE temas ENABLE ROW LEVEL SECURITY;
ALTER TABLE lecciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE recursos ENABLE ROW LEVEL SECURITY;
ALTER TABLE matriculas ENABLE ROW LEVEL SECURITY;
ALTER TABLE progreso_lecciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE evaluaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE preguntas ENABLE ROW LEVEL SECURITY;
ALTER TABLE opciones_respuesta ENABLE ROW LEVEL SECURITY;
ALTER TABLE intentos_evaluacion ENABLE ROW LEVEL SECURITY;
ALTER TABLE respuestas ENABLE ROW LEVEL SECURITY;
ALTER TABLE rubricas ENABLE ROW LEVEL SECURITY;
ALTER TABLE practicas_sesiones ENABLE ROW LEVEL SECURITY;
ALTER TABLE practicas_inscripciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE asistencias ENABLE ROW LEVEL SECURITY;
ALTER TABLE calificaciones_practica ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificados ENABLE ROW LEVEL SECURITY;
ALTER TABLE certificado_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE afiliacion_tipos ENABLE ROW LEVEL SECURITY;
ALTER TABLE afiliacion_solicitudes ENABLE ROW LEVEL SECURITY;
ALTER TABLE afiliaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE eventos ENABLE ROW LEVEL SECURITY;
ALTER TABLE evento_inscripciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE evento_resultados ENABLE ROW LEVEL SECURITY;
ALTER TABLE paginas_contenido ENABLE ROW LEVEL SECURITY;
ALTER TABLE noticias ENABLE ROW LEVEL SECURITY;
ALTER TABLE documentos_institucionales ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE notificaciones ENABLE ROW LEVEL SECURITY;
ALTER TABLE configuracion_institucional ENABLE ROW LEVEL SECURITY;

-- Profiles: usuario ve su perfil, admins ven todos
CREATE POLICY "Users view own profile" ON profiles
  FOR SELECT USING (auth.uid() = id OR EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

CREATE POLICY "Users update own profile" ON profiles
  FOR UPDATE USING (auth.uid() = id);

-- User roles: cada usuario ve los suyos; los admins gestionan todos.
-- Se usa is_admin() (SECURITY DEFINER) para evitar recursion infinita de RLS.
CREATE POLICY "Users view own roles" ON user_roles
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Admins manage user_roles" ON user_roles
  FOR ALL USING (is_admin()) WITH CHECK (is_admin());

-- Cursos: públicos ven publicados, admins/académicos gestionan, docentes ven asignados
CREATE POLICY "Public view published courses" ON cursos
  FOR SELECT USING (estado = 'publicado');

CREATE POLICY "Admins manage courses" ON cursos
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

CREATE POLICY "Docentes view assigned courses" ON cursos
  FOR SELECT USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name = 'docente'
  ));

-- Matrículas: estudiante ve las suyas, docente ve de sus cursos, admins ven todas
CREATE POLICY "Users view own enrollments" ON matriculas
  FOR SELECT USING (
    user_id = auth.uid() OR
    EXISTS (
      SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
      WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
    ) OR
    EXISTS (
      SELECT 1 FROM cursos c
      WHERE c.id = matriculas.curso_id
      AND EXISTS (
        SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
        WHERE ur.user_id = auth.uid() AND r.name = 'docente'
      )
    )
  );

CREATE POLICY "Students self-enroll" ON matriculas
  FOR INSERT WITH CHECK (user_id = auth.uid());

CREATE POLICY "Admins manage enrollments" ON matriculas
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

-- Evaluaciones: estudiantes ven publicadas de sus cursos
CREATE POLICY "Students view published evaluations" ON evaluaciones
  FOR SELECT USING (
    estado = 'publicado' AND
    EXISTS (
      SELECT 1 FROM matriculas m
      WHERE m.curso_id = evaluaciones.curso_id
      AND m.user_id = auth.uid()
      AND m.estado = 'activa'
    )
  );

CREATE POLICY "Admins/Academicos manage evaluations" ON evaluaciones
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

CREATE POLICY "Docentes manage their evaluations" ON evaluaciones
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name = 'docente'
  ));

-- Intentos de evaluación: estudiante ve los suyos, docente de sus cursos, admins todos
CREATE POLICY "Users view own attempts" ON intentos_evaluacion
  FOR SELECT USING (
    matricula_id IN (SELECT id FROM matriculas WHERE user_id = auth.uid()) OR
    EXISTS (
      SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
      WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
    ) OR
    EXISTS (
      SELECT 1 FROM matriculas m
      WHERE m.id = intentos_evaluacion.matricula_id
      AND EXISTS (
        SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
        WHERE ur.user_id = auth.uid() AND r.name = 'docente'
      )
    )
  );

-- Respuestas: similar a intentos
CREATE POLICY "Users view own answers" ON respuestas
  FOR SELECT USING (
    intento_id IN (
      SELECT id FROM intentos_evaluacion
      WHERE matricula_id IN (SELECT id FROM matriculas WHERE user_id = auth.uid())
    ) OR
    EXISTS (
      SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
      WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
    )
  );

-- Certificados: la verificacion publica NO expone la tabla completa.
-- Se resuelve con verificar_certificado(uuid), que devuelve solo los campos
-- necesarios para la pagina de verificacion (SECURITY DEFINER).
CREATE OR REPLACE FUNCTION verificar_certificado(p_uuid uuid)
RETURNS TABLE (
  numero_serie text,
  fecha_emision date,
  estado text,
  curso_nombre text,
  alumno_nombre text,
  alumno_dni text,
  autoridad_nombre text,
  autoridad_cargo text
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT c.numero_serie, c.fecha_emision, c.estado,
         cu.nombre, p.full_name, p.dni,
         c.autoridad_nombre, c.autoridad_cargo
  FROM certificados c
  JOIN cursos cu ON cu.id = c.curso_id
  JOIN profiles p ON p.id = c.user_id
  WHERE c.uuid_publico = p_uuid
$$;

GRANT EXECUTE ON FUNCTION verificar_certificado(uuid) TO anon, authenticated;

CREATE POLICY "Users view own certificates" ON certificados
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Admins manage certificates" ON certificados
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

-- Afiliaciones
CREATE POLICY "Users view own affiliations" ON afiliaciones
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Admins manage affiliations" ON afiliaciones
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

-- Configuración institucional: solo admins
CREATE POLICY "Admins manage config" ON configuracion_institucional
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name = 'admin_general'
  ));

-- CMS: público ve publicado, admins gestionan
CREATE POLICY "Public view published content" ON paginas_contenido
  FOR SELECT USING (estado = 'publicado');

CREATE POLICY "Admins manage content" ON paginas_contenido
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

-- Noticias: público ve publicadas, admins gestionan
CREATE POLICY "Public view published news" ON noticias
  FOR SELECT USING (estado = 'publicado');

CREATE POLICY "Admins manage news" ON noticias
  FOR ALL USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

-- Auditoría: solo admins
CREATE POLICY "Admins view audit" ON audit_logs
  FOR SELECT USING (EXISTS (
    SELECT 1 FROM user_roles ur JOIN roles r ON ur.role_id = r.id
    WHERE ur.user_id = auth.uid() AND r.name IN ('admin_general', 'admin_academico')
  ));

-- Notificaciones: usuario ve las suyas
CREATE POLICY "Users view own notifications" ON notificaciones
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Users update own notifications" ON notificaciones
  FOR UPDATE USING (user_id = auth.uid());

-- Triggers para updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_cursos_updated_at BEFORE UPDATE ON cursos FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_modulos_updated_at BEFORE UPDATE ON modulos FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_temas_updated_at BEFORE UPDATE ON temas FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_lecciones_updated_at BEFORE UPDATE ON lecciones FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_recursos_updated_at BEFORE UPDATE ON recursos FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_matriculas_updated_at BEFORE UPDATE ON matriculas FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_evaluaciones_updated_at BEFORE UPDATE ON evaluaciones FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_lecciones_updated_at_2 BEFORE UPDATE ON lecciones FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_recursos_updated_at_2 BEFORE UPDATE ON recursos FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_evaluaciones_updated_at_2 BEFORE UPDATE ON evaluaciones FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_practicas_sesiones_updated_at BEFORE UPDATE ON practicas_sesiones FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_certificados_updated_at BEFORE UPDATE ON certificados FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_eventos_updated_at BEFORE UPDATE ON eventos FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_paginas_contenido_updated_at BEFORE UPDATE ON paginas_contenido FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_noticias_updated_at BEFORE UPDATE ON noticias FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_configuracion_updated_at BEFORE UPDATE ON configuracion_institucional FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Trigger para auditoría automática
CREATE OR REPLACE FUNCTION audit_trigger_function()
RETURNS TRIGGER
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO audit_logs (user_id, accion, entidad, entidad_id, datos_nuevos_json)
    VALUES (auth.uid(), 'INSERT', TG_TABLE_NAME, NEW.id, to_jsonb(NEW));
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    INSERT INTO audit_logs (user_id, accion, entidad, entidad_id, datos_anteriores_json, datos_nuevos_json)
    VALUES (auth.uid(), 'UPDATE', TG_TABLE_NAME, NEW.id, to_jsonb(OLD), to_jsonb(NEW));
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    INSERT INTO audit_logs (user_id, accion, entidad, entidad_id, datos_anteriores_json)
    VALUES (auth.uid(), 'DELETE', TG_TABLE_NAME, OLD.id, to_jsonb(OLD));
    RETURN OLD;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Aplicar triggers de auditoría a tablas críticas
CREATE TRIGGER audit_cursos AFTER INSERT OR UPDATE OR DELETE ON cursos FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_modulos AFTER INSERT OR UPDATE OR DELETE ON modulos FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_lecciones AFTER INSERT OR UPDATE OR DELETE ON lecciones FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_evaluaciones AFTER INSERT OR UPDATE OR DELETE ON evaluaciones FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_matriculas AFTER INSERT OR UPDATE OR DELETE ON matriculas FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_intentos_evaluacion AFTER INSERT OR UPDATE OR DELETE ON intentos_evaluacion FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_certificados AFTER INSERT OR UPDATE OR DELETE ON certificados FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_afiliaciones AFTER INSERT OR UPDATE OR DELETE ON afiliaciones FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_paginas_contenido AFTER INSERT OR UPDATE OR DELETE ON paginas_contenido FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
CREATE TRIGGER audit_usuarios AFTER INSERT OR UPDATE OR DELETE ON profiles FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();
-- ============================================
-- CURSO PRINCIPAL: CERTIFICACIÓN ENTRENADORES INBA ECUADOR
-- ============================================

INSERT INTO cursos (codigo, nombre, descripcion, objetivos, requisitos, duracion_horas, modalidad, estado, version, created_by, published_at)
VALUES (
  'CERT-ENT-2026',
  'Certificación de Entrenadores de Culturismo Natural INBA Ecuador',
  'Programa integral de formación para entrenadores de culturismo natural basado en evidencia científica. 12 módulos que cubren anatomía, biomecánica, fisiología, programación, nutrición, evaluación, ética y prácticas supervisadas.',
  '["Comprender los fundamentos científicos del culturismo natural", "Dominar anatomía funcional, biomecánica y fisiología aplicada al entrenamiento", "Diseñar programas de hipertrofia y fuerza basados en evidencia", "Evaluar atletas y diseñar planes individualizados", "Aplicar principios nutricionales dentro del alcance profesional", "Promover la ética deportiva y el cumplimiento antidopaje", "Desarrollar competencias de comunicación, ética y gestión profesional"]',
  '["Ser mayor de 18 años", "Tener conocimientos básicos de entrenamiento (recomendado)", "Compromiso con el culturismo natural y el juego limpio", "Disponibilidad para clases híbridas y prácticas presenciales"]',
  72,
  'hibrido',
  'publicado',
  1,
  (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1),
  NOW()
) ON CONFLICT (codigo) DO UPDATE SET
  nombre = EXCLUDED.nombre,
  descripcion = EXCLUDED.descripcion,
  objetivos = EXCLUDED.objetivos,
  requisitos = EXCLUDED.requisitos,
  duracion_horas = EXCLUDED.duracion_horas,
  modalidad = EXCLUDED.modalidad,
  estado = EXCLUDED.estado,
  version = EXCLUDED.version,
  updated_at = NOW();

-- Obtener ID del curso para usar en módulos
DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  -- ============================================
  -- MÓDULO 1: INDUCCIÓN Y FUNDAMENTOS DEL CULTURISMO NATURAL
  -- ============================================
  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 1, 'Inducción y fundamentos del culturismo natural',
    'Comprender qué es el culturismo natural, cuáles son sus principios y qué responsabilidades asume un entrenador.',
    '["Definir culturismo natural y diferenciarlo de otras preparaciones", "Explicar los principios básicos del entrenamiento", "Identificar el rol y límites del entrenador"]', 6, TRUE)
  RETURNING id INTO v_modulo_id;

  -- Temas Módulo 1
  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, '¿Qué es el culturismo natural?',
    'Definición, criterios de juicio y diferencia con preparación estética.',
    '["Definir culturismo natural", "Explicar criterios de juicio", "Diferenciar natural vs asistido"]', 90),
  (v_modulo_id, 2, 'Principios del entrenamiento',
    'Sobrecarga progresiva, especificidad, individualización, consistencia, recuperación, adherencia.',
    '["Explicar cada principio", "Aplicar a casos prácticos"]', 90),
  (v_modulo_id, 3, 'El papel del entrenador',
    'Evaluar, planificar, enseñar, adaptar. Límites: no diagnosticar, no prescribir medicamentos.',
    '["Definir rol del entrenador", "Identificar límites profesionales"]', 60);

  -- Lecciones Módulo 1
  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, '¿Qué es el culturismo natural?',
    'Definición, criterios de juicio (muscularidad, proporción, simetría, definición), diferencia con preparación estética. La condición natural se define por reglas y controles, no por apariencia.',
    'texto', jsonb_build_object(
      'contenido', 'El culturismo es una disciplina deportiva que busca desarrollar la musculatura y presentar el físico mediante criterios como muscularidad, proporción, simetría, condición física y presentación escénica, según la categoría y el reglamento de cada competición.

El culturismo natural comparte estos objetivos, pero incorpora el compromiso con el deporte libre de sustancias prohibidas. La condición de atleta natural no se determina únicamente por su apariencia física: depende de los criterios de elegibilidad, controles y normas de la organización deportiva correspondiente.',
      'objetivos', '["Definir culturismo natural", "Identificar criterios de juicio", "Diferenciar natural vs asistido"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = v_modulo_id AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Principios del entrenamiento',
    'Sobrecarga progresiva, especificidad, individualización, consistencia, recuperación, adherencia.',
    'texto', jsonb_build_object(
      'contenido', 'Principios fundamentales del entrenamiento:

1. **Sobrecarga progresiva**: aumentar gradualmente el estímulo mediante más repeticiones, carga, mejor ejecución o mayor trabajo tolerable.

2. **Especificidad**: el entrenamiento debe corresponder al objetivo. Desarrollar fuerza, ganar masa muscular y preparar una presentación escénica son objetivos relacionados, pero diferentes.

3. **Individualización**: la respuesta depende de experiencia, edad, técnica, recuperación, disponibilidad y características personales.

4. **Consistencia**: los resultados se construyen mediante meses de trabajo, no con sesiones aisladas.

5. **Recuperación**: el entrenamiento genera un estímulo; la adaptación requiere tiempo, alimentación y descanso.

6. **Adherencia**: un programa eficaz debe ser viable y sostenible para la persona.',
      'objetivos', '["Explicar cada principio", "Aplicar a casos prácticos"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = v_modulo_id AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'El papel del entrenador',
    'Evaluar, planificar, enseñar técnica, registrar resultados, adaptar. Límites: no diagnosticar, no prescribir medicamentos.',
    'texto', jsonb_build_object(
      'contenido', 'El entrenador evalúa, planifica, enseña técnica, registra resultados y adapta el proceso. No debe diagnosticar enfermedades, prescribir medicamentos ni sustituir a profesionales sanitarios.

Debe comunicar con claridad, respetar la privacidad del atleta, evitar promesas irreales y documentar sus decisiones.

**Actividad**: el estudiante explica con sus propias palabras qué diferencia al culturismo natural de una preparación enfocada exclusivamente en la apariencia.',
      'objetivos', '["Definir rol del entrenador", "Identificar límites profesionales"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = v_modulo_id AND t.orden = 3;

  -- Recursos Módulo 1
  INSERT INTO recursos (leccion_id, tipo, titulo, url, orden, es_descargable)
  SELECT l.id, 'pdf', 'Criterios de juicio INBA', '/recursos/criterios-juicio-inba.pdf', 1, TRUE
  FROM lecciones l JOIN temas t ON l.tema_id = t.id WHERE t.modulo_id = v_modulo_id AND l.orden = 1 LIMIT 1;

  INSERT INTO recursos (leccion_id, tipo, titulo, url, orden, es_descargable)
  SELECT l.id, 'pdf', 'Tabla principios vs mitos', '/recursos/principios-vs-mitos.pdf', 2, TRUE
  FROM lecciones l JOIN temas t ON l.tema_id = t.id WHERE t.modulo_id = v_modulo_id AND l.orden = 1 LIMIT 1;

  -- Autoevaluación Módulo 1
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  VALUES (v_curso_id, v_modulo_id, 'Autoevaluación Módulo 1: Fundamentos', 'Práctica sin calificar para repasar conceptos clave', 'cuestionario', 0, 20, 3, 'publicado')
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué significa sobrecarga progresiva?', 'respuesta_corta', 2, 1, 'Aumentar gradualmente el estímulo mediante más repeticiones, carga, mejor ejecución o mayor trabajo tolerable.'),
  (v_eval_id, '¿Por qué no todos los atletas deben seguir la misma rutina?', 'respuesta_corta', 2, 2, 'La planificación debe adaptarse al individuo: experiencia, edad, técnica, recuperación, disponibilidad.'),
  (v_eval_id, 'La apariencia física demuestra que una persona compite sin sustancias prohibidas. ¿Verdadero o Falso?', 'verdadero_falso', 1, 3, 'Falso. La apariencia no acredita el cumplimiento antidopaje; la condición natural se define por reglas y controles.');

END $$;
-- ============================================
-- MÓDULOS 2-4: ANATOMÍA, FISIOLOGÍA, BIOMECÁNICA
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  -- ============================================
  -- MÓDULO 2: ANATOMÍA APLICADA AL ENTRENAMIENTO
  -- ============================================
  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES ((SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026'), 2, 'Anatomía aplicada al entrenamiento',
    'Identificar las principales estructuras musculoesqueléticas y relacionarlas con los ejercicios de gimnasio.',
    '["Identificar estructuras musculoesqueléticas clave", "Relacionar músculos con ejercicios de gimnasio", "Comprender planos, ejes y movimientos articulares", "Diferenciar agonistas, antagonistas, sinergistas y estabilizadores"]', 8, TRUE)
  RETURNING id INTO v_modulo_id;

  -- Temas Módulo 2
  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Sistema musculoesquelético', 'Huesos, articulaciones, músculos, tendones, ligamentos y SN', '["Describir componentes del sistema musculoesquelético"]', 60),
  (v_modulo_id, 2, 'Principales grupos musculares', 'Pecho/espalda/hombros, piernas/glúteos, brazos', '["Identificar músculos principales y sus acciones"]', 120),
  (v_modulo_id, 3, 'Planos y ejes anatómicos', 'Sagital, frontal, transversal y sus ejes', '["Identificar planos y ejes", "Relacionar con movimientos"]', 60),
  (v_modulo_id, 4, 'La escápula', 'Movimientos escapulares y su relevancia en hombro', '["Describir movimientos escapulares", "Aplicar a ejercicios"]', 60),
  (v_modulo_id, 5, 'Agonistas, antagonistas y estabilizadores', 'Roles musculares en ejercicios básicos', '["Diferenciar roles musculares", "Aplicar a ejercicios básicos"]', 60);

  -- Lecciones Módulo 2
  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Sistema musculoesquelético',
    'Huesos, articulaciones, músculos, tendones, ligamentos y SN. Función de cada componente.',
    'texto', jsonb_build_object(
      'contenido', 'El sistema musculoesquelético está compuesto por huesos, articulaciones, músculos, tendones y otros tejidos conectivos.

Los huesos proporcionan soporte y puntos de inserción. Las articulaciones permiten movimiento. Los músculos producen fuerza y los tendones transmiten esa fuerza hacia los huesos.

El entrenador debe conocer la anatomía necesaria para seleccionar ejercicios, comprender movimientos y reconocer cuándo una molestia requiere evaluación profesional.',
      'objetivos', '["Describir componentes del sistema musculoesquelético"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 2) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Principales grupos musculares - Pecho, espalda, hombros',
    'Pectoral mayor, dorsal ancho, trapecio, romboides, deltoides: acciones y ejercicios.',
    'texto', jsonb_build_object(
      'contenido', 'Pecho, espalda y hombros:
- Pectoral mayor: participa en la aducción horizontal y movimientos de empuje.
- Dorsal ancho: contribuye a la extensión y aducción del hombro.
- Trapecio y romboides: intervienen en los movimientos y el control escapular.
- Deltoides: contribuye a la elevación del brazo en diferentes direcciones.',
      'objetivos', '["Identificar músculos y sus acciones"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 2) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 2, 'Principales grupos musculares - Piernas, glúteos, brazos',
    'Cuádriceps, isquiotibiales, glúteo mayor, gastrocnemio, sóleo, bíceps, tríceps, antebrazo.',
    'texto', jsonb_build_object(
      'contenido', 'Piernas y glúteos:
- Cuádriceps: extiende la rodilla.
- Isquiotibiales: flexionan la rodilla y participan en la extensión de cadera.
- Glúteo mayor: contribuye a la extensión de cadera.
- Gastrocnemio y sóleo: participan en la flexión plantar del tobillo.

Brazos:
- Bíceps braquial: flexiona el codo y participa en la supinación del antebrazo.
- Tríceps braquial: extiende el codo.
- Músculos del antebrazo: intervienen en el agarre y los movimientos de muñeca y dedos.',
      'objetivos', '["Identificar músculos y sus acciones"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 2) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Planos y ejes anatómicos',
    'Plano sagital (flexión/extensión), frontal (abducción/aducción), transversal (rotaciones).',
    'texto', jsonb_build_object(
      'contenido', 'Planos y ejes anatómicos:
- Plano sagital: divide el cuerpo en derecha e izquierda. Se relaciona con movimientos como flexión y extensión.
- Plano frontal: divide el cuerpo en anterior y posterior. Se relaciona con abducción y aducción.
- Plano transversal: divide el cuerpo en superior e inferior. Se relaciona con rotaciones.

Los ejes son líneas imaginarias alrededor de las cuales se produce el movimiento. En términos generales, el movimiento en el plano sagital ocurre alrededor de un eje mediolateral; en el frontal, alrededor de uno anteroposterior; y en el transversal, alrededor de uno longitudinal.',
      'objetivos', '["Identificar planos y ejes", "Relacionar con movimientos"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 2) AND t.orden = 3;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'La escápula y sus movimientos',
    'Elevación/depresión, protracción/retracción, rotación superior/inferior. Relevancia en hombro.',
    'texto', jsonb_build_object(
      'contenido', 'La escápula se mueve sobre la caja torácica y participa en la función del hombro.

Sus movimientos principales son:
- Elevación y depresión.
- Protracción y retracción.
- Rotación superior e inferior.

Estos movimientos son importantes en elevaciones de brazos, remos, empujes y ejercicios por encima de la cabeza. No se debe enseñar que la escápula permanece rígida en todos los ejercicios: su movimiento debe corresponder a la tarea y a la articulación implicada.',
      'objetivos', '["Describir movimientos escapulares", "Aplicar a ejercicios"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 2) AND t.orden = 4;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Agonistas, antagonistas y estabilizadores',
    'Roles musculares en curl, press, sentadilla, remo, elevación lateral.',
    'texto', jsonb_build_object(
      'contenido', 'El agonista contribuye de manera principal al movimiento; el antagonista produce una acción opuesta; los sinergistas ayudan a ejecutar la tarea y los estabilizadores controlan segmentos corporales.

Por ejemplo, en un curl de bíceps, los flexores del codo participan en el movimiento y otros músculos estabilizan el hombro y el tronco.

Práctica presencial: identificar los grupos musculares involucrados en sentadilla, press de banca, remo, curl de bíceps y elevación lateral.',
      'objetivos', '["Diferenciar roles musculares", "Aplicar a ejercicios básicos"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 2) AND t.orden = 5;

  -- Autoevaluación Módulo 2
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 2: Anatomía', 'Práctica sin calificar', 'cuestionario', 0, 25, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 2
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿En qué plano ocurre la flexión de codo en un curl?', 'opcion_multiple', 1, 1, 'El plano sagital divide el cuerpo en derecha-izquierda y los movimientos son flexión/extensión.'),
  (v_eval_id, 'El braquial es un supinador potente del antebrazo.', 'verdadero_falso', 1, 2, 'Falso. El braquial es flexor puro del codo; el bíceps supina.'),
  (v_eval_id, 'En un remo, ¿qué músculos realizan retracción escapular?', 'respuesta_corta', 2, 3, 'Romboides y trapecio medio/inferior realizan la retracción escapular.');

END $$;
-- ============================================
-- MÓDULOS 3-4: FISIOLOGÍA Y BIOMECÁNICA
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  -- ============================================
  -- MÓDULO 3: FISIOLOGÍA DEL EJERCICIO
  -- ============================================
  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 3, 'Fisiología del ejercicio',
    'Explicar cómo el organismo produce fuerza, utiliza energía y se adapta al entrenamiento.',
    '["Describir contracción muscular y unión neuromuscular", "Explicar los tres sistemas energéticos", "Comprender hipertrofia y mecanotransducción", "Diferenciar fatiga y recuperación"]', 8, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Contracción muscular', 'Unión neuromuscular, Ca²⁺, puentes cruzados, ATP', '["Describir secuencia de contracción"]', 90),
  (v_modulo_id, 2, 'Sistemas energéticos', 'Fosfágenos, glucólisis, oxidativo (simultáneos)', '["Explicar predominio según intensidad/duración"]', 90),
  (v_modulo_id, 3, 'Hipertrofia y mecanotransducción', 'mTORC1, tensión mecánica, síntesis vs degradación', '["Explicar mecanotransducción y mTORC1"]', 90),
  (v_modulo_id, 4, 'Fatiga y recuperación', 'Fatiga periférica/central, agujetas, fallo, recuperación', '["Diferenciar fatiga y recuperación"]', 60);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Contracción muscular',
    'Secuencia: neurona → acetilcolina → Ca²⁺ → puentes cruzados actina-miosina + ATP.',
    'texto', jsonb_build_object(
      'contenido', 'La contracción comienza con una señal del sistema nervioso que llega a la unión neuromuscular. La liberación de acetilcolina desencadena una señal eléctrica en la fibra muscular. Esta señal promueve la liberación de calcio, que permite la interacción entre actina y miosina.

La interacción de estas proteínas, utilizando energía procedente del ATP, produce fuerza muscular.

Una unidad motora es una neurona y las fibras que inerva; más unidades reclutadas, más fuerza.',
      'objetivos', '["Describir secuencia de contracción"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 3) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Sistemas energéticos',
    'Fosfágenos (esfuerzos <10s), glucólisis (10s-2min), oxidativo (prolongado). Funcionan simultáneamente.',
    'texto', jsonb_build_object(
      'contenido', 'El organismo utiliza diferentes vías para regenerar ATP:
- Sistema de fosfágenos: proporciona energía rápidamente para esfuerzos intensos y breves.
- Glucólisis: utiliza glucosa o glucógeno para regenerar ATP a través de varias reacciones.
- Metabolismo oxidativo: utiliza oxígeno y puede aprovechar carbohidratos y grasas, especialmente en esfuerzos prolongados y en la recuperación entre series.

Los tres sistemas actúan simultáneamente, aunque su contribución cambia según la intensidad, la duración y el descanso.',
      'objetivos', '["Explicar predominio según intensidad/duración"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 3) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Hipertrofia y mecanotransducción',
    'Vía mTORC1, tensión mecánica, síntesis vs degradación, picos hormonales no predicen hipertrofia.',
    'texto', jsonb_build_object(
      'contenido', 'La hipertrofia es el aumento del tamaño de las fibras musculares. El entrenamiento de fuerza genera estímulos mecánicos y respuestas celulares que, junto con la disponibilidad de nutrientes y la recuperación, pueden producir adaptación.

El estímulo mecánico se convierte en señales celulares (mecanotransducción), incluida la vía mTORC1.

La hipertrofia resulta del balance entre síntesis y degradación proteica y de la remodelación muscular.

Los cambios agudos de síntesis proteica en las primeras semanas no se corresponden bien con la hipertrofia posterior (Damas et al., 2015).

Hormonas: los picos agudos tras entrenar no predicen por sí solos la hipertrofia; es una cuestión con evidencia limitada.

Fatiga y recuperación: el entrenamiento genera fatiga; la adaptación ocurre con descanso adecuado.',
      'objetivos', '["Explicar mecanotransducción y mTORC1"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 3) AND t.orden = 3;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Fatiga y recuperación',
    'Fatiga periférica vs central, agujetas no son requisito, fallo no obligatorio.',
    'texto', jsonb_build_object(
      'contenido', 'La fatiga es una reducción temporal de la capacidad para producir fuerza o mantener el rendimiento. Puede estar relacionada con factores musculares, nerviosos, energéticos y psicológicos.

Las agujetas no son un requisito para crecer. Entrenar al fallo tampoco es obligatorio en todas las series. El entrenador debe observar el rendimiento, la técnica, la recuperación y la evolución del atleta.

Fatiga periférica = fallos distal a la placa motora (acumulación Pi, H⁺, ADP, depleción Ca²⁺). Fatiga central = reducción de la salida neural (frecuencia disparo, reclutamiento UMs altas).',
      'objetivos', '["Diferenciar fatiga y recuperación"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 3) AND t.orden = 4;

  -- Autoevaluación Módulo 3
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 3: Fisiología', 'Práctica sin calificar', 'cuestionario', 0, 25, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 3
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué ion es el disparador directo de la interacción actina-miosina?', 'opcion_multiple', 1, 1, 'Calcio (Ca²⁺)'),
  (v_eval_id, 'Los tres sistemas energéticos funcionan de forma simultánea con distinto predominio.', 'verdadero_falso', 1, 2, 'Verdadero. Cambia el predominio según intensidad/duración.'),
  (v_eval_id, '¿Por qué los picos agudos de testosterona post-entrenamiento no predicen hipertrofia?', 'respuesta_corta', 2, 3, 'Evidencia limitada; hipertrofia resulta de tensión mecánica → mecanotransducción → síntesis proteica neta sostenida + recuperación.');

END $$;
-- ============================================
-- MÓDULO 4: BIOMECÁNICA Y TÉCNICA
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 4, 'Biomecánica y técnica de los ejercicios',
    'Analizar los movimientos, enseñar técnica y ajustar ejercicios a las capacidades del atleta.',
    '["Calcular y aplicar torque en ejercicios", "Enseñar técnica de 5 ejercicios básicos", "Aplicar rango de movimiento según evidencia", "Identificar y corregir errores técnicos"]', 8, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Fuerza, resistencia y torque', 'Fuerza, torque = fuerza × brazo de momento, perfil de torque en curl', '["Calcular torque", "Explicar perfil de torque"]', 90),
  (v_modulo_id, 2, 'Técnica de los 5 ejercicios básicos', 'Sentadilla, PMR, press banca, remo, jalón', '["Enseñar técnica de 5 ejercicios"]', 120),
  (v_modulo_id, 3, 'Rango de movimiento', 'Evidencia ROM completo vs parcial, posición alargada', '["Aplicar ROM según evidencia"]', 60);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Torque y palancas en el ejercicio',
    'Torque = Fuerza × Brazo de momento. En curl, torque máx en antebrazo horizontal (90°).',
    'texto', jsonb_build_object(
      'contenido', 'La fuerza es una interacción capaz de modificar el movimiento o deformar un cuerpo. El torque es el efecto rotacional de una fuerza respecto a un eje articular.

Torque = Fuerza × Brazo de momento

El brazo de momento es la distancia perpendicular entre la línea de acción de la fuerza y el eje de rotación. Por eso, la dificultad de un ejercicio cambia a lo largo del recorrido.

En el curl con mancuerna, el torque externo es máximo cuando el antebrazo está horizontal (90° de flexión); al estar casi extendido o muy flexionado, el brazo de momento es pequeño.',
      'objetivos', '["Calcular torque", "Explicar perfil de torque"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 4) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Técnica: Sentadilla',
    'Apoyo pies, trayectoria, control tronco, rodillas, profundidad según proporciones.',
    'texto', jsonb_build_object(
      'contenido', 'Sentadilla: evaluar apoyo de los pies, trayectoria, control del tronco, movimiento de rodillas y profundidad tolerada. La técnica exacta depende de las proporciones corporales y del objetivo.',
      'objetivos', '["Enseñar técnica de sentadilla"]'
    ),
    TRUE, 30
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 4) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 2, 'Técnica: Peso muerto rumano',
    'Bisagra de cadera, barra cerca del cuerpo, control descenso, amplitud según control.',
    'texto', jsonb_build_object(
      'contenido', 'Peso muerto rumano: enseñar la bisagra de cadera, mantener la carga próxima al cuerpo y controlar el descenso. La amplitud debe permitir conservar el control y no debe forzarse a costa de la posición.',
      'objetivos', '["Enseñar técnica de PMR"]'
    ),
    TRUE, 30
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 4) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 3, 'Técnica: Press de banca',
    'Apoyo pies, estabilidad, agarre, trayectoria barra, control descenso, ancho agarre.',
    'texto', jsonb_build_object(
      'contenido', 'Press de banca: revisar apoyo de pies, estabilidad, agarre, trayectoria de la barra y control del descenso. El ancho del agarre y la posición del brazo deben adaptarse al atleta.',
      'objetivos', '["Enseñar técnica de press banca"]'
    ),
    TRUE, 30
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 4) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 4, 'Técnica: Remo y Jalón',
    'Remo: evitar impulso tronco, trayectoria codo. Jalón: controlar tronco, evitar tirones, movimiento escapular.',
    'texto', jsonb_build_object(
      'contenido', 'Remo: evitar que el movimiento se convierta involuntariamente en un impulso excesivo del tronco. La trayectoria del codo modifica el énfasis relativo sobre diferentes músculos.

Jalón al pecho: controlar el tronco, evitar tirones y permitir el movimiento escapular. No es necesario llevar la barra detrás de la cabeza para obtener un entrenamiento eficaz.',
      'objetivos', '["Enseñar técnica de remo y jalón"]'
    ),
    TRUE, 30
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 4) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Rango de movimiento: evidencia y aplicación',
    'Meta-análisis PMID 34170576: rangos amplios ≥ parciales. Posición alargada (stretch) es clave.',
    'texto', jsonb_build_object(
      'contenido', 'El rango de movimiento debe ser suficiente para entrenar el músculo objetivo con control y tolerancia. No existe una amplitud universalmente perfecta para todas las personas y todos los ejercicios.

Según el meta-análisis (PMID 34170576), rangos amplios suelen ser iguales o mejores que rangos parciales, según el ejercicio. La posición alargada (stretch) puede ser especialmente efectiva para la hipertrofia.

Se debe diferenciar entre una adaptación técnica intencional y una compensación causada por falta de control, carga excesiva o limitación de movilidad.',
      'objetivos', '["Aplicar ROM según evidencia"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 4) AND t.orden = 3;

  -- Autoevaluación Módulo 4
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 4: Biomecánica', 'Práctica sin calificar', 'cuestionario', 0, 25, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 4
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, 'En el curl con mancuerna, el torque externo es MÁXIMO cuando:', 'opcion_multiple', 1, 1, 'Con el antebrazo horizontal (90°) el brazo de momento de la carga es máximo.'),
  (v_eval_id, 'El rango de movimiento parcial en posición acortada es superior al completo.', 'verdadero_falso', 1, 2, 'Falso. Rangos amplios ≥ parciales; posición alargada (stretch) es clave.'),
  (v_eval_id, 'En press de banca, ¿cómo afecta el ancho de agarre al torque sobre el hombro?', 'respuesta_corta', 2, 3, 'Agarre ancho → mayor abducción → mayor brazo de momento → torque hombro ↑, tríceps ↓. Agarre estrecho → torque hombro ↓, tríceps ↑.');

END $$;
-- ============================================
-- MÓDULOS 5-6: HIPERTROFÍA, PROGRAMACIÓN
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  -- ============================================
  -- MÓDULO 5: HIPERTROFÍA, FUERZA Y VARIABLES
  -- ============================================
  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES ((SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026'), 5, 'Hipertrofia, fuerza y variables del entrenamiento',
    'Comprender cómo se manipulan las variables del entrenamiento para desarrollar masa muscular y fuerza.',
    '["Aplicar volumen semanal según Schoenfeld 2017", "Usar RIR/Proximidad al fallo según Refalo 2023", "Seleccionar rango de repeticiones según objetivo", "Diseñar progresión sin fallo obligatorio"]', 8, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Carga y repeticiones', 'Evidencia: 5-30 reps efectivas si esfuerzo suficiente. Cargas altas para fuerza máxima.', '["Seleccionar rango reps según objetivo"]', 60),
  (v_modulo_id, 2, 'Series y volumen', 'Schoenfeld 2017: 10-20 series/sem/grupo. Rendimientos decrecientes, respuesta individual.', '["Aplicar volumen con rendimientos decrecientes"]', 60),
  (v_modulo_id, 3, 'Proximidad al fallo (RIR)', 'Refalo 2023: RIR 1-3 = RIR 0. No obligatorio fallo. Menos fatiga sistémica.', '["Usar RIR para controlar esfuerzo"]', 60),
  (v_modulo_id, 4, 'Descanso y frecuencia', 'Descanso según ejercicio. Frecuencia 2x/sem mín. Distribución volumen.', '["Programar descanso y frecuencia"]', 60),
  (v_modulo_id, 5, 'Progresión y periodización', 'Progresión: carga/reps/RIR. Lineal, ondulada, bloques. Ajuste 1 variable.', '["Diseñar progresión y periodización"]', 90);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Carga y repeticiones: evidencia',
    '5-30 reps efectivas si RIR adecuado. Cargas altas (1-5) para fuerza. Rango híbrido 6-12 clásico.',
    'texto', jsonb_build_object(
      'contenido', 'La carga externa no determina por sí sola el estímulo. Se puede producir hipertrofia con distintas cargas si el esfuerzo, el volumen y la ejecución son adecuados. Las cargas altas suelen ser especialmente útiles para desarrollar fuerza máxima específica.

El rango de repeticiones debe elegirse según el objetivo, el ejercicio, la experiencia y la tolerancia del atleta. Rangos de 5-30 repeticiones pueden ser efectivos si el esfuerzo es suficiente.',
      'objetivos', '["Seleccionar rango reps según objetivo"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 5) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Volumen semanal: Schoenfeld 2017',
    'Meta-análisis: 10-20 series/sem/grupo. Rendimientos decrecientes. Respuesta individual.',
    'texto', jsonb_build_object(
      'contenido', 'Según el meta-análisis de Schoenfeld et al. (2017, PMID 27433992), la relación dosis-respuesta entre volumen semanal e hipertrofia muestra rendimientos decrecientes y respuesta individual.

Rango práctico: ~10-20 series/semana/grupo muscular para mayoría.

Rendimientos decrecientes: cada serie extra aporta menos hipertrofia marginal; punto de saturación.

Respuesta individual: algunos crecen con 10 series, otros necesitan 20; genética, recuperación, nutrición.

Implicación: empezar conservador (10-12), subir si progresa y recupera; no copiar "20 series" ciegamente.',
      'objetivos', '["Aplicar volumen con rendimientos decrecientes"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 5) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Proximidad al fallo: Refalo 2023',
    'RIR 1-3 = RIR 0 en hipertrofia. Fallo genera más fatiga. No obligatorio.',
    'texto', jsonb_build_object(
      'contenido', 'Según Refalo et al. (2023, PMID 36334240), entrenar al fallo (RIR 0) no es obligatorio; entrenar cerca del fallo (RIR 1-3) es igualmente efectivo con menos fatiga sistémica.

Implicación: programar RIR 1-3 en mayoría de series → mejor recuperación, más volumen tolerable, misma hipertrofia.

Fallo (RIR 0) puede usarse puntualmente (última serie, ejercicios seguros, mesociclo de intensificación).

En naturales, recuperación es limitante → evitar fallo crónico permite más volumen efectivo/semana.',
      'objetivos', '["Usar RIR para controlar esfuerzo"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 5) AND t.orden = 3;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Descanso, frecuencia y progresión',
    'Descanso según ejercicio (compuestos > aislamiento). Frecuencia 2x/sem mín. Progresión: carga/reps/RIR.',
    'texto', jsonb_build_object(
      'contenido', 'Los descansos deben permitir mantener la calidad del trabajo. Los ejercicios compuestos y las series exigentes pueden requerir descansos más largos que los ejercicios de aislamiento.

La frecuencia indica cuántas veces se entrena un grupo muscular en un periodo determinado. Frecuencia mínima 2x/semana por grupo muscular para hipertrofia en naturales.

La progresión no siempre consiste en añadir peso. Puede incluir mejor control, mayor amplitud tolerada o más repeticiones con la misma carga.

Regla: solo sube carga si completas series objetivo con RIR objetivo; una variable por semana.',
      'objetivos', '["Programar descanso y frecuencia"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 5) AND t.orden = 4;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Periodización y caso práctico estancamiento',
    'Lineal, ondulada, bloques. Caso: 4 meses mismo plan → diagnóstico → ajuste 1 variable.',
    'texto', jsonb_build_object(
      'contenido', 'La periodización organiza el entrenamiento a lo largo del tiempo. Puede estructurarse por sesiones, semanas y bloques de varias semanas.

No todos los atletas necesitan una periodización compleja. El plan debe modificarse según el progreso y la respuesta individual.

Caso práctico: atleta 4 meses mismo plan, sin progreso.
Diagnóstico: 1) Registro progresión real 2) Sueño/estrés/energía 3) Proteína 4) Técnica/ROM 5) Volumen/RIR → cambiar 1 variable a la vez.

Error: cambiar todas las variables a la vez impide saber qué funcionó.',
      'objetivos', '["Diseñar progresión y periodización"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 5) AND t.orden = 5;

  -- Autoevaluación Módulo 5
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 5: Hipertrofia', 'Práctica sin calificar', 'cuestionario', 0, 25, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 5
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, 'Según Schoenfeld 2017, la relación volumen-hipertrofia muestra:', 'opcion_multiple', 1, 1, 'Rendimientos decrecientes y respuesta individual'),
  (v_eval_id, 'Según Refalo 2023, entrenar al fallo (RIR 0) es obligatorio para hipertrofia.', 'verdadero_falso', 1, 2, 'Falso. No es obligatorio; RIR 1-3 igualmente efectivo.'),
  (v_eval_id, 'Atleta 25 series/sem pectoral sin crecer → reduces a 14 y crece. Explica con rendimientos decrecientes.', 'respuesta_corta', 2, 3, '25 series > punto saturación → fatiga > estímulo. Al bajar a 14 (rango óptimo), fatiga ↓ → recuperación ↑ → hipertrofia.');

END $$;
-- ============================================
-- MÓDULO 6: DISEÑO DE PROGRAMAS Y PERIODIZACIÓN
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 6, 'Diseño de programas y periodización',
    'Convertir una evaluación inicial en un plan de entrenamiento progresivo y medible.',
    '["Realizar entrevista inicial completa", "Estructurar planificación con objetivos y progresión", "Aplicar progresión sin fallo obligatorio", "Ajustar plan según respuesta individual"]', 8, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Entrevista inicial', 'Experiencia, objetivos, disponibilidad, equipamiento, historial, preferencias', '["Realizar entrevista completa"]', 60),
  (v_modulo_id, 2, 'Estructura de planificación', 'Objetivos, ejercicios, series, reps, esfuerzo, descansos, criterios progresión', '["Estructurar planificación completa"]', 90),
  (v_modulo_id, 3, 'Progresión sin fallo', 'Progresar: carga/reps/RIR. No siempre añadir peso.', '["Aplicar progresión sin fallo"]', 60),
  (v_modulo_id, 4, 'Periodización y ajustes', 'Lineal, ondulada, bloques. Modificar según progreso, no por calendario.', '["Aplicar periodización y ajustes"]', 60);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Entrevista inicial completa',
    'Experiencia, objetivos, disponibilidad, equipamiento, historial, preferencias, calidad recuperación.',
    'texto', jsonb_build_object(
      'contenido', 'Antes de planificar, el entrenador debe conocer:
- Experiencia de entrenamiento y objetivos.
- Disponibilidad semanal y duración de las sesiones.
- Equipamiento disponible.
- Historial de lesiones o molestias relevantes comunicadas por el atleta.
- Preferencias, barreras de adherencia y calidad de recuperación.
- En caso de competición, fecha, categoría y reglamento aplicable.

La entrevista no sustituye una valoración médica ni autoriza al entrenador a diagnosticar.',
      'objetivos', '["Realizar entrevista completa"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 6) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Estructura de planificación',
    'Objetivos, ejercicios, series, reps, esfuerzo, descansos, criterios progresión. Ejemplo principiante 3 días.',
    'texto', jsonb_build_object(
      'contenido', 'Una planificación debe incluir objetivos, ejercicios, series, repeticiones, esfuerzo, descansos y criterios de progresión.

Ejemplo educativo para un principiante:
Día	Enfoque
Lunes	Cuerpo completo A
Miércoles	Cuerpo completo B
Viernes	Cuerpo completo A

En las semanas siguientes se alternan las sesiones para distribuir el trabajo. Las cargas iniciales deben permitir aprender la técnica y terminar las series con esfuerzo controlado.',
      'objetivos', '["Estructurar planificación completa"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 6) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Progresión sin fallo obligatorio',
    'Progresar cuando completa reps con buena técnica y RIR objetivo. Carga, reps, técnica, rango, frecuencia.',
    'texto', jsonb_build_object(
      'contenido', 'Se puede progresar cuando el atleta completa las repeticiones previstas con buena técnica y el esfuerzo deseado. Por ejemplo, si el rango establecido es de 8 a 12 repeticiones, se aumenta gradualmente el peso cuando el atleta alcanza el límite superior de forma consistente.

La progresión no siempre consiste en añadir peso. Puede incluir mejor control, mayor amplitud tolerada o más repeticiones con la misma carga.',
      'objetivos', '["Aplicar progresión sin fallo"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 6) AND t.orden = 3;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Periodización y ajustes según respuesta',
    'Lineal, ondulada, bloques. Modificar según progreso, no por calendario.',
    'texto', jsonb_build_object(
      'contenido', 'La periodización organiza el entrenamiento a lo largo del tiempo. Puede estructurarse por sesiones, semanas y bloques de varias semanas.

Lineal: volumen ↓ / intensidad ↑ progresivo (mesociclos largos)
Ondulada: variación frecuente (semanal/diaria) de volumen/intensidad
Bloques: mesociclos especializados (acumulación → intensificación → realización)

No todos los atletas necesitan una periodización compleja. El plan debe modificarse según el progreso y la respuesta individual, no únicamente porque cambie la semana del calendario.',
      'objetivos', '["Aplicar periodización y ajustes"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 6) AND t.orden = 4;

  -- Autoevaluación Módulo 6
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 6: Programación', 'Práctica sin calificar', 'cuestionario', 0, 25, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 6
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué componentes debe incluir una planificación completa?', 'respuesta_corta', 2, 1, 'Objetivos, ejercicios, series, reps, esfuerzo, descansos, criterios progresión.'),
  (v_eval_id, 'La periodización lineal se caracteriza por volumen que disminuye e intensidad que aumenta progresivamente.', 'verdadero_falso', 1, 2, 'Verdadero. Mesociclos largos con progresión lineal.'),
  (v_eval_id, 'Diseña una progresión de 4 semanas para press banca usando RIR. Semana 1 a 4.', 'respuesta_corta', 2, 3, 'Ej: Sem 1: 3x8 RIR 2 → Sem 2: 3x9 RIR 2 → Sem 3: 3x10 RIR 1 → Sem 4: 3x8 RIR 1 (+2.5kg). Solo sube si completa objetivo.');

END $$;
-- ============================================
-- MÓDULOS 7-8: EVALUACIÓN FÍSICA Y NUTRICIÓN
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  -- ============================================
  -- MÓDULO 7: EVALUACIÓN FÍSICA Y SEGUIMIENTO
  -- ============================================
  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES ((SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026'), 7, 'Evaluación física y seguimiento del atleta',
    'Registrar datos relevantes y utilizarlos para tomar decisiones informadas.',
    '["Realizar anamnesis y evaluación inicial completa", "Seleccionar y aplicar tests de composición/movilidad/fuerza", "Implementar seguimiento semanal estructurado", "Identificar banderas rojas y derivar"]', 6, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Evaluación inicial', 'Anamnesis, composición corporal (DEXA/pliegues/BIA), fotos, tests fuerza/movilidad', '["Realizar evaluación inicial completa"]', 90),
  (v_modulo_id, 2, 'Seguimiento semanal', 'Peso, cargas, cumplimiento, sueño, molestias, observaciones. Tendencias vs datos aislados', '["Implementar seguimiento estructurado"]', 60),
  (v_modulo_id, 3, 'Indicadores de alerta', 'Caída rendimiento, fatiga, dolor, mareos. Derivación médica.', '["Identificar banderas rojas y derivar"]', 45);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Evaluación inicial completa',
    'Anamnesis, DEXA/pliegues/BIA, perímetros, fotos estandarizadas, tests fuerza/movilidad, consentimiento.',
    'texto', jsonb_build_object(
      'contenido', 'La evaluación debe ser consistente, segura y relevante para el objetivo. Puede incluir experiencia, peso corporal, medidas seleccionadas, fotografías autorizadas, rendimiento en ejercicios y observaciones técnicas.

Las mediciones de composición corporal tienen margen de error. Los resultados dependen del método, la hidratación y las condiciones de medición.

DEXA = gold standard. Pliegues ISA K = barato, buen seguimiento si evaluador estandarizado (error 3-5%). BIA = rápido, sensible a hidratación.

Protocolo fotos: misma hora, luz, fondo, distancia, poses fijas (frente, lateral, espalda, abdominales).',
      'objetivos', '["Realizar evaluación inicial completa"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 7) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Tests de movilidad y fuerza',
    'Overhead squat, Thomas, knee-to-wall, apprehension. Tests fuerza: 1RM estimado / RM submáximos.',
    'texto', jsonb_build_object(
      'contenido', 'Tests de movilidad:
- Overhead squat: movilidad tobillo, cadera, torácica, hombro
- Test de Thomas: longitud psoas-ilíaco y recto femoral
- Knee-to-wall: dorsiflexión tobillo (objetivo ≥10cm)
- Test de apprehension: inestabilidad hombro

Tests fuerza: 1RM directo (riesgo) vs tests submáximos (5-10 RM) + ecuaciones predicción.

Test 1RM NO obligatorio en primera sesión de principiante.',
      'objetivos', '["Seleccionar y aplicar tests"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 7) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Seguimiento semanal y banderas rojas',
    'Peso, cargas, cumplimiento, sueño, molestias. Tendencias vs datos aislados. Banderas rojas → derivar.',
    'texto', jsonb_build_object(
      'contenido', 'Un registro semanal puede incluir:
- Peso corporal y tendencia
- Cargas, repeticiones, esfuerzo (RIR)
- Cumplimiento del programa
- Sueño y percepción de recuperación
- Molestias y cambios relevantes
- Observaciones del entrenador y del atleta

Las decisiones no deben tomarse por un solo dato aislado. Es preferible observar tendencias y comparar mediciones en condiciones similares.

Banderas rojas (derivación médica):
- Dolor agudo / inestabilidad / bloqueos
- Síntomas cardiovasculares (dolor torácico, disnea reposo, síncope, HTA no controlada)
- Trastornos alimentarios / dismorfia / uso sustancias

El entrenador no debe atribuir automáticamente estos síntomas a falta de disciplina.',
      'objetivos', '["Implementar seguimiento", "Identificar banderas rojas"]'
    ),
    TRUE, 45
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 7) AND t.orden = 3;

  -- Autoevaluación Módulo 7
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 7: Evaluación', 'Práctica sin calificar', 'cuestionario', 0, 20, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 7
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué método es gold standard para composición corporal?', 'opcion_multiple', 1, 1, 'DEXA (absorciometría de rayos X de doble energía)'),
  (v_eval_id, 'Un objetivo "quiero ponerme fuerte" es una meta SMART.', 'verdadero_falso', 1, 2, 'Falso. No es específico, medible, ni temporal.'),
  (v_eval_id, 'Cliente 35 años, oficinista, overhead squat con talones levantados a 45°. ¿Qué evalúa, qué limita y 2 correctivos?', 'respuesta_corta', 2, 3, 'Evalúa dorsiflexión tobillo (knee-to-wall confirmaría). Límite: sóleo/gastrocnemio. Correctivos: elevaciones talones sentado (sóleo) + de pie (gastrocnemio) + estiramientos.');

END $$;
-- ============================================
-- MÓDULO 8: NUTRICIÓN DEPORTIVA
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 8, 'Fundamentos de nutrición deportiva',
    'Entender los principios nutricionales relacionados con el entrenamiento y reconocer los límites del rol del entrenador.',
    '["Explicar balance energético y LEA", "Aplicar recomendaciones de macronutrientes", "Identificar suplementos con evidencia y riesgo antidopaje", "Saber cuándo derivar a nutricionista"]', 8, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Balance energético', 'Superávit/déficit, disponibilidad energética baja (LEA <30 kcal/kg FFM/d)', '["Explicar balance y LEA"]', 60),
  (v_modulo_id, 2, 'Macronutrientes', 'Proteína 1.6 g/kg/d (Morton 2018), CHO 3-7 g/kg/d, Grasas ≥0.8-1 g/kg/d', '["Aplicar recomendaciones macro"]', 90),
  (v_modulo_id, 3, 'Hidratación y sueño', '35-45 ml/kg/d + pérdidas. Sueño 7-9h. No manipular agua/sodio para competir.', '["Aplicar hidratación y sueño"]', 45),
  (v_modulo_id, 4, 'Suplementos y antidopaje', 'Creatina (Grado A), cafeína, beta-alanina. Checklist: etiqueta, certificación, WADA, necesidad real. Scope: derivar nutricionista.', '["Evaluar suplementos", "Aplicar checklist antidopaje"]', 90),
  (v_modulo_id, 5, 'Alimentación y preparación competitiva', 'Planificación, seguimiento, ajustes. Restricciones severas/deshidratación = riesgo. Derivar nutricionista.', '["Saber cuándo derivar"]', 60);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Balance energético y disponibilidad energética',
    'Superávit para masa, déficit para grasa. LEA <30 kcal/kg FFM/d → hormonal, óseo, psicológico.',
    'texto', jsonb_build_object(
      'contenido', 'El balance energético describe la relación entre energía consumida y energía gastada. Un superávit sostenido puede favorecer el aumento de peso; un déficit sostenido puede reducirlo.

Para desarrollar masa muscular, la alimentación debe respaldar el entrenamiento y la recuperación. Para perder grasa, el déficit debe ser compatible con salud, rendimiento y adherencia.

Baja Disponibilidad Energética (LEA): (Ingesta - Gasto ejercicio) / kg masa magra < 30 kcal/kg FFM/d.
Consecuencias: endocrino (eje HPTA ↓, T3 ↓, cortisol ↑), óseo (densidad ↓), psicológico (irritabilidad, TCA riesgo). En hombres también ocurre.

Entrenador detecta: fatiga crónica, estancamiento, lesiones recurrentes, irritabilidad, pérdida menstrual (mujeres), libido baja → derivar nutricionista/médico.',
      'objetivos', '["Explicar balance y LEA"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 8) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Macronutrientes: proteína, carbohidratos, grasas',
    'Proteína 1.6 g/kg/d (Morton 2018 saturación). CHO 3-7 g/kg/d. Grasas ≥0.8-1 g/kg/d. Distribución 0.4-0.55 g/kg/comida x 4-5.',
    'texto', jsonb_build_object(
      'contenido', 'Proteína: Morton et al. 2018 (PMID 28698222) - beneficio se estabiliza ~1.6 g/kg/d. En déficit agresivo / atletas muy magros / mayores 60a → 2-2.5 g/kg/d. Distribución: 0.4-0.55 g/kg/comida × 4-5 comidas.

Carbohidratos: combustible principal series intensas. 3-5 g/kg/d (moderado) a 5-7 g/kg/d (alto volumen).

Grasas: función celular, absorción vitaminas liposolubles, hormonas. ≥0.8-1 g/kg/d.

Fuentes: variedad animal + vegetal → perfil aminoácidos completo.',
      'objetivos', '["Aplicar recomendaciones macro"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 8) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Hidratación, sueño y suplementos con evidencia',
    'Hidratación 35-45 ml/kg/d + pérdidas. Sueño 7-9h. Creatina 3-5g/d (Grado A). Cafeína, beta-alanina, citrulina.',
    'texto', jsonb_build_object(
      'contenido', 'Hidratación: 35-45 ml/kg/d + pérdidas por sudor. Deshidratación 2% → ↓ fuerza, potencia, capacidad trabajo.

Sueño: 7-9h. <6h → mayor pérdida masa magra y mayor retención grasa en déficit. Higiene sueño, magnesio, rutina.

Suplementos con evidencia (Grado A/B):
- Creatina monohidrato 3-5 g/d: fosfocreatina → resíntesis ATP rápida. Fuerza, potencia, hipertrofia, recuperación, cognitivo. Segura en sanos.
- Cafeína 3-6 mg/kg: potencia, resistencia, enfoque.
- Beta-alanina 3.2-6.4 g/d crónica: buffer H+ en esfuerzos 1-4 min.
- Citrulina malato 6-8 g: flujo sanguíneo, fatiga.

Mitos creatina: "ciclar", "retención subcutánea" (es intracelular), "solo hombres".',
      'objetivos', '["Aplicar hidratación y sueño", "Identificar suplementos con evidencia"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 8) AND t.orden = 3;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Suplementación responsable: checklist y antidopaje',
    'Checklist: 1) etiqueta completa 2) certificación Informed Sport/NSF 3) vs lista WADA 4) necesidad real. Scope: derivar nutricionista.',
    'texto', jsonb_build_object(
      'contenido', 'Antes de recomendar un suplemento, el entrenador debe preguntarse:
1. ¿Existe evidencia fiable de que sea útil para ese objetivo?
2. ¿Hay riesgos, contraindicaciones o interacciones?
3. ¿El producto cuenta con certificación de un tercero independiente (Informed Sport / NSF Certified for Sport / Cologne List)?
4. ¿He revisado los ingredientes frente a la lista de WADA y las reglas de la asociación?
5. ¿Existe una necesidad real que la alimentación no cubre?

La etiqueta no garantiza que un producto esté libre de contaminantes o sustancias no declaradas. "Natural" en etiqueta NO garantiza seguridad.

Rol del entrenador: identificar problemas obvios (poca energía, poca proteína, poco sueño) y remitir a nutricionista para planes individuales. No sustituye al nutricionista.',
      'objetivos', '["Evaluar suplementos", "Aplicar checklist antidopaje"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 8) AND t.orden = 4;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Alimentación en preparación competitiva y scope',
    'Planificación, seguimiento, ajustes. Restricciones severas/deshidratación = riesgo. Derivar nutricionista colegiado.',
    'texto', jsonb_build_object(
      'contenido', 'Una preparación requiere planificación, seguimiento y ajustes. Las restricciones severas, el uso de métodos de deshidratación y las dietas extremas pueden perjudicar la salud y el rendimiento.

El entrenador debe trabajar dentro de su competencia y coordinar con un nutricionista-dietista cualificado cuando se necesite una intervención nutricional individualizada, especialmente en presencia de enfermedad, síntomas o necesidades clínicas.

Scope of practice: entrenador = hábitos, educación, adherencia, detección flags; nutricionista = planes dietéticos individualizados, patologías, cálculo preciso.

Situaciones que requieren derivación obligatoria:
1. TCA / dismorfia / historia dietas extremas
2. Patologías: diabetes, tiroides, renal, cardiovascular, GI
3. Déficit agresivo competición / peak week / manipulación agua/sodio',
      'objetivos', '["Saber cuándo derivar"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 8) AND t.orden = 5;

  -- Autoevaluación Módulo 8
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 8: Nutrición', 'Práctica sin calificar', 'cuestionario', 0, 25, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 8
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, 'Según Morton 2018, la ingesta proteica donde el beneficio se estabiliza es:', 'opcion_multiple', 1, 1, '1.6 g/kg/d'),
  (v_eval_id, 'Un suplemento "natural" en la etiqueta garantiza que está libre de sustancias prohibidas.', 'verdadero_falso', 1, 2, 'Falso. "Natural" no está regulado; contaminación cruzada es real.'),
  (v_eval_id, 'Cliente en déficit: sueño 5h, libido 0, irritable, fuerza bajando, 2 resfriados/mes. Diagnóstico y 3 acciones.', 'respuesta_corta', 2, 3, 'Diagnóstico: Baja Disponibilidad Energética (LEA). Acciones: 1) Subir calorías 300-500 kcal/d (diet break 1-2 sem) 2) Sueño ≥7.5h 3) Proteína ≥2 g/kg/d. Derivar nutricionista/médico; reducir volumen 30% 2 sem.');

END $$;
-- ============================================
-- MÓDULOS 9-10: RECUPERACIÓN Y POSING/COMPETENCIA
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  -- ============================================
  -- MÓDULO 9: RECUPERACIÓN, SUEÑO Y MANEJO DE CARGA
  -- ============================================
  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 9, 'Recuperación, sueño y manejo de la carga',
    'Integrar la recuperación en el programa de entrenamiento.',
    '["Explicar papel del sueño en recuperación", "Identificar estrés y carga total", "Ajustar entrenamiento ante señales de alerta"]', 6, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Sueño y recuperación', '7-9h, horarios regulares, higiene sueño. Recuperación física, cognitiva, hormonal.', '["Explicar papel del sueño"]', 60),
  (v_modulo_id, 2, 'Estrés y carga total', 'Trabajo, estudio, estrés, viajes influyen. Programa adaptable a carga total vida.', '["Identificar carga total"]', 45),
  (v_modulo_id, 3, 'Señales para ajustar', 'Rendimiento ↓, sueño mala calidad, fatiga no mejora, motivación ↓, dificultad cargas habituales. Revisar programa, derivar si persiste.', '["Identificar señales y ajustar"]', 45);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Sueño: pilar de la recuperación',
    '7-9h, horarios regulares, higiene sueño. Recuperación física, cognitiva, hormonal.',
    'texto', jsonb_build_object(
      'contenido', 'El sueño participa en la recuperación física, la función cognitiva y la regulación de procesos fisiológicos. La necesidad individual varía, pero los adultos suelen beneficiarse de mantener horarios regulares y disponer de suficiente tiempo de descanso.

Higiene del sueño: horario fijo, oscuridad, temperatura fresca, sin pantallas 1h antes, cafeína solo mañana, rutina relajación.

Sueño <6h se asocia a mayor pérdida de masa magra y mayor retención de grasa en déficit (Nedeltcheva et al. 2010).',
      'objetivos', '["Explicar papel del sueño"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 9) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Estrés y carga total de la vida',
    'Trabajo, estudio, estrés, viajes, responsabilidades también consumen capacidad de recuperación.',
    'texto', jsonb_build_object(
      'contenido', 'La capacidad de recuperación no depende solo del gimnasio. Trabajo, estudio, estrés, viajes y responsabilidades personales también influyen.

Un programa adecuado debe adaptarse cuando cambia la carga total de la vida del atleta.

Estrés crónico → cortisol ↑ → catabolismo, recuperación alterada, sueño fragmentado, inmunidad ↓.

Herramienta: diario de carga (entreno + trabajo + estrés percibido 1-10) → ajustar volumen/intensidad semanal.',
      'objetivos', '["Identificar carga total"]'
    ),
    TRUE, 45
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 9) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Señales para ajustar el entrenamiento',
    'Rendimiento ↓, sueño mala calidad, fatiga no mejora, motivación ↓, dificultad cargas habituales. Revisar programa, derivar si persiste.',
    'texto', jsonb_build_object(
      'contenido', 'Señales relevantes incluyen una caída persistente del rendimiento, mala calidad de sueño, sensación de fatiga que no mejora, pérdida de motivación o dificultad para completar cargas habituales.

Estas señales no permiten diagnosticar por sí solas un síndrome clínico. Sirven para revisar el programa y, si persisten o son preocupantes, considerar evaluación profesional.

Ajustes: reducir volumen 20-30%, subir RIR a 2-3, deload 1 semana, priorizar sueño/nutrición, revisar estrés externo.

Si persisten >2 semanas tras ajustes → derivar médico/fisio/psicólogo.',
      'objetivos', '["Identificar señales y ajustar"]'
    ),
    TRUE, 45
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 9) AND t.orden = 3;

  -- Autoevaluación Módulo 9
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 9: Recuperación', 'Práctica sin calificar', 'cuestionario', 0, 20, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 9
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué efecto tiene el sueño <6h en composición corporal durante déficit?', 'opcion_multiple', 1, 1, 'Mayor pérdida de masa magra y mayor retención de grasa'),
  (v_eval_id, 'La capacidad de recuperación depende solo del entrenamiento en el gimnasio.', 'verdadero_falso', 1, 2, 'Falso. Trabajo, estrés, viajes, responsabilidades también influyen.'),
  (v_eval_id, 'Atleta con caída rendimiento 3 semanas, sueño 5h, irritable. 3 ajustes priorizados.', 'respuesta_corta', 2, 3, '1) Sueño ≥7.5h innegociable 2) Reducir volumen 20-30% / RIR 2-3 / deload 1 sem 3) Subir calorías 300-500 kcal + proteína ≥1.8g/kg/d. Reevaluar en 2 sem.');

END $$;
-- ============================================
-- MÓDULO 10: SUPLEMENTACIÓN, ANTIDOPAJE, INTEGRIDAD
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 10, 'Suplementación, antidopaje e integridad deportiva',
    'Promover decisiones informadas sobre suplementos y el cumplimiento de las normas deportivas.',
    '["Evaluar suplementos con checklist crítico", "Conocer normas antidopaje WADA/INBA", "Aplicar integridad deportiva y ética"]', 6, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Qué es un suplemento', 'No sustituyen alimentación/entrenamiento. Etiqueta no garantiza pureza.', '["Definir suplemento y límites"]', 45),
  (v_modulo_id, 2, 'Evaluación crítica', '5 preguntas: evidencia, riesgos, certificación, WADA, necesidad real. Creatina Grado A.', '["Evaluar suplementos críticamente"]', 60),
  (v_modulo_id, 3, 'Normas antidopaje', 'Lista WADA vigente + reglas de la asociación. Certificación reduce riesgo, no garantiza.', '["Conocer normas antidopaje"]', 60),
  (v_modulo_id, 4, 'Integridad deportiva', 'Rechazar sustancias prohibidas, no facilitar ocultación, no prometer seguridad sin fundamento.', '["Aplicar integridad deportiva"]', 45);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Qué es un suplemento y sus límites',
    'No sustituyen alimentación/entrenamiento. Etiqueta no garantiza pureza ni ausencia contaminantes.',
    'texto', jsonb_build_object(
      'contenido', 'Los suplementos pueden aportar nutrientes u otras sustancias, pero no sustituyen una alimentación adecuada ni un programa bien diseñado. La utilidad depende de la sustancia, la dosis, la evidencia, el contexto y la calidad del producto.

La etiqueta no garantiza que un producto esté libre de contaminantes o sustancias no declaradas. "Blend patentado" = no sabes dosis de cada ingrediente.',
      'objetivos', '["Definir suplemento y límites"]'
    ),
    TRUE, 45
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 10) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Evaluación crítica: 5 preguntas + Creatina',
    '1) Evidencia 2) Riesgos 3) Certificación (Informed Sport/NSF) 4) WADA 5) Necesidad real. Creatina 3-5g/d Grado A.',
    'texto', jsonb_build_object(
      'contenido', 'Antes de recomendar un suplemento, el entrenador debe preguntarse:
1. ¿Existe evidencia fiable de que sea útil para ese objetivo?
2. ¿Hay riesgos, contraindicaciones o interacciones?
3. ¿El producto cuenta con certificación de un tercero independiente (Informed Sport / NSF Certified for Sport / Cologne List)?
4. ¿He revisado los ingredientes frente a la lista de WADA y las reglas de la asociación?
5. ¿Existe una necesidad real que la alimentación no cubre?

Creatina monohidrato: 3-5 g/d crónica (carga opcional). Mecanismo: fosfocreatina → resíntesis ATP rápida. Beneficios: fuerza, potencia, hipertrofia, recuperación, cognitivo. Segura en sanos (renal hepática normal). Mitos: "ciclar", "retención subcutánea" (es intracelular), "solo hombres".',
      'objetivos', '["Evaluar suplementos críticamente"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 10) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Normas antidopaje: WADA y asociaciones',
    'Lista WADA vigente + reglas de la asociación. Certificación reduce riesgo, no garantiza. Responsabilidad estricta (strict liability).',
    'texto', jsonb_build_object(
      'contenido', 'Las sustancias y métodos prohibidos pueden cambiar con el tiempo. Los atletas y entrenadores deben consultar la lista vigente de la autoridad antidopaje pertinente y las reglas de la organización en la que competirán.

La certificación de calidad de un suplemento puede reducir determinados riesgos, pero no garantiza automáticamente que el producto esté permitido en todos los reglamentos.

Responsabilidad estricta (strict liability): el atleta es responsable de toda sustancia que entre en su cuerpo, sin necesidad de probar intención o negligencia. Contaminación de suplemento no exime de sanción.',
      'objetivos', '["Conocer normas antidopaje"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 10) AND t.orden = 3;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Integridad deportiva y rol del entrenador',
    'Rechazar sustancias prohibidas, no facilitar ocultación, no prometer seguridad sin fundamento. Derivar médico.',
    'texto', jsonb_build_object(
      'contenido', 'El entrenador debe rechazar el uso de sustancias prohibidas, no facilitar métodos de ocultación y no prometer que un producto es seguro o legal sin fundamento.

Si un cliente usa sustancias: no facilitar, no normalizar, explicar riesgos salud y sanciones, no entrenar para competición mientras use, derivar a médico para monitorización.

Si cliente pide "algo para crecer más rápido" sin etiquetas claras: no recomendar productos no verificables, explicar riesgo antidopaje, derivar a la asociación y profesional de salud.',
      'objetivos', '["Aplicar integridad deportiva"]'
    ),
    TRUE, 45
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 10) AND t.orden = 4;

  -- Autoevaluación Módulo 10
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 10: Suplementación/Antidopaje', 'Práctica sin calificar', 'cuestionario', 0, 20, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 10
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué certificación reduce riesgo de contaminación en suplementos?', 'opcion_multiple', 1, 1, 'Informed Sport / NSF Certified for Sport / Cologne List'),
  (v_eval_id, 'La certificación de un suplemento garantiza que está permitido en todos los reglamentos.', 'verdadero_falso', 1, 2, 'Falso. Reduce riesgo, no garantiza.'),
  (v_eval_id, 'Cliente pide "algo para crecer más rápido" con frasco sin etiqueta completa. Checklist y veredicto.', 'respuesta_corta', 2, 3, 'Etiqueta incompleta (blend) → NO recomendar. Sin certificación → riesgo WADA. Ingredientes no revisados vs WADA. No necesidad real (proteína/creatina/alimento cubren). Veredicto: NO recomendar. Riesgo salud y sanción.');

END $$;
-- ============================================
-- MÓDULO 11: POSING, CATEGORÍAS, PREPARACIÓN COMPETITIVA
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 11, 'Posing, categorías y preparación competitiva',
    'Enseñar los principios de presentación escénica y planificación de una competición.',
    '["Identificar 7 poses obligatorias y grupos musculares", "Enseñar transiciones y expresión facial", "Planificar preparación: off-season, pre-contest, peak week", "Gestionar peak week y reverse diet"]', 8, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Evaluación de categorías', 'Criterios: muscularidad, proporción, condición, presentación. Leer reglamento oficial.', '["Leer y aplicar reglamento categorías"]', 60),
  (v_modulo_id, 2, 'Posing: poses obligatorias y transiciones', '7 poses: Front DB, Front Lat, Side Chest, Side Tri, Rear DB, Rear Lat, Abs/Thighs. Transiciones fluidas.', '["Enseñar 7 poses y transiciones"]', 90),
  (v_modulo_id, 3, 'Preparación para competir', 'Fases: off-season, pre-contest (0.5-1%/sem), peak week (CHO/agua/sodio), reverse diet.', '["Planificar preparación completa"]', 90),
  (v_modulo_id, 4, 'Semana de competición y riesgos', 'Logística, bronceado, práctica escénica. Riesgos: diuréticos, corte agua agresivo, sodio 0 días antes.', '["Gestionar peak week y riesgos"]', 60);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Evaluación de categorías y reglamento',
    'Criterios: muscularidad, proporción, condición, presentación. Leer reglamento oficial antes de orientar.',
    'texto', jsonb_build_object(
      'contenido', 'Las categorías pueden diferir en los criterios de muscularidad, proporción, condición física y presentación. El estudiante debe aprender a leer el reglamento oficial de cada evento antes de orientar al atleta.

No debe asumir que todas las asociaciones emplean las mismas categorías o los mismos criterios.',
      'objetivos', '["Leer y aplicar reglamento categorías"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 11) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Posing: 7 poses obligatorias',
    'Front DB, Front Lat, Side Chest, Side Tri, Rear DB, Rear Lat, Abs/Thighs. Control postural, transiciones, respiración.',
    'texto', jsonb_build_object(
      'contenido', 'El posing consiste en presentar el físico mediante posturas, transiciones, control corporal y expresión escénica.

7 poses obligatorias masculinas (orden típico):
1. Front Double Biceps → bíceps, frontal deltoides, pectoral, abdominales
2. Front Lat Spread → dorsal, serrato, pectoral, abdominales
3. Side Chest → pectoral lateral, cuádriceps, gemelos, bíceps
4. Side Triceps → tríceps, dorsal, deltoides lateral, cuádriceps
5. Rear Double Biceps → dorsal, trapecio, romboides, rear delts, bíceps, glúteos, isquios, gemelos
6. Rear Lat Spread → dorsal, trapecio, romboides, glúteos, isquios, gemelos
7. Abdominals & Thighs → abdominales, cuádriceps, serrato, intercostales

Transiciones: fluidas, controladas, mantener tensión muscular, no "apagarse" entre poses.
Expresión facial: confianza, disfrute, control (no sufrimiento).
Rutina libre: 60-90s, música, coreografía, puntos fuertes.',
      'objetivos', '["Enseñar 7 poses y transiciones"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 11) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 2, 'Transiciones y correcciones frecuentes',
    'Front Lat → Side Chest → Side Tri → Rear DB → Rear Lat → Abs. Errores: hombros elevados, escápulas protraídas, lumbar arqueada.',
    'texto', jsonb_build_object(
      'contenido', 'Transición Side Chest → Side Triceps (lado derecho): desde Side Chest → suelta mano dcha → gira torso frontal manteniendo pierna dcha flexionada → extiende brazo dcha lateral/tríceps → gira torso der.

Errores frecuentes y correcciones:
- Rear Double Biceps: hombros elevados → depresión escapular (trap inferior, dorsal). Escápulas protraídas → retracción (romboides, trap medio). Lumbar arqueada → core/glúteos activos, pelvis neutra.
- Front Lat Spread: elevar hombros (trap sup) → cierra "V". Corrección: "empuja manos afuera y abajo", "omóplatos a bolsillos".',
      'objetivos', '["Enseñar transiciones y corregir errores"]'
    ),
    TRUE, 45
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 11) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Preparación competitiva: 3 fases macro',
    'Off-season (4-12+ meses), Pre-contest (12-20 sem, 0.5-1%/sem), Peak week (7 días manipulación fluidos/glucógeno).',
    'texto', jsonb_build_object(
      'contenido', 'Fases macro de una preparación:
1. Off-season (4-12+ meses): superávit moderado, ganar masa, corregir puntos débiles, salud hormonal.
2. Pre-contest (12-20 sem): déficit 0.5-1%/sem, retención fuerza/masa, cardio progresivo, checkpoints.
3. Peak week (7 días): manipulación glucógeno/agua/sodio, NO perder grasa, ensayo posing, logística.

Transiciones suaves entre fases; no saltar fases.

Tasa pérdida: 0.5-1% peso corporal/semana para maximizar retención muscular.
Hombre natural en escena típico: 5-8% grasa (temporal, no sostenible).',
      'objetivos', '["Planificar preparación completa"]'
    ),
    TRUE, 90
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 11) AND t.orden = 3;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 2, 'Peak week: manipulación CHO, agua, sodio',
    'Depletion→Load (CHO), Water loading→cut, Sodium loading→cut. Riesgos: diuréticos, corte agua >3%, sodio 0 días antes.',
    'texto', jsonb_build_object(
      'contenido', 'Peak week clásico:
- Water loading (2-3L→4-6L/d 3-4d) → suprime aldosterona y ADH → riñón en modo excreción
- Sodium loading (3-5g/d → 500-1000mg 24h antes) → suprime aldosterona → riñón excreta Na+ y agua
- Carb depletion → load: agotar glucógeno → supercompensación
- Corte simultáneo agua + sodio → riñón sigue excretando (inercia hormonal) → pérdida agua extracelular

Riesgos "broscience" con riesgo real:
1. Diuréticos (furosemida, espironolactona) → hipovolemia, hipopotasemia, arritmia, muerte; prohibido WADA
2. Corte agua >3% peso en 24h sin loading → hipovolemia, calambres, plano
3. Eliminar sodio 5-7 días antes → upregulación aldosterona → rebote retención masivo día show
4. Carbo-load excesivo (1000g+) sin test previo → distensión, hinchazón

"Testear todo en off-season / mini-cuts; nada nuevo en peak week"',
      'objetivos', '["Gestionar peak week y riesgos"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 11) AND t.orden = 4;

  -- Autoevaluación Módulo 11
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 11: Posing/Competencia', 'Práctica sin calificar', 'cuestionario', 0, 20, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 11
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Cuál NO es una pose obligatoria masculina clásica?', 'opcion_multiple', 1, 1, 'Back Double Calves'),
  (v_eval_id, 'En peak week se pierde la mayor cantidad de grasa.', 'verdadero_falso', 1, 2, 'Falso. Peak week es manipulación fluidos/glucógeno; grasa se pierde en las 12-20 sem previas.'),
  (v_eval_id, 'Atleta 16 sem, 85kg, 15% grasa. Viable? Peso objetivo, tasa semanal, hitos.', 'respuesta_corta', 2, 3, 'Magra ≈72kg. Objetivo 5-7% → ~76-77kg. Pérdida 8-9kg/16sem = 0.5-0.6kg/sem (OK). Hitos: sem4 -2-3kg, sem8 -4-5kg, sem12 -6-7kg, sem16 -8-9kg + check fuerza.');

END $$;
-- ============================================
-- MÓDULO 12: COMUNICACIÓN, ÉTICA, GESTIÓN PROFESIONAL
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
  v_eval_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  INSERT INTO modulos (curso_id, orden, nombre, descripcion, objetivos, duracion_horas, es_obligatorio)
  VALUES (v_curso_id, 12, 'Comunicación, ética y gestión profesional del entrenador',
    'Formar entrenadores capaces de trabajar de forma profesional, respetuosa y organizada.',
    '["Comunicar objetivos, retroalimentación y ajustes", "Aplicar ética profesional y límites", "Gestionar servicio: contrato, datos, pagos", "Compromiso con formación continua"]', 6, TRUE)
  RETURNING id INTO v_modulo_id;

  INSERT INTO temas (modulo_id, orden, titulo, descripcion, objetivos, duracion_minutos) VALUES
  (v_modulo_id, 1, 'Comunicación con el atleta', 'Objetivos claros, escuchar, instrucciones concretas, explicar ajustes. Sin humillaciones/promesas falsas.', '["Comunicar profesionalmente"]', 60),
  (v_modulo_id, 2, 'Ética y límites profesionales', 'Privacidad, consentimiento fotos, conflictos interés, derivación médica/nutrición/fisio. No diagnosticar.', '["Aplicar ética y límites"]', 60),
  (v_modulo_id, 3, 'Registro y gestión del servicio', 'Contrato, objetivos, planificación, seguimiento, cambios, comunicaciones. Pagos, cancelación, datos personales.', '["Gestionar servicio profesional"]', 60),
  (v_modulo_id, 4, 'Formación continua y código conducta', 'Revisar bibliografía, evaluar fuentes, distinguir evidencia/experiencia/publicidad. Código personal conducta.', '["Compromiso formación continua"]', 60);

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Comunicación efectiva con el atleta',
    'Objetivos claros, escuchar, instrucciones concretas, explicar ajustes. Sin humillaciones/promesas falsas.',
    'texto', jsonb_build_object(
      'contenido', 'El entrenador debe establecer objetivos claros, escuchar las dificultades, dar instrucciones concretas y explicar por qué se realizan los ajustes.

La comunicación debe evitar humillaciones, amenazas, comentarios discriminatorios y promesas de resultados garantizados.

Feedback efectivo: método sándwich (Positivo específico → Correctivo específico/accionable → Positivo refuerzo).
Ejemplo: "Buen agarre y tensión inicial en dorsales. En la subida, tu lumbar se redondea al pasar la rodilla; aprieta ombligo a columna, empuja suelo con pies, lleva pecho arriba antes de extender cadera. El camino de barra está limpio; con ese ajuste la próxima será sólida."',
      'objetivos', '["Comunicar profesionalmente"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 12) AND t.orden = 1;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Ética y límites profesionales',
    'Privacidad, consentimiento fotos, conflictos interés, derivación médica/nutrición/fisio. No diagnosticar/prescribir.',
    'texto', jsonb_build_object(
      'contenido', 'El entrenador debe proteger la privacidad del atleta, solicitar autorización para usar fotografías, evitar conflictos de interés y reconocer cuándo una situación excede su preparación profesional.

No debe diagnosticar patologías, modificar medicación ni sustituir el trabajo de médicos, fisioterapeutas o nutricionistas cualificados.

Conflictos de interés: vender/recomendar suplementos con comisión sin declararlo.
Menores de edad: consentimiento padres, médica, supervisión presencial, prioridad salud > resultado.
Sustancias prohibidas: no facilitar, no normalizar, explicar riesgos, no entrenar para competir mientras use, derivar médico.

Código conducta INBA: antidopaje, trato respetuoso, integridad, confidencialidad, límites competencia, derivaciones, conflicto interés.',
      'objetivos', '["Aplicar ética y límites"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 12) AND t.orden = 2;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Registro y gestión profesional del servicio',
    'Contrato, objetivos, planificación, seguimiento, cambios, comunicaciones. Pagos, cancelación, protección datos.',
    'texto', jsonb_build_object(
      'contenido', 'Un servicio profesional debe documentar:
- Acuerdo con el atleta (contrato/consentimiento informado)
- Objetivos y planificación
- Seguimiento, cambios y comunicaciones relevantes
- Condiciones de pago, cancelación, disponibilidad
- Protección de datos personales (fotos, historial, comunicaciones)

Consentimiento informado debe incluir: descripción programa, riesgos, beneficios, alternativas, confidencialidad, derecho a retirar consentimiento, datos contacto.',
      'objetivos', '["Gestionar servicio profesional"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 12) AND t.orden = 3;

  INSERT INTO lecciones (tema_id, orden, titulo, descripcion, tipo, contenido_json, es_obligatoria, duracion_minutos)
  SELECT t.id, 1, 'Formación continua y código de conducta personal',
    'Revisar bibliografía, evaluar fuentes, distinguir evidencia/experiencia/publicidad. Código personal conducta + protocolo derivación.',
    'texto', jsonb_build_object(
      'contenido', 'La ciencia del entrenamiento evoluciona. El entrenador debe revisar bibliografía, evaluar la calidad de las fuentes y distinguir entre evidencia, experiencia personal y publicidad.

Código personal de conducta (ejemplo):
1. Priorizar salud y seguridad del atleta sobre resultados.
2. No recomendar sustancias prohibidas ni métodos no verificados.
3. Respetar privacidad y confidencialidad absoluta.
4. Derivar a profesionales cualificados cuando exceda mi competencia.
5. Comunicar con honestidad: no prometer resultados garantizados.
6. Actualizar conocimientos mínimo 20h/año (cursos, papers, congresos).
7. Transparencia en conflictos de interés (comisiones, patrocinios).
8. Trato respetuoso e inclusivo: cero tolerancia a discriminación/acoso.

Protocolo derivación: identificar flag → expresar preocupación empática → derivar a profesional cualificado → documentar → seguir caso si procede.

Actividad: resolver caso - atleta pide estrategia extrema perder peso rápido. Respuesta: "Me preocupa tu salud. Esa estrategia implica riesgos (LEA, TCA, rebote). Propongo: diet break 1 sem, subir calorías 300kcal, mantener proteína, reducir cardio. Derivar a nutricionista TCA si persiste. Salud > resultado."',
      'objetivos', '["Compromiso formación continua"]'
    ),
    TRUE, 60
  FROM temas t WHERE t.modulo_id = (SELECT id FROM modulos WHERE curso_id = (SELECT id FROM cursos WHERE codigo = 'CERT-ENT-2026') AND orden = 12) AND t.orden = 4;

  -- Práctica supervisada (Módulo 12 incluye práctica)
  INSERT INTO practicas_sesiones (curso_id, modulo_id, titulo, descripcion, fecha_inicio, fecha_fin, sede, direccion, docente_id, cupo_maximo, estado)
  SELECT c.id, m.id, 'Práctica integradora: Análisis de casos y evaluación técnica',
    'Análisis de casos reales (estancamiento, dolor, adherencia). Evaluación técnica: sentadilla, PMR, press, jalón, curl. Feedback con rúbrica.',
    CURRENT_DATE + INTERVAL '30 days', CURRENT_DATE + INTERVAL '30 days' + INTERVAL '4 hours',
    'Sede por confirmar', 'Quito, Ecuador',
    (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1),
    20, 'programada'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 12;

  -- Autoevaluación Módulo 12
  INSERT INTO evaluaciones (curso_id, modulo_id, titulo, descripcion, tipo, ponderacion, tiempo_limite_minutos, intentos_permitidos, estado)
  SELECT c.id, m.id, 'Autoevaluación Módulo 12: Ética/Gestión', 'Práctica sin calificar', 'cuestionario', 0, 20, 3, 'publicado'
  FROM cursos c JOIN modulos m ON m.curso_id = c.id WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 12
  RETURNING id INTO v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué 5 componentes debe tener un consentimiento informado?', 'respuesta_corta', 2, 1, '1) Descripción programa/riesgos 2) Beneficios 3) Alternativas 4) Confidencialidad/datos 5) Derecho a retirar consentimiento + datos contacto'),
  (v_eval_id, 'El entrenador puede diagnosticar una rotura de menisco basándose en palpación.', 'verdadero_falso', 1, 2, 'Falso. Fuera de scope; derivar médico/fisio para diagnóstico por imagen.'),
  (v_eval_id, 'Cliente 17 años quiere competir. Padres firman consentimiento. 4 salvaguardas adicionales.', 'respuesta_corta', 2, 3, '1) Médica previa obligatoria 2) Supervisión presencial TODAS sesiones 3) Programa conservador: volumen moderado, RIR 2-3, sin fallo, sin peak week agresivo 4) Comunicación trimestral con padres + revisión médica semestral + nutricionista pediátrico.');

END $$;
-- ============================================
-- CONFIGURACIÓN DE CERTIFICADOS Y TIPOS AFILIACIÓN
-- ============================================

DO $$
DECLARE
  v_curso_id UUID;
  v_modulo_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  -- Configuración certificado para el curso principal
  INSERT INTO certificado_config (curso_id, requiere_todos_modulos, requiere_examen_final, requiere_practicas, nota_minima_modulos, nota_minima_final, plantilla_pdf)
  VALUES (v_curso_id, TRUE, TRUE, TRUE, 70, 70, 'certificado-plantilla-inba.html')
  ON CONFLICT (curso_id) DO UPDATE SET
    requiere_todos_modulos = EXCLUDED.requiere_todos_modulos,
    requiere_examen_final = EXCLUDED.requiere_examen_final,
    requiere_practicas = EXCLUDED.requiere_practicas,
    nota_minima_modulos = EXCLUDED.nota_minima_modulos,
    nota_minima_final = EXCLUDED.nota_minima_final,
    plantilla_pdf = EXCLUDED.plantilla_pdf,
    updated_at = NOW();

  -- Tipos de afiliación configurables
  INSERT INTO afiliacion_tipos (nombre, descripcion, requisitos_json, duracion_meses, costo_referencial, activo) VALUES
  ('Estudiante', 'Para estudiantes activos de la certificación', '{"requisitos": ["Estar matriculado en certificación activa", "Presentar certificado de estudios"]}', 12, 0, TRUE),
  ('Entrenador Certificado', 'Para entrenadores que completaron la certificación INBA', '{"requisitos": ["Certificado INBA vigente", "Comprobante de certificación"]}', 12, 50.00, TRUE),
  ('Atleta Competidor', 'Para atletas que compiten en eventos INBA', '{"requisitos": ["Inscripción en evento INBA vigente", "Certificado médico apto"]}', 12, 30.00, TRUE),
  ('Afiliado Institucional', 'Gimnasios, box, centros de entrenamiento', '{"requisitos": ["RUC/Registro negocio", "Responsable técnico certificado"]}', 12, 200.00, TRUE),
  ('Honorífico', 'Reconocimiento a trayectoria en culturismo natural', '{"requisitos": ["Trayectoria comprobada >10 años", "Aval de 2 miembros activos"]}', 12, 0, TRUE)
  ON CONFLICT DO NOTHING;

END $$;
-- CMS CONTENT: PÁGINAS INSTITUCIONALES (Parte 1)
-- NOTA: Este archivo es muy grande, se divide en partes

-- Home
INSERT INTO paginas_contenido (slug, titulo, contenido_json, seo_json, estado, version, created_by, published_at)
VALUES
('inicio', 'Inicio', jsonb_build_object(
  'hero', jsonb_build_object(
    'titulo', 'Asociación Internacional de Fisicoculturismo Natural',
    'subtitulo', 'Formamos entrenadores con base científica, promovemos el juego limpio y organizamos competencias de alto nivel.',
    'cta_principal', jsonb_build_object('texto', 'Explorar Certificación', 'href', '/formacion/certificacion'),
    'cta_secundario', jsonb_build_object('texto', 'Próximas Competencias', 'href', '/competencias')
  ),
  'stats', jsonb_build_array(
    jsonb_build_object('valor', '15+', 'etiqueta', 'Años de experiencia'),
    jsonb_build_object('valor', '500+', 'etiqueta', 'Atletas certificados'),
    jsonb_build_object('valor', '12', 'etiqueta', 'Competencias anuales'),
    jsonb_build_object('valor', '50+', 'etiqueta', 'Entrenadores formados')
  )
), jsonb_build_object(
  'title', 'INBA Ecuador - Asociación Internacional de Fisicoculturismo Natural',
  'description', 'Asociación Internacional de Fisicoculturismo Natural - Formación de entrenadores, competencias, afiliaciones y certificaciones oficiales.'
), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW())
ON CONFLICT (slug) DO UPDATE SET
  titulo = EXCLUDED.titulo,
  contenido_json = EXCLUDED.contenido_json,
  seo_json = EXCLUDED.seo_json,
  estado = EXCLUDED.estado,
  version = paginas_contenido.version + 1,
  updated_at = NOW();
-- CMS CONTENT: PÁGINAS INSTITUCIONALES (Parte 2)

INSERT INTO paginas_contenido (slug, titulo, contenido_json, seo_json, estado, version, created_by, published_at)
VALUES
('asociacion/historia', 'Historia de INBA Ecuador', jsonb_build_object(
  'secciones', jsonb_build_array(
    jsonb_build_object('titulo', 'Nuestros Inicios', 'contenido', 'INBA Ecuador nace como respuesta a la necesidad de una asociación que promueva el culturismo natural con rigor científico y ética profesional en Ecuador.'),
    jsonb_build_object('titulo', 'Hitos Importantes', 'contenido', 'Primer campeonato nacional 2010. Primera certificación de entrenadores 2012. Afiliación internacional 2015.')
  )
), jsonb_build_object('title', 'Historia - INBA Ecuador', 'description', 'Historia de la Asociación Internacional de Fisicoculturismo Natural'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW()),

('asociacion/mision-vision', 'Misión y Visión', jsonb_build_object(
  'mision', 'Promover, regular y desarrollar el culturismo natural en Ecuador mediante la formación científica de entrenadores, la organización de competencias transparentes y la defensa del juego limpio.',
  'vision', 'Ser la asociación de referencia en Latinoamérica por la excelencia en formación, la integridad competitiva y la promoción de la salud a través del culturismo natural.',
  'valores', jsonb_build_array(
    jsonb_build_object('nombre', 'Integridad', 'descripcion', 'Cero tolerancia al dopaje y la corrupción.'),
    jsonb_build_object('nombre', 'Ciencia', 'descripcion', 'Decisiones basadas en evidencia, no en modas.'),
    jsonb_build_object('nombre', 'Ética', 'descripcion', 'Respeto a la dignidad del atleta y transparencia total.'),
    jsonb_build_object('nombre', 'Excelencia', 'descripcion', 'Búsqueda continua de la mejora en formación y competencias.')
  )
), jsonb_build_object('title', 'Misión y Visión - INBA Ecuador', 'description', 'Misión, visión y valores de INBA Ecuador'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW()),

('asociacion/equipo', 'Equipo Directivo', jsonb_build_object(
  'miembros', jsonb_build_array(
    jsonb_build_object('nombre', 'Dr. Juan Pérez', 'cargo', 'Presidente', 'bio', 'Médico deportivo con 20 años de experiencia.', 'foto_url', '/images/equipo/juan-perez.jpg'),
    jsonb_build_object('nombre', 'Lic. María González', 'cargo', 'Vicepresidenta Académica', 'bio', 'Licenciada en Ciencias del Deporte, MSc en Fisiología del Ejercicio.', 'foto_url', '/images/equipo/maria-gonzalez.jpg'),
    jsonb_build_object('nombre', 'Ing. Carlos Rodríguez', 'cargo', 'Director Técnico', 'bio', 'Entrenador certificado INBA, 15 años experiencia.', 'foto_url', '/images/equipo/carlos-rodriguez.jpg'),
    jsonb_build_object('nombre', 'Dra. Ana Martínez', 'cargo', 'Directora Médica', 'bio', 'Médica deportiva, especialista en antidopaje.', 'foto_url', '/images/equipo/ana-martinez.jpg')
  )
), jsonb_build_object('title', 'Equipo Directivo - INBA Ecuador', 'description', 'Conoce al equipo directivo de INBA Ecuador'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW()),

('asociacion/reglamentos', 'Reglamentos y Documentos', jsonb_build_object(
  'documentos', jsonb_build_array(
    jsonb_build_object('titulo', 'Estatutos INBA Ecuador', 'descripcion', 'Estatutos oficiales de la asociación.', 'archivo_url', '/documentos/estatutos-inba.pdf', 'categoria', 'estatutos'),
    jsonb_build_object('titulo', 'Reglamento Competencias', 'descripcion', 'Reglas oficiales para competencias INBA Ecuador.', 'archivo_url', '/documentos/reglamento-competencias.pdf', 'categoria', 'competencias'),
    jsonb_build_object('titulo', 'Reglamento Afiliación', 'descripcion', 'Normas para afiliación de entrenadores, atletas e instituciones.', 'archivo_url', '/documentos/reglamento-afiliacion.pdf', 'categoria', 'afiliacion'),
    jsonb_build_object('titulo', 'Código Ética', 'descripcion', 'Código de conducta para entrenadores, atletas y jueces.', 'archivo_url', '/documentos/codigo-etica.pdf', 'categoria', 'etica'),
    jsonb_build_object('titulo', 'Reglamento Antidopaje', 'descripcion', 'Adaptación código WADA para INBA Ecuador.', 'archivo_url', '/documentos/reglamento-antidopaje.pdf', 'categoria', 'antidopaje')
  )
), jsonb_build_object('title', 'Reglamentos - INBA Ecuador', 'description', 'Reglamentos y documentos oficiales de INBA Ecuador'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW()),

('asociacion/politicas', 'Políticas Culturismo Natural', jsonb_build_object(
  'politicas', jsonb_build_array(
    jsonb_build_object('titulo', 'Política Antidopaje', 'contenido', 'Cumplimiento estricto del Código Mundial Antidopaje (WADA). Controles en y fuera de competición. Sanciones según código INBA/WADA.'),
    jsonb_build_object('titulo', 'Política Protección Menores', 'contenido', 'Supervisión obligatoria en entrenamientos. Consentimiento padres/tutores. Evaluación médica previa obligatoria. Programa conservador sin peak week agresivo.'),
    jsonb_build_object('titulo', 'Política Igualdad e Inclusión', 'contenido', 'Cero tolerancia a discriminación por género, orientación, etnia, discapacidad. Categorías inclusivas según reglamento.'),
    jsonb_build_object('titulo', 'Política Protección Datos', 'contenido', 'Cumplimiento LOPD Ecuador. Consentimiento para fotos/datos. Derecho a rectificación/olvido. Seguridad técnica y organizativa.'),
    jsonb_build_object('titulo', 'Política Conflictos Interés', 'contenido', 'Declaración obligatoria comisiones/patrocinios. Prohibido recomendar productos con comisión no declarada. Transparencia en patrocinios.')
  )
), jsonb_build_object('title', 'Políticas - INBA Ecuador', 'description', 'Políticas oficiales de culturismo natural en INBA Ecuador'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW())
ON CONFLICT (slug) DO UPDATE SET
  titulo = EXCLUDED.titulo,
  contenido_json = EXCLUDED.contenido_json,
  seo_json = EXCLUDED.seo_json,
  estado = EXCLUDED.estado,
  version = paginas_contenido.version + 1,
  updated_at = NOW();
-- CMS CONTENT: PÁGINAS INSTITUCIONALES (Parte 3)

INSERT INTO paginas_contenido (slug, titulo, contenido_json, seo_json, estado, version, created_by, published_at)
VALUES
('competencias/calendario', 'Calendario de Competencias', jsonb_build_object(
  'eventos_proximos', '[]'::jsonb
), jsonb_build_object('title', 'Calendario Competencias - INBA Ecuador', 'description', 'Calendario oficial de competencias INBA Ecuador 2026'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW()),

('formacion/programas', 'Programas de Formación', jsonb_build_object(
  'programas', jsonb_build_array(
    jsonb_build_object('titulo', 'Certificación Entrenadores Culturismo Natural', 'descripcion', 'Programa insignia 72h, 12 módulos, modalidad híbrida, prácticas supervisadas, certificación oficial.', 'duracion', '6 meses', 'modalidad', 'Híbrida', 'href', '/formacion/certificacion'),
    jsonb_build_object('titulo', 'Especialización Nutrición Deportiva', 'descripcion', 'Complemento avanzado para entrenadores certificados. Evidencia nutricional, planificación, suplementación.', 'duracion', '3 meses', 'modalidad', 'Virtual', 'href', '/formacion/nutricion-avanzada'),
    jsonb_build_object('titulo', 'Curso Jueces INBA', 'descripcion', 'Formación para jueces de competencias. Criterios, poses, reglamento, ética judicial.', 'duracion', '1 mes', 'modalidad', 'Presencial', 'href', '/formacion/jueces')
  )
), jsonb_build_object('title', 'Programas Formación - INBA Ecuador', 'description', 'Programas de formación profesional INBA Ecuador'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW()),

('afiliacion/tipos', 'Tipos de Afiliación', jsonb_build_object(
  'tipos', jsonb_build_array(
    jsonb_build_object('nombre', 'Estudiante', 'descripcion', 'Para estudiantes activos de la certificación', 'duracion_meses', 12, 'costo', 0, 'beneficios', jsonb_build_array('Acceso a materiales académicos', 'Descuento en eventos', 'Red de contactos')),
    jsonb_build_object('nombre', 'Entrenador Certificado', 'descripcion', 'Para entrenadores con certificación INBA vigente', 'duracion_meses', 12, 'costo', 50.00, 'beneficios', jsonb_build_array('Directorio público entrenadores', 'Acceso a eventos exclusivos', 'Actualizaciones científicas', 'Descuento recertificación')),
    jsonb_build_object('nombre', 'Atleta Competidor', 'descripcion', 'Para atletas en eventos INBA', 'duracion_meses', 12, 'costo', 30.00, 'beneficios', jsonb_build_array('Inscripción prioritaria eventos', 'Seguro deportivo básico', 'Asesoría técnica')),
    jsonb_build_object('nombre', 'Afiliado Institucional', 'descripcion', 'Gimnasios, box, centros de entrenamiento', 'duracion_meses', 12, 'costo', 200.00, 'beneficios', jsonb_build_array('Directorio público gimnasios', 'Material promocional INBA', 'Capacitación staff incluido', 'Visibilidad web INBA'))
  )
), jsonb_build_object('title', 'Tipos Afiliación - INBA Ecuador', 'description', 'Tipos de afiliación disponibles en INBA Ecuador'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW()),

('contacto', 'Contacto', jsonb_build_object(
  'info_contacto', jsonb_build_object(
    'direccion', 'Quito, Ecuador',
    'ciudad', 'Quito, Ecuador',
    'telefono', '0979191468'
  ),
  'redes_sociales', jsonb_build_array(
    jsonb_build_object('nombre', 'Facebook', 'url', 'https://facebook.com/inbaecuador', 'icono', 'facebook')
  )
), jsonb_build_object('title', 'Contacto - INBA Ecuador', 'description', 'Contacta con INBA Ecuador'), 'publicado', 1, (SELECT id FROM profiles WHERE email = 'admin@inbaecuador.org' LIMIT 1), NOW())
ON CONFLICT (slug) DO UPDATE SET
  titulo = EXCLUDED.titulo,
  contenido_json = EXCLUDED.contenido_json,
  seo_json = EXCLUDED.seo_json,
  estado = EXCLUDED.estado,
  version = paginas_contenido.version + 1,
  updated_at = NOW();

-- ============================================
-- 002 — POLITICAS RLS FALTANTES
-- ============================================
-- Contexto: 001_schema.sql habilita RLS en 33 tablas pero solo define
-- politicas para 14. En PostgreSQL, una tabla con RLS activo y sin
-- politicas devuelve CERO filas a cualquier rol no propietario.
-- Consecuencia real: un estudiante autenticado no podia leer
-- modulos, temas, lecciones, preguntas, progreso ni practicas.
--
-- Este archivo agrega las politicas faltantes con privilegio minimo:
--   * contenido academico  -> lectura para authenticated, gestion para staff
--   * datos personales     -> cada usuario ve solo lo suyo
--   * administracion       -> admin_general / admin_academico
--
-- Es idempotente: usa DROP POLICY IF EXISTS antes de cada CREATE.

-- Helper: evita repetir la subconsulta de roles en 20 politicas.
-- SECURITY DEFINER para no disparar RLS de user_roles dentro de una politica.
CREATE OR REPLACE FUNCTION is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM user_roles ur
    JOIN roles r ON r.id = ur.role_id
    WHERE ur.user_id = auth.uid()
      AND r.name IN ('admin_general', 'admin_academico')
  )
$$;

CREATE OR REPLACE FUNCTION is_staff()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM user_roles ur
    JOIN roles r ON r.id = ur.role_id
    WHERE ur.user_id = auth.uid()
      AND r.name IN ('admin_general', 'admin_academico', 'docente')
  )
$$;

-- ============================================
-- CONTENIDO ACADEMICO: lectura authenticated, gestion staff
-- ============================================
DO $$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'modulos', 'temas', 'lecciones', 'recursos',
    'preguntas', 'opciones_respuesta', 'rubricas',
    'certificado_config', 'afiliacion_tipos', 'documentos_institucionales'
  ]
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON %I', 'Auth read ' || t, t);
    EXECUTE format(
      'CREATE POLICY %I ON %I FOR SELECT TO authenticated USING (true)',
      'Auth read ' || t, t
    );
    EXECUTE format('DROP POLICY IF EXISTS %I ON %I', 'Staff manage ' || t, t);
    EXECUTE format(
      'CREATE POLICY %I ON %I FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff())',
      'Staff manage ' || t, t
    );
  END LOOP;
END $$;

-- Eventos: publicados visibles para authenticated, staff ve y gestiona todo
DROP POLICY IF EXISTS "Auth read eventos" ON eventos;
CREATE POLICY "Auth read eventos" ON eventos
  FOR SELECT TO authenticated USING (estado = 'publicado' OR is_staff());
DROP POLICY IF EXISTS "Staff manage eventos" ON eventos;
CREATE POLICY "Staff manage eventos" ON eventos
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

DROP POLICY IF EXISTS "Auth read evento_resultados" ON evento_resultados;
CREATE POLICY "Auth read evento_resultados" ON evento_resultados
  FOR SELECT TO authenticated USING (publicado = TRUE OR is_staff());
DROP POLICY IF EXISTS "Staff manage evento_resultados" ON evento_resultados;
CREATE POLICY "Staff manage evento_resultados" ON evento_resultados
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

-- ============================================
-- PROGRESO: el estudiante solo ve y escribe su propio avance
-- ============================================
DROP POLICY IF EXISTS "Students read own progress" ON progreso_lecciones;
CREATE POLICY "Students read own progress" ON progreso_lecciones
  FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM matriculas m
    WHERE m.id = progreso_lecciones.matricula_id AND m.user_id = auth.uid()
  ));

DROP POLICY IF EXISTS "Students insert own progress" ON progreso_lecciones;
CREATE POLICY "Students insert own progress" ON progreso_lecciones
  FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1 FROM matriculas m
    WHERE m.id = progreso_lecciones.matricula_id AND m.user_id = auth.uid()
  ));

DROP POLICY IF EXISTS "Students update own progress" ON progreso_lecciones;
CREATE POLICY "Students update own progress" ON progreso_lecciones
  FOR UPDATE TO authenticated
  USING (EXISTS (
    SELECT 1 FROM matriculas m
    WHERE m.id = progreso_lecciones.matricula_id AND m.user_id = auth.uid()
  ))
  WITH CHECK (EXISTS (
    SELECT 1 FROM matriculas m
    WHERE m.id = progreso_lecciones.matricula_id AND m.user_id = auth.uid()
  ));

DROP POLICY IF EXISTS "Staff manage progress" ON progreso_lecciones;
CREATE POLICY "Staff manage progress" ON progreso_lecciones
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

-- ============================================
-- PRACTICAS PRESENCIALES
-- ============================================
DROP POLICY IF EXISTS "Auth read practicas_sesiones" ON practicas_sesiones;
CREATE POLICY "Auth read practicas_sesiones" ON practicas_sesiones
  FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Staff manage practicas_sesiones" ON practicas_sesiones;
CREATE POLICY "Staff manage practicas_sesiones" ON practicas_sesiones
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

DROP POLICY IF EXISTS "Students read own practice enrollment" ON practicas_inscripciones;
CREATE POLICY "Students read own practice enrollment" ON practicas_inscripciones
  FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM matriculas m
    WHERE m.id = practicas_inscripciones.matricula_id AND m.user_id = auth.uid()
  ));
DROP POLICY IF EXISTS "Students enroll in practice" ON practicas_inscripciones;
CREATE POLICY "Students enroll in practice" ON practicas_inscripciones
  FOR INSERT TO authenticated
  WITH CHECK (EXISTS (
    SELECT 1 FROM matriculas m
    WHERE m.id = practicas_inscripciones.matricula_id AND m.user_id = auth.uid()
  ));
DROP POLICY IF EXISTS "Staff manage practicas_inscripciones" ON practicas_inscripciones;
CREATE POLICY "Staff manage practicas_inscripciones" ON practicas_inscripciones
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

DROP POLICY IF EXISTS "Students read own attendance" ON asistencias;
CREATE POLICY "Students read own attendance" ON asistencias
  FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM matriculas m
    WHERE m.id = asistencias.matricula_id AND m.user_id = auth.uid()
  ));
DROP POLICY IF EXISTS "Staff manage asistencias" ON asistencias;
CREATE POLICY "Staff manage asistencias" ON asistencias
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

DROP POLICY IF EXISTS "Students read own practice grades" ON calificaciones_practica;
CREATE POLICY "Students read own practice grades" ON calificaciones_practica
  FOR SELECT TO authenticated
  USING (EXISTS (
    SELECT 1 FROM matriculas m
    WHERE m.id = calificaciones_practica.matricula_id AND m.user_id = auth.uid()
  ));
DROP POLICY IF EXISTS "Staff manage calificaciones_practica" ON calificaciones_practica;
CREATE POLICY "Staff manage calificaciones_practica" ON calificaciones_practica
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

-- ============================================
-- AFILIACIONES (solicitudes) Y EVENTOS (inscripciones)
-- ============================================
DROP POLICY IF EXISTS "Users read own affiliation requests" ON afiliacion_solicitudes;
CREATE POLICY "Users read own affiliation requests" ON afiliacion_solicitudes
  FOR SELECT TO authenticated USING (user_id = auth.uid());
DROP POLICY IF EXISTS "Users create own affiliation request" ON afiliacion_solicitudes;
CREATE POLICY "Users create own affiliation request" ON afiliacion_solicitudes
  FOR INSERT TO authenticated WITH CHECK (user_id = auth.uid());
DROP POLICY IF EXISTS "Admins manage affiliation requests" ON afiliacion_solicitudes;
CREATE POLICY "Admins manage affiliation requests" ON afiliacion_solicitudes
  FOR ALL TO authenticated USING (is_admin()) WITH CHECK (is_admin());

DROP POLICY IF EXISTS "Users read own event registrations" ON evento_inscripciones;
CREATE POLICY "Users read own event registrations" ON evento_inscripciones
  FOR SELECT TO authenticated USING (user_id = auth.uid());
DROP POLICY IF EXISTS "Users create own event registration" ON evento_inscripciones;
CREATE POLICY "Users create own event registration" ON evento_inscripciones
  FOR INSERT TO authenticated WITH CHECK (user_id = auth.uid());
DROP POLICY IF EXISTS "Admins manage event registrations" ON evento_inscripciones;
CREATE POLICY "Admins manage event registrations" ON evento_inscripciones
  FOR ALL TO authenticated USING (is_admin()) WITH CHECK (is_admin());

-- ============================================
-- 003 — ALTA AUTOMATICA DE PERFIL Y ROL
-- ============================================
-- Problema: src/app/register/page.tsx solo llama a auth.signUp(). No existia
-- ningun trigger que creara la fila en public.profiles ni que asignara el rol
-- por defecto, asi que todo usuario nuevo quedaba sin perfil y sin rol
-- (useAuth hacia .from('profiles').single() y recibia null).
--
-- Solucion: trigger AFTER INSERT en auth.users, SECURITY DEFINER para poder
-- escribir en profiles/user_roles aunque el usuario aun no tenga sesion.

CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, phone, dni)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NULLIF(NEW.raw_user_meta_data->>'full_name', ''), split_part(NEW.email, '@', 1)),
    NULLIF(NEW.raw_user_meta_data->>'phone', ''),
    NULLIF(NEW.raw_user_meta_data->>'dni', '')
  )
  ON CONFLICT (id) DO NOTHING;

  -- Rol por defecto: estudiante. Los ascensos los hace un administrador.
  INSERT INTO public.user_roles (user_id, role_id)
  SELECT NEW.id, r.id
  FROM public.roles r
  WHERE r.name = 'estudiante'
  ON CONFLICT DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- Respaldo: si el trigger no existe en algun entorno, el propio usuario puede
-- crear su perfil inmediatamente despues del registro.
DROP POLICY IF EXISTS "Users insert own profile" ON profiles;
CREATE POLICY "Users insert own profile" ON profiles
  FOR INSERT TO authenticated
  WITH CHECK (id = auth.uid());

-- ============================================
-- 004 - EVALUACIONES EN LINEA
-- ============================================
-- ============================================
-- FLUJO DE EVALUACIONES EN LINEA
-- ============================================
-- Las tablas de evaluaciones existian, pero no habia forma de que un
-- estudiante iniciara un intento ni de entregar respuestas: intentos_evaluacion
-- y respuestas solo tenian politicas de lectura. Ademas la politica
-- "Auth read opciones_respuesta" permitia a cualquier usuario autenticado leer
-- la columna es_correcta (las respuestas del examen).
--
-- Solucion: funciones SECURITY DEFINER que validan matricula y propiedad del
-- intento, nunca exponen es_correcta al cliente y califican en el servidor.
-- Los intentos con preguntas abiertas quedan en estado 'entregado' para
-- revision docente.

DROP POLICY IF EXISTS "Auth read opciones_respuesta" ON opciones_respuesta;

DROP POLICY IF EXISTS "Staff manage respuestas" ON respuestas;
CREATE POLICY "Staff manage respuestas" ON respuestas
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

DROP POLICY IF EXISTS "Staff manage attempts" ON intentos_evaluacion;
CREATE POLICY "Staff manage attempts" ON intentos_evaluacion
  FOR ALL TO authenticated USING (is_staff()) WITH CHECK (is_staff());

CREATE OR REPLACE FUNCTION public.iniciar_intento(p_evaluacion_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_curso uuid;
  v_permitidos smallint;
  v_matricula uuid;
  v_intento uuid;
  v_iniciado timestamptz;
  v_usados integer;
  v_siguiente smallint;
  v_fecha_inicio timestamptz;
  v_fecha_fin timestamptz;
  v_limite integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Debes iniciar sesion';
  END IF;

  SELECT curso_id, COALESCE(intentos_permitidos, 1), fecha_inicio, fecha_fin, tiempo_limite_minutos
    INTO v_curso, v_permitidos, v_fecha_inicio, v_fecha_fin, v_limite
  FROM evaluaciones
  WHERE id = p_evaluacion_id AND estado = 'publicado';

  IF v_curso IS NULL THEN
    RAISE EXCEPTION 'Evaluacion no disponible';
  END IF;

  IF v_fecha_inicio IS NOT NULL AND NOW() < v_fecha_inicio THEN
    RAISE EXCEPTION 'La evaluacion aun no esta abierta';
  END IF;

  IF v_fecha_fin IS NOT NULL AND NOW() > v_fecha_fin THEN
    RAISE EXCEPTION 'La evaluacion ya cerro';
  END IF;

  SELECT id INTO v_matricula
  FROM matriculas
  WHERE user_id = v_uid AND curso_id = v_curso AND estado = 'activa'
  ORDER BY created_at DESC
  LIMIT 1;

  IF v_matricula IS NULL THEN
    RAISE EXCEPTION 'No tienes matricula activa en este curso';
  END IF;

  SELECT id, iniciado_at INTO v_intento, v_iniciado
  FROM intentos_evaluacion
  WHERE evaluacion_id = p_evaluacion_id AND matricula_id = v_matricula AND estado = 'en_curso'
  ORDER BY iniciado_at DESC
  LIMIT 1;

  IF v_intento IS NOT NULL THEN
    -- Un intento abierto que ya supero el tiempo limite se cierra con 0 para
    -- que no pueda reanudarse indefinidamente.
    IF v_limite IS NOT NULL
       AND v_iniciado IS NOT NULL
       AND NOW() > v_iniciado + (v_limite || ' minutes')::interval THEN
      UPDATE intentos_evaluacion
        SET estado = 'calificado',
            entregado_at = NOW(),
            calificado_at = NOW(),
            nota_final = 0
        WHERE id = v_intento;
      v_intento := NULL;
    ELSE
      RETURN v_intento;
    END IF;
  END IF;

  SELECT count(*), COALESCE(MAX(numero_intento), 0) + 1
    INTO v_usados, v_siguiente
  FROM intentos_evaluacion
  WHERE evaluacion_id = p_evaluacion_id AND matricula_id = v_matricula;

  IF v_permitidos > 0 AND v_usados >= v_permitidos THEN
    RAISE EXCEPTION 'Ya usaste los intentos permitidos para esta evaluacion';
  END IF;

  INSERT INTO intentos_evaluacion (evaluacion_id, matricula_id, numero_intento, estado)
  VALUES (p_evaluacion_id, v_matricula, v_siguiente, 'en_curso')
  RETURNING id INTO v_intento;

  RETURN v_intento;
END;
$$;

CREATE OR REPLACE FUNCTION public.obtener_preguntas_intento(p_intento_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_propietario boolean;
BEGIN
  SELECT EXISTS (
    SELECT 1
    FROM intentos_evaluacion i
    JOIN matriculas m ON m.id = i.matricula_id
    WHERE i.id = p_intento_id AND m.user_id = auth.uid()
  ) INTO v_propietario;

  IF NOT COALESCE(v_propietario, false) THEN
    RAISE EXCEPTION 'Intento no encontrado';
  END IF;

  RETURN COALESCE((
    SELECT jsonb_agg(pregunta_json ORDER BY orden)
    FROM (
      SELECT q.orden, jsonb_build_object(
        'id', q.id,
        'enunciado', q.enunciado,
        'tipo', q.tipo,
        'puntaje', q.puntaje,
        'opciones', CASE
          WHEN q.tipo IN ('opcion_multiple', 'verdadero_falso') THEN COALESCE((
            SELECT jsonb_agg(jsonb_build_object('id', o.id, 'texto', o.texto) ORDER BY o.orden)
            FROM opciones_respuesta o
            WHERE o.pregunta_id = q.id
          ), '[]'::jsonb)
          ELSE '[]'::jsonb
        END
      ) AS pregunta_json
      FROM preguntas q
      JOIN intentos_evaluacion i ON i.evaluacion_id = q.evaluacion_id
      WHERE i.id = p_intento_id
    ) sub
  ), '[]'::jsonb);
END;
$$;

-- ---------------------------------------------------------------------------
-- Calificacion de respuestas abiertas por cobertura de conceptos clave.
-- La respuesta esperada se guarda como opcion correcta de la pregunta.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.normalizar_texto(p_texto text)
RETURNS text
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT translate(
    lower(coalesce(p_texto, '')),
    'áéíóúüñàèìòùâêîôûäëïöü',
    'aeiouunaeiouaeiouaeiou'
  )
$$;

CREATE OR REPLACE FUNCTION public.cobertura_conceptos(p_respuesta text, p_esperado text)
RETURNS numeric
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  v_resp text := public.normalizar_texto(p_respuesta);
  v_palabras text[];
  v_token text;
  v_total integer := 0;
  v_match integer := 0;
BEGIN
  IF btrim(v_resp) = '' THEN
    RETURN 0;
  END IF;

  v_palabras := regexp_split_to_array(public.normalizar_texto(p_esperado), '[^a-z0-9]+');

  FOREACH v_token IN ARRAY v_palabras LOOP
    IF length(v_token) >= 4
       AND v_token NOT IN (
         'para','como','este','esta','estos','estas','desde','entre','sobre','segun',
         'donde','cuando','porque','tambien','debe','deben','puede','pueden','todo',
         'toda','todos','todas','otro','otra','mas','menos','solo','cada','ante',
         'bajo','contra','hacia','hasta','mediante','durante','sino','ellos','ellas'
       ) THEN
      v_total := v_total + 1;
      IF position(v_token in v_resp) > 0 THEN
        v_match := v_match + 1;
      END IF;
    END IF;
  END LOOP;

  IF v_total = 0 THEN
    RETURN CASE WHEN v_resp = public.normalizar_texto(btrim(p_esperado)) THEN 1 ELSE 0 END;
  END IF;

  RETURN round(v_match::numeric / v_total, 3);
END;
$$;

CREATE OR REPLACE FUNCTION public.entregar_intento(p_intento_id uuid, p_respuestas jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_eval uuid;
  v_estado text;
  v_iniciado timestamptz;
  v_limite integer;
  v_fecha_fin timestamptz;
  v_total numeric := 0;
  v_obtenido numeric := 0;
  v_pendientes integer := 0;
  v_correctas integer := 0;
  v_respondidas integer := 0;
  v_pregunta record;
  v_valor text;
  v_esperado text;
  v_puntaje numeric;
  v_nota numeric;
  v_total_preguntas integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Debes iniciar sesion';
  END IF;

  SELECT i.evaluacion_id, i.estado, i.iniciado_at, e.tiempo_limite_minutos, e.fecha_fin
    INTO v_eval, v_estado, v_iniciado, v_limite, v_fecha_fin
  FROM intentos_evaluacion i
  JOIN matriculas m ON m.id = i.matricula_id
  JOIN evaluaciones e ON e.id = i.evaluacion_id
  WHERE i.id = p_intento_id AND m.user_id = v_uid;

  IF v_eval IS NULL THEN
    RAISE EXCEPTION 'Intento no encontrado';
  END IF;

  IF v_estado <> 'en_curso' THEN
    RAISE EXCEPTION 'Este intento ya fue entregado';
  END IF;

  IF v_fecha_fin IS NOT NULL AND NOW() > v_fecha_fin THEN
    RAISE EXCEPTION 'La evaluacion ya cerro';
  END IF;

  -- Dos minutos de gracia para absorber la latencia del autoenvio.
  IF v_limite IS NOT NULL
     AND v_iniciado IS NOT NULL
     AND NOW() > v_iniciado + (v_limite || ' minutes')::interval + interval '2 minutes' THEN
    RAISE EXCEPTION 'El tiempo limite de la evaluacion ya vencio';
  END IF;

  DELETE FROM respuestas WHERE intento_id = p_intento_id;

  FOR v_pregunta IN
    SELECT q.id, q.tipo, q.puntaje
    FROM preguntas q
    WHERE q.evaluacion_id = v_eval
    ORDER BY q.orden
  LOOP
    v_valor := NULLIF(btrim(COALESCE(p_respuestas ->> v_pregunta.id::text, '')), '');
    v_puntaje := NULL;

    IF v_valor IS NOT NULL THEN
      v_respondidas := v_respondidas + 1;

      IF v_pregunta.tipo IN ('opcion_multiple', 'verdadero_falso')
         AND v_valor ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
        SELECT CASE WHEN o.es_correcta THEN v_pregunta.puntaje ELSE 0 END
          INTO v_puntaje
        FROM opciones_respuesta o
        WHERE o.id = v_valor::uuid AND o.pregunta_id = v_pregunta.id;
      ELSIF v_pregunta.tipo = 'respuesta_corta' THEN
        SELECT o.texto INTO v_esperado
        FROM opciones_respuesta o
        WHERE o.pregunta_id = v_pregunta.id AND o.es_correcta
        ORDER BY o.orden
        LIMIT 1;

        IF v_esperado IS NOT NULL THEN
          v_puntaje := CASE
            WHEN public.cobertura_conceptos(v_valor, v_esperado) >= 0.34 THEN v_pregunta.puntaje
            ELSE 0
          END;
        END IF;
      END IF;
    END IF;

    -- Las preguntas objetivas sin respuesta o con una opcion invalida valen 0.
    -- Solo las preguntas abiertas quedan pendientes de revision docente.
    IF v_puntaje IS NULL AND v_pregunta.tipo IN ('opcion_multiple', 'verdadero_falso') THEN
      v_puntaje := 0;
    END IF;

    IF v_puntaje IS NULL THEN
      v_pendientes := v_pendientes + 1;
    ELSE
      v_obtenido := v_obtenido + v_puntaje;
      IF v_puntaje > 0 THEN
        v_correctas := v_correctas + 1;
      END IF;
    END IF;

    v_total := v_total + v_pregunta.puntaje;

    INSERT INTO respuestas (intento_id, pregunta_id, respuesta_json, puntaje_obtenido)
    VALUES (p_intento_id, v_pregunta.id, jsonb_build_object('valor', v_valor), v_puntaje);
  END LOOP;

  SELECT count(*) INTO v_total_preguntas FROM preguntas WHERE evaluacion_id = v_eval;

  IF v_pendientes > 0 THEN
    UPDATE intentos_evaluacion
      SET estado = 'entregado', entregado_at = NOW()
      WHERE id = p_intento_id;

    RETURN jsonb_build_object(
      'estado', 'entregado',
      'nota_final', NULL,
      'pendientes', v_pendientes,
      'total_preguntas', v_total_preguntas
    );
  END IF;

  v_nota := CASE WHEN v_total > 0 THEN round((v_obtenido / v_total) * 100, 2) ELSE 0 END;

  UPDATE intentos_evaluacion
    SET estado = 'calificado',
        entregado_at = NOW(),
        calificado_at = NOW(),
        nota_final = v_nota
    WHERE id = p_intento_id;

  RETURN jsonb_build_object(
    'estado', 'calificado',
    'nota_final', v_nota,
    'correctas', v_correctas,
    'total_preguntas', v_total_preguntas,
    'pendientes', 0
  );
END;
$$;

-- Detalle del intento para el estudiante: resuelve el texto de la opcion
-- elegida (el cliente nunca lee opciones_respuesta) y no expone es_correcta.
CREATE OR REPLACE FUNCTION public.obtener_resultado_intento(p_intento_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_eval uuid;
  v_nota numeric;
  v_estado text;
  v_mostrar boolean;
  v_detalle jsonb;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Debes iniciar sesion';
  END IF;

  SELECT i.evaluacion_id, i.nota_final, i.estado, COALESCE(e.mostrar_respuestas_despues, false)
    INTO v_eval, v_nota, v_estado, v_mostrar
  FROM intentos_evaluacion i
  JOIN matriculas m ON m.id = i.matricula_id
  JOIN evaluaciones e ON e.id = i.evaluacion_id
  WHERE i.id = p_intento_id AND m.user_id = v_uid;

  IF v_eval IS NULL THEN
    RAISE EXCEPTION 'Intento no encontrado';
  END IF;

  IF NOT v_mostrar THEN
    RETURN jsonb_build_object('nota', v_nota, 'estado', v_estado, 'respuestas', '[]'::jsonb);
  END IF;

  SELECT COALESCE(jsonb_agg(detalle ORDER BY orden), '[]'::jsonb)
    INTO v_detalle
  FROM (
    SELECT
      q.orden,
      jsonb_build_object(
        'pregunta', q.enunciado,
        'tipo', q.tipo,
        'puntaje', q.puntaje,
        'obtenido', r.puntaje_obtenido,
        'respuesta', CASE
          WHEN q.tipo IN ('opcion_multiple', 'verdadero_falso') THEN (
            SELECT o.texto FROM opciones_respuesta o
            WHERE o.id = (r.respuesta_json ->> 'valor')::uuid
          )
          ELSE r.respuesta_json ->> 'valor'
        END,
        'esperada', CASE
          WHEN q.tipo IN ('opcion_multiple', 'verdadero_falso') THEN (
            SELECT o.texto FROM opciones_respuesta o
            WHERE o.pregunta_id = q.id AND o.es_correcta
            ORDER BY o.orden LIMIT 1
          )
          ELSE CASE WHEN v_mostrar THEN q.explicacion END
        END,
        'explicacion', q.explicacion
      ) AS detalle
    FROM respuestas r
    JOIN preguntas q ON q.id = r.pregunta_id
    WHERE r.intento_id = p_intento_id
  ) s;

  RETURN jsonb_build_object('nota', v_nota, 'estado', v_estado, 'respuestas', v_detalle);
END;
$$;

REVOKE ALL ON FUNCTION public.normalizar_texto(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.cobertura_conceptos(text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.obtener_resultado_intento(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.iniciar_intento(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.obtener_preguntas_intento(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.entregar_intento(uuid, jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.obtener_resultado_intento(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.iniciar_intento(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.obtener_preguntas_intento(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.entregar_intento(uuid, jsonb) TO authenticated;

-- ============================================
-- 005 - CALIFICACION DE RESPUESTAS ABIERTAS
-- ============================================

-- ============================================
-- CALIFICACION AUTOMATICA DE RESPUESTAS ABIERTAS
-- ============================================
-- Las autoevaluaciones incluyen preguntas de respuesta corta. Para que el
-- estudiante reciba una nota al entregar (en vez de quedar todo pendiente),
-- se califica por cobertura de conceptos clave contra la respuesta esperada
-- guardada en opciones_respuesta (es_correcta = true).
--
-- Las preguntas sin respuesta esperada configurada quedan en revision docente.

CREATE OR REPLACE FUNCTION public.normalizar_texto(p_texto text)
RETURNS text
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT translate(
    lower(coalesce(p_texto, '')),
    'áéíóúüñàèìòùâêîôûäëïöü',
    'aeiouunaeiouaeiouaeiou'
  )
$$;

CREATE OR REPLACE FUNCTION public.cobertura_conceptos(p_respuesta text, p_esperado text)
RETURNS numeric
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
  v_resp text := public.normalizar_texto(p_respuesta);
  v_palabras text[];
  v_token text;
  v_total integer := 0;
  v_match integer := 0;
BEGIN
  IF btrim(v_resp) = '' THEN
    RETURN 0;
  END IF;

  v_palabras := regexp_split_to_array(public.normalizar_texto(p_esperado), '[^a-z0-9]+');

  FOREACH v_token IN ARRAY v_palabras LOOP
    IF length(v_token) >= 4
       AND v_token NOT IN (
         'para','como','este','esta','estos','estas','desde','entre','sobre','segun',
         'donde','cuando','porque','tambien','debe','deben','puede','pueden','todo',
         'toda','todos','todas','otro','otra','mas','menos','solo','cada','ante',
         'bajo','contra','hacia','hasta','mediante','durante','sino','ellos','ellas'
       ) THEN
      v_total := v_total + 1;
      IF position(v_token in v_resp) > 0 THEN
        v_match := v_match + 1;
      END IF;
    END IF;
  END LOOP;

  IF v_total = 0 THEN
    RETURN CASE WHEN v_resp = public.normalizar_texto(btrim(p_esperado)) THEN 1 ELSE 0 END;
  END IF;

  RETURN round(v_match::numeric / v_total, 3);
END;
$$;

CREATE OR REPLACE FUNCTION public.entregar_intento(p_intento_id uuid, p_respuestas jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_eval uuid;
  v_estado text;
  v_iniciado timestamptz;
  v_limite integer;
  v_fecha_fin timestamptz;
  v_total numeric := 0;
  v_obtenido numeric := 0;
  v_pendientes integer := 0;
  v_correctas integer := 0;
  v_respondidas integer := 0;
  v_pregunta record;
  v_valor text;
  v_esperado text;
  v_puntaje numeric;
  v_nota numeric;
  v_total_preguntas integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Debes iniciar sesion';
  END IF;

  SELECT i.evaluacion_id, i.estado, i.iniciado_at, e.tiempo_limite_minutos, e.fecha_fin
    INTO v_eval, v_estado, v_iniciado, v_limite, v_fecha_fin
  FROM intentos_evaluacion i
  JOIN matriculas m ON m.id = i.matricula_id
  JOIN evaluaciones e ON e.id = i.evaluacion_id
  WHERE i.id = p_intento_id AND m.user_id = v_uid;

  IF v_eval IS NULL THEN
    RAISE EXCEPTION 'Intento no encontrado';
  END IF;

  IF v_estado <> 'en_curso' THEN
    RAISE EXCEPTION 'Este intento ya fue entregado';
  END IF;

  IF v_fecha_fin IS NOT NULL AND NOW() > v_fecha_fin THEN
    RAISE EXCEPTION 'La evaluacion ya cerro';
  END IF;

  -- Dos minutos de gracia para absorber la latencia del autoenvio.
  IF v_limite IS NOT NULL
     AND v_iniciado IS NOT NULL
     AND NOW() > v_iniciado + (v_limite || ' minutes')::interval + interval '2 minutes' THEN
    RAISE EXCEPTION 'El tiempo limite de la evaluacion ya vencio';
  END IF;

  DELETE FROM respuestas WHERE intento_id = p_intento_id;

  FOR v_pregunta IN
    SELECT q.id, q.tipo, q.puntaje
    FROM preguntas q
    WHERE q.evaluacion_id = v_eval
    ORDER BY q.orden
  LOOP
    v_valor := NULLIF(btrim(COALESCE(p_respuestas ->> v_pregunta.id::text, '')), '');
    v_puntaje := NULL;
    v_esperado := NULL;

    IF v_valor IS NOT NULL THEN
      v_respondidas := v_respondidas + 1;

      IF v_pregunta.tipo IN ('opcion_multiple', 'verdadero_falso')
         AND v_valor ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
        SELECT CASE WHEN o.es_correcta THEN v_pregunta.puntaje ELSE 0 END
          INTO v_puntaje
        FROM opciones_respuesta o
        WHERE o.id = v_valor::uuid AND o.pregunta_id = v_pregunta.id;
      ELSIF v_pregunta.tipo = 'respuesta_corta' THEN
        SELECT o.texto INTO v_esperado
        FROM opciones_respuesta o
        WHERE o.pregunta_id = v_pregunta.id AND o.es_correcta
        ORDER BY o.orden
        LIMIT 1;

        IF v_esperado IS NOT NULL THEN
          v_puntaje := CASE
            WHEN public.cobertura_conceptos(v_valor, v_esperado) >= 0.34 THEN v_pregunta.puntaje
            ELSE 0
          END;
        END IF;
      END IF;
    END IF;

    -- Las preguntas objetivas sin respuesta o con una opcion invalida valen 0.
    -- Solo las preguntas abiertas quedan pendientes de revision docente.
    IF v_puntaje IS NULL AND v_pregunta.tipo IN ('opcion_multiple', 'verdadero_falso') THEN
      v_puntaje := 0;
    END IF;

    IF v_puntaje IS NULL THEN
      v_pendientes := v_pendientes + 1;
    ELSE
      v_obtenido := v_obtenido + v_puntaje;
      IF v_puntaje > 0 THEN
        v_correctas := v_correctas + 1;
      END IF;
    END IF;

    v_total := v_total + v_pregunta.puntaje;

    INSERT INTO respuestas (intento_id, pregunta_id, respuesta_json, puntaje_obtenido)
    VALUES (p_intento_id, v_pregunta.id, jsonb_build_object('valor', v_valor), v_puntaje);
  END LOOP;

  SELECT count(*) INTO v_total_preguntas FROM preguntas WHERE evaluacion_id = v_eval;

  IF v_pendientes > 0 THEN
    UPDATE intentos_evaluacion
      SET estado = 'entregado', entregado_at = NOW()
      WHERE id = p_intento_id;

    RETURN jsonb_build_object(
      'estado', 'entregado',
      'nota_final', NULL,
      'pendientes', v_pendientes,
      'total_preguntas', v_total_preguntas
    );
  END IF;

  v_nota := CASE WHEN v_total > 0 THEN round((v_obtenido / v_total) * 100, 2) ELSE 0 END;

  UPDATE intentos_evaluacion
    SET estado = 'calificado',
        entregado_at = NOW(),
        calificado_at = NOW(),
        nota_final = v_nota
    WHERE id = p_intento_id;

  RETURN jsonb_build_object(
    'estado', 'calificado',
    'nota_final', v_nota,
    'correctas', v_correctas,
    'total_preguntas', v_total_preguntas,
    'pendientes', 0
  );
END;
$$;

REVOKE ALL ON FUNCTION public.normalizar_texto(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.cobertura_conceptos(text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.entregar_intento(uuid, jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.entregar_intento(uuid, jsonb) TO authenticated;

-- ============================================================
-- EVALUACIONES OBJETIVAS: 20 PREGUNTAS POR MÓDULO
-- ============================================================
-- Se aplica al final para reemplazar las preguntas abiertas de los seeds
-- anteriores. Es idempotente.

-- Módulo 1: Fundamentos
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 1
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 1';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué define la condición de atleta natural en el culturismo natural?', 'opcion_multiple', 1, 1, 'La condición natural depende de reglas y controles, no de la apariencia.'),
  (v_eval_id, '¿Cuál de estos es un criterio de juicio en competición?', 'opcion_multiple', 1, 2, 'Los criterios incluyen muscularidad, proporción, simetría, condición y presentación.'),
  (v_eval_id, '¿Qué es la sobrecarga progresiva?', 'opcion_multiple', 1, 3, 'El estímulo debe aumentar de forma gradual y controlada.'),
  (v_eval_id, 'El principio de especificidad implica que…', 'opcion_multiple', 1, 4, 'El entrenamiento debe orientarse al objetivo del atleta.'),
  (v_eval_id, 'La individualización consiste en…', 'opcion_multiple', 1, 5, 'Cada atleta responde de forma distinta al mismo estímulo.'),
  (v_eval_id, '¿Cuál NO corresponde al rol del entrenador?', 'opcion_multiple', 1, 6, 'El entrenador no diagnostica ni prescribe medicamentos; deriva.'),
  (v_eval_id, '¿Para qué sirve registrar cargas y resultados?', 'opcion_multiple', 1, 7, 'El registro permite tomar decisiones basadas en datos.'),
  (v_eval_id, 'La consistencia y la adherencia significan…', 'opcion_multiple', 1, 8, 'La adherencia sostiene los resultados a largo plazo.'),
  (v_eval_id, 'La apariencia física de un atleta…', 'opcion_multiple', 1, 9, 'La condición natural se verifica con reglas y controles.'),
  (v_eval_id, 'El objetivo principal de la evaluación inicial es…', 'opcion_multiple', 1, 10, 'La evaluación inicial define el punto de partida y los objetivos.'),
  (v_eval_id, 'Si un atleta no progresa durante varias semanas, lo primero es…', 'opcion_multiple', 1, 11, 'Primero se diagnostica; luego se ajusta una variable.'),
  (v_eval_id, 'La recuperación se considera…', 'opcion_multiple', 1, 12, 'La adaptación ocurre con descanso adecuado.'),
  (v_eval_id, 'La apariencia física demuestra que una persona compite sin sustancias prohibidas.', 'verdadero_falso', 1, 13, 'Falso. La apariencia no acredita el cumplimiento antidopaje.'),
  (v_eval_id, 'La sobrecarga progresiva puede lograrse aumentando repeticiones, carga o mejorando la técnica.', 'verdadero_falso', 1, 14, 'Verdadero. Hay varias formas de progresar.'),
  (v_eval_id, 'Todos los atletas deben seguir exactamente la misma rutina.', 'verdadero_falso', 1, 15, 'Falso. El plan se individualiza.'),
  (v_eval_id, 'El principio de especificidad indica que el entrenamiento debe orientarse al objetivo del atleta.', 'verdadero_falso', 1, 16, 'Verdadero. Las adaptaciones dependen del estímulo.'),
  (v_eval_id, 'El entrenador puede diagnosticar lesiones y recetar medicamentos.', 'verdadero_falso', 1, 17, 'Falso. Eso excede su alcance profesional.'),
  (v_eval_id, 'La consistencia y la adherencia influyen en los resultados.', 'verdadero_falso', 1, 18, 'Verdadero. Sostener el plan es clave.'),
  (v_eval_id, 'Los criterios de juicio incluyen muscularidad, proporción y simetría.', 'verdadero_falso', 1, 19, 'Verdadero. Son criterios centrales del culturismo.'),
  (v_eval_id, 'El registro de cargas es opcional y no aporta a la planificación.', 'verdadero_falso', 1, 20, 'Falso. El registro permite ajustar el plan con datos.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'La apariencia física y la definición muscular'::text, FALSE::boolean, 1::int),
    (1, 'El cumplimiento de reglas y controles antidopaje de la organización', TRUE, 2),
    (1, 'El peso corporal en competencia', FALSE, 3),
    (1, 'La edad del atleta', FALSE, 4),
    (2, 'Estatura', FALSE, 1),
    (2, 'Simetría', TRUE, 2),
    (2, 'Color de piel', FALSE, 3),
    (2, 'Experiencia previa', FALSE, 4),
    (3, 'Entrenar siempre al fallo', FALSE, 1),
    (3, 'Aumentar gradualmente el estímulo mediante carga, repeticiones, técnica o volumen', TRUE, 2),
    (3, 'Cambiar de rutina cada semana', FALSE, 3),
    (3, 'Reducir el descanso al mínimo', FALSE, 4),
    (4, 'Cualquier ejercicio produce la misma adaptación', FALSE, 1),
    (4, 'Las adaptaciones dependen del tipo de estímulo y del objetivo', TRUE, 2),
    (4, 'Solo importa la carga', FALSE, 3),
    (4, 'El entrenamiento debe ser idéntico para todos', FALSE, 4),
    (5, 'Aplicar el mismo plan a todos', FALSE, 1),
    (5, 'Adaptar el plan a la experiencia, edad, técnica y recuperación del atleta', TRUE, 2),
    (5, 'Entrenar sin registro', FALSE, 3),
    (5, 'Aumentar la carga en cada sesión', FALSE, 4),
    (6, 'Evaluar y planificar', FALSE, 1),
    (6, 'Enseñar técnica', FALSE, 2),
    (6, 'Prescribir medicamentos', TRUE, 3),
    (6, 'Registrar resultados', FALSE, 4),
    (7, 'Para comparar atletas', FALSE, 1),
    (7, 'Para ajustar el plan con datos objetivos', TRUE, 2),
    (7, 'Para llenar formularios', FALSE, 3),
    (7, 'Para sustituir la evaluación médica', FALSE, 4),
    (8, 'Entrenar solo cuando hay motivación', FALSE, 1),
    (8, 'Sostener el plan en el tiempo y cumplirlo', TRUE, 2),
    (8, 'Entrenar todos los días sin descanso', FALSE, 3),
    (8, 'Cambiar de objetivo cada mes', FALSE, 4),
    (9, 'Demuestra que compite sin sustancias', FALSE, 1),
    (9, 'No acredita por sí sola la condición natural', TRUE, 2),
    (9, 'Es el único criterio de juicio', FALSE, 3),
    (9, 'Sustituye los controles antidopaje', FALSE, 4),
    (10, 'Asignar una categoría', FALSE, 1),
    (10, 'Conocer al atleta y establecer un punto de partida', TRUE, 2),
    (10, 'Vender suplementos', FALSE, 3),
    (10, 'Calificar al atleta', FALSE, 4),
    (11, 'Aumentar el volumen al doble', FALSE, 1),
    (11, 'Revisar los datos, la recuperación y el plan antes de cambiar', TRUE, 2),
    (11, 'Cambiar todos los ejercicios', FALSE, 3),
    (11, 'Suspender el entrenamiento', FALSE, 4),
    (12, 'Un lujo opcional', FALSE, 1),
    (12, 'Parte del proceso de entrenamiento y adaptación', TRUE, 2),
    (12, 'Solo para atletas avanzados', FALSE, 3),
    (12, 'Lo contrario del entrenamiento', FALSE, 4),
    (13, 'Verdadero', FALSE, 1),
    (13, 'Falso', TRUE, 2),
    (14, 'Verdadero', TRUE, 1),
    (14, 'Falso', FALSE, 2),
    (15, 'Verdadero', FALSE, 1),
    (15, 'Falso', TRUE, 2),
    (16, 'Verdadero', TRUE, 1),
    (16, 'Falso', FALSE, 2),
    (17, 'Verdadero', FALSE, 1),
    (17, 'Falso', TRUE, 2),
    (18, 'Verdadero', TRUE, 1),
    (18, 'Falso', FALSE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', FALSE, 1),
    (20, 'Falso', TRUE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 2: Anatomía
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 2
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 2';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿En qué plano ocurre la flexión de codo en un curl?', 'opcion_multiple', 1, 1, 'La flexión y extensión ocurren en el plano sagital.'),
  (v_eval_id, '¿En qué plano ocurre la abducción del hombro?', 'opcion_multiple', 1, 2, 'La abducción y aducción ocurren en el plano frontal.'),
  (v_eval_id, 'Los movimientos de rotación ocurren principalmente en el plano…', 'opcion_multiple', 1, 3, 'Las rotaciones se producen en el plano transversal.'),
  (v_eval_id, 'El tendón une…', 'opcion_multiple', 1, 4, 'El tendón transmite la fuerza del músculo al hueso.'),
  (v_eval_id, 'El ligamento une…', 'opcion_multiple', 1, 5, 'El ligamento estabiliza la articulación entre huesos.'),
  (v_eval_id, '¿Cuál es el principal flexor del codo?', 'opcion_multiple', 1, 6, 'El bíceps braquial flexiona el codo y supina el antebrazo.'),
  (v_eval_id, '¿Cuál es el principal extensor del codo?', 'opcion_multiple', 1, 7, 'El tríceps braquial extiende el codo.'),
  (v_eval_id, '¿Qué músculos realizan la retracción escapular?', 'opcion_multiple', 1, 8, 'Romboides y trapecio medio/inferior retraen la escápula.'),
  (v_eval_id, '¿Cuál es el agonista principal en el press de banca?', 'opcion_multiple', 1, 9, 'El pectoral mayor es el motor principal del press de banca.'),
  (v_eval_id, 'En un curl de bíceps, ¿cuál es el antagonista?', 'opcion_multiple', 1, 10, 'El tríceps extiende el codo y se opone a la flexión.'),
  (v_eval_id, 'Un músculo estabilizador…', 'opcion_multiple', 1, 11, 'Los estabilizadores fijan segmentos para que el agonista trabaje.'),
  (v_eval_id, 'El gastrocnemio y el sóleo producen…', 'opcion_multiple', 1, 12, 'Son los principales flexores plantares del tobillo.'),
  (v_eval_id, 'El deltoides abduce el hombro.', 'verdadero_falso', 1, 13, 'Verdadero. El deltoides es un abductor del hombro.'),
  (v_eval_id, 'El dorsal ancho extiende y aduce el hombro.', 'verdadero_falso', 1, 14, 'Verdadero. Cumple ambas acciones.'),
  (v_eval_id, 'El bíceps braquial es el principal extensor del codo.', 'verdadero_falso', 1, 15, 'Falso. Es flexor; el extensor principal es el tríceps.'),
  (v_eval_id, 'La escápula solo se mueve en un plano.', 'verdadero_falso', 1, 16, 'Falso. Se eleva, desciende, protrae, retrae y rota.'),
  (v_eval_id, 'Los ligamentos conectan músculo con hueso.', 'verdadero_falso', 1, 17, 'Falso. Eso hacen los tendones; los ligamentos unen huesos.'),
  (v_eval_id, 'El cuádriceps extiende la rodilla.', 'verdadero_falso', 1, 18, 'Verdadero. Es el principal extensor de la rodilla.'),
  (v_eval_id, 'Los isquiotibiales flexionan la rodilla.', 'verdadero_falso', 1, 19, 'Verdadero. También extienden la cadera.'),
  (v_eval_id, 'Los romboides participan en la retracción escapular.', 'verdadero_falso', 1, 20, 'Verdadero. Junto con el trapecio medio.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'Sagital'::text, TRUE::boolean, 1::int),
    (1, 'Frontal', FALSE, 2),
    (1, 'Transversal', FALSE, 3),
    (1, 'Oblicuo', FALSE, 4),
    (2, 'Sagital', FALSE, 1),
    (2, 'Frontal', TRUE, 2),
    (2, 'Transversal', FALSE, 3),
    (2, 'Vertical', FALSE, 4),
    (3, 'Sagital', FALSE, 1),
    (3, 'Frontal', FALSE, 2),
    (3, 'Transversal', TRUE, 3),
    (3, 'Longitudinal', FALSE, 4),
    (4, 'Hueso con hueso', FALSE, 1),
    (4, 'Músculo con hueso', TRUE, 2),
    (4, 'Músculo con músculo', FALSE, 3),
    (4, 'Nervio con músculo', FALSE, 4),
    (5, 'Músculo con hueso', FALSE, 1),
    (5, 'Hueso con hueso', TRUE, 2),
    (5, 'Tendón con hueso', FALSE, 3),
    (5, 'Piel con músculo', FALSE, 4),
    (6, 'Tríceps braquial', FALSE, 1),
    (6, 'Bíceps braquial', TRUE, 2),
    (6, 'Deltoides anterior', FALSE, 3),
    (6, 'Dorsal ancho', FALSE, 4),
    (7, 'Bíceps braquial', FALSE, 1),
    (7, 'Braquial', FALSE, 2),
    (7, 'Tríceps braquial', TRUE, 3),
    (7, 'Pectoral mayor', FALSE, 4),
    (8, 'Serrato anterior y pectoral menor', FALSE, 1),
    (8, 'Romboides y trapecio medio/inferior', TRUE, 2),
    (8, 'Deltoides posterior y supraespinoso', FALSE, 3),
    (8, 'Dorsal ancho y redondo mayor', FALSE, 4),
    (9, 'Pectoral mayor', TRUE, 1),
    (9, 'Dorsal ancho', FALSE, 2),
    (9, 'Bíceps braquial', FALSE, 3),
    (9, 'Gastrocnemio', FALSE, 4),
    (10, 'Braquial', FALSE, 1),
    (10, 'Tríceps braquial', TRUE, 2),
    (10, 'Deltoides', FALSE, 3),
    (10, 'Romboides', FALSE, 4),
    (11, 'Produce el movimiento principal', FALSE, 1),
    (11, 'Mantiene la articulación y la posición durante el movimiento', TRUE, 2),
    (11, 'Se opone siempre al movimiento', FALSE, 3),
    (11, 'Solo actúa en reposo', FALSE, 4),
    (12, 'Flexión dorsal', FALSE, 1),
    (12, 'Flexión plantar', TRUE, 2),
    (12, 'Flexión de rodilla', FALSE, 3),
    (12, 'Rotación interna de cadera', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', TRUE, 1),
    (14, 'Falso', FALSE, 2),
    (15, 'Verdadero', FALSE, 1),
    (15, 'Falso', TRUE, 2),
    (16, 'Verdadero', FALSE, 1),
    (16, 'Falso', TRUE, 2),
    (17, 'Verdadero', FALSE, 1),
    (17, 'Falso', TRUE, 2),
    (18, 'Verdadero', TRUE, 1),
    (18, 'Falso', FALSE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', TRUE, 1),
    (20, 'Falso', FALSE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 3: Fisiología
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 3
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 3';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué neurotransmisor se libera en la unión neuromuscular?', 'opcion_multiple', 1, 1, 'La acetilcolina transmite la señal al músculo.'),
  (v_eval_id, '¿Qué ion permite la interacción entre actina y miosina?', 'opcion_multiple', 1, 2, 'El calcio liberado permite los puentes cruzados.'),
  (v_eval_id, '¿Qué molécula aporta energía directa para la contracción?', 'opcion_multiple', 1, 3, 'La contracción utiliza ATP.'),
  (v_eval_id, '¿Qué sistema predomina en un esfuerzo máximo de menos de 10 segundos?', 'opcion_multiple', 1, 4, 'El sistema de fosfágenos aporta energía rápida y breve.'),
  (v_eval_id, '¿Qué sistema predomina entre 10 segundos y 2 minutos?', 'opcion_multiple', 1, 5, 'La glucólisis predomina en esfuerzos intensos de duración media.'),
  (v_eval_id, '¿Qué sistema predomina en esfuerzos prolongados?', 'opcion_multiple', 1, 6, 'El metabolismo oxidativo sostiene esfuerzos largos.'),
  (v_eval_id, 'Los sistemas energéticos…', 'opcion_multiple', 1, 7, 'Los tres sistemas contribuyen al mismo tiempo en distinta proporción.'),
  (v_eval_id, '¿Qué vía de señalización se asocia a la hipertrofia?', 'opcion_multiple', 1, 8, 'mTORC1 participa en la síntesis proteica.'),
  (v_eval_id, '¿Cuál es el estímulo clave para la hipertrofia?', 'opcion_multiple', 1, 9, 'La tensión mecánica desencadena la respuesta adaptativa.'),
  (v_eval_id, 'La hipertrofia resulta de…', 'opcion_multiple', 1, 10, 'El balance proteico determina el crecimiento.'),
  (v_eval_id, 'Las agujetas…', 'opcion_multiple', 1, 11, 'El dolor muscular tardío no es requisito de hipertrofia.'),
  (v_eval_id, 'La fatiga central se caracteriza por…', 'opcion_multiple', 1, 12, 'La fatiga central reduce el reclutamiento y la frecuencia de disparo.'),
  (v_eval_id, 'Los tres sistemas energéticos actúan simultáneamente.', 'verdadero_falso', 1, 13, 'Verdadero. Cambia su contribución, no su presencia.'),
  (v_eval_id, 'El sistema oxidativo solo utiliza grasa.', 'verdadero_falso', 1, 14, 'Falso. También utiliza carbohidratos.'),
  (v_eval_id, 'Los picos hormonales agudos predicen por sí solos la hipertrofia.', 'verdadero_falso', 1, 15, 'Falso. La evidencia no lo respalda.'),
  (v_eval_id, 'Entrenar al fallo es obligatorio en todas las series.', 'verdadero_falso', 1, 16, 'Falso. El fallo no es obligatorio.'),
  (v_eval_id, 'La fatiga periférica ocurre distal a la placa motora.', 'verdadero_falso', 1, 17, 'Verdadero. Involucra factores dentro de la fibra muscular.'),
  (v_eval_id, 'La adaptación ocurre con descanso adecuado.', 'verdadero_falso', 1, 18, 'Verdadero. El descanso permite la recuperación y adaptación.'),
  (v_eval_id, 'El calcio es necesario para la contracción muscular.', 'verdadero_falso', 1, 19, 'Verdadero. Permite los puentes cruzados.'),
  (v_eval_id, 'La hipertrofia es el aumento del número de fibras musculares.', 'verdadero_falso', 1, 20, 'Falso. Es el aumento del tamaño de las fibras.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'Acetilcolina'::text, TRUE::boolean, 1::int),
    (1, 'Dopamina', FALSE, 2),
    (1, 'Serotonina', FALSE, 3),
    (1, 'Adrenalina', FALSE, 4),
    (2, 'Sodio', FALSE, 1),
    (2, 'Potasio', FALSE, 2),
    (2, 'Calcio', TRUE, 3),
    (2, 'Cloro', FALSE, 4),
    (3, 'ATP', TRUE, 1),
    (3, 'Creatina', FALSE, 2),
    (3, 'Glucosa', FALSE, 3),
    (3, 'Lactato', FALSE, 4),
    (4, 'Fosfágenos', TRUE, 1),
    (4, 'Glucólisis', FALSE, 2),
    (4, 'Oxidativo', FALSE, 3),
    (4, 'Lipólisis', FALSE, 4),
    (5, 'Fosfágenos', FALSE, 1),
    (5, 'Glucólisis', TRUE, 2),
    (5, 'Oxidativo', FALSE, 3),
    (5, 'Lipólisis', FALSE, 4),
    (6, 'Fosfágenos', FALSE, 1),
    (6, 'Glucólisis', FALSE, 2),
    (6, 'Oxidativo', TRUE, 3),
    (6, 'Creatina', FALSE, 4),
    (7, 'Actúan uno a la vez', FALSE, 1),
    (7, 'Actúan simultáneamente con distinta contribución', TRUE, 2),
    (7, 'Solo funcionan en reposo', FALSE, 3),
    (7, 'Nunca se combinan', FALSE, 4),
    (8, 'mTORC1', TRUE, 1),
    (8, 'AMPK', FALSE, 2),
    (8, 'Calpaína', FALSE, 3),
    (8, 'Miostatina', FALSE, 4),
    (9, 'Tensión mecánica', TRUE, 1),
    (9, 'Volumen de orina', FALSE, 2),
    (9, 'Frecuencia cardiaca', FALSE, 3),
    (9, 'Temperatura ambiental', FALSE, 4),
    (10, 'El balance entre síntesis y degradación proteica', TRUE, 1),
    (10, 'El aumento del número de huesos', FALSE, 2),
    (10, 'La reducción del tejido conectivo', FALSE, 3),
    (10, 'La disminución de la masa muscular', FALSE, 4),
    (11, 'Son requisito para crecer', FALSE, 1),
    (11, 'No son requisito para crecer', TRUE, 2),
    (11, 'Indican siempre lesión', FALSE, 3),
    (11, 'Solo aparecen con estiramientos', FALSE, 4),
    (12, 'Reducción de la salida neural', TRUE, 1),
    (12, 'Fallo distal a la placa motora', FALSE, 2),
    (12, 'Acumulación de calcio en el sarcómero', FALSE, 3),
    (12, 'Aumento de la fuerza', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', FALSE, 1),
    (14, 'Falso', TRUE, 2),
    (15, 'Verdadero', FALSE, 1),
    (15, 'Falso', TRUE, 2),
    (16, 'Verdadero', FALSE, 1),
    (16, 'Falso', TRUE, 2),
    (17, 'Verdadero', TRUE, 1),
    (17, 'Falso', FALSE, 2),
    (18, 'Verdadero', TRUE, 1),
    (18, 'Falso', FALSE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', FALSE, 1),
    (20, 'Falso', TRUE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 4: Biomecánica
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 4
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 4';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, 'El torque se calcula como…', 'opcion_multiple', 1, 1, 'Torque = fuerza × distancia perpendicular al eje.'),
  (v_eval_id, 'En un curl, el torque es máximo cuando el antebrazo está…', 'opcion_multiple', 1, 2, 'El brazo de momento es máximo con el antebrazo horizontal.'),
  (v_eval_id, 'En la sentadilla, los pies deben…', 'opcion_multiple', 1, 3, 'Un apoyo estable mejora el control y la transmisión de fuerza.'),
  (v_eval_id, 'El peso muerto rumano se caracteriza por…', 'opcion_multiple', 1, 4, 'La bisagra de cadera y la barra cerca reducen la carga lumbar.'),
  (v_eval_id, 'En el press de banca se debe mantener…', 'opcion_multiple', 1, 5, 'La estabilidad de escápula y pies es básica para la técnica.'),
  (v_eval_id, 'En el remo es correcto…', 'opcion_multiple', 1, 6, 'El impulso del tronco traslada el trabajo y aumenta el riesgo.'),
  (v_eval_id, 'En el jalón se debe…', 'opcion_multiple', 1, 7, 'El control del tronco evita compensaciones.'),
  (v_eval_id, 'Según la evidencia sobre rango de movimiento, conviene…', 'opcion_multiple', 1, 8, 'Los rangos amplios y la posición de estiramiento favorecen la hipertrofia.'),
  (v_eval_id, 'La profundidad de la sentadilla debe…', 'opcion_multiple', 1, 9, 'La profundidad se individualiza según movilidad y control.'),
  (v_eval_id, 'Mantener la barra cerca del cuerpo en el peso muerto rumano…', 'opcion_multiple', 1, 10, 'Menor brazo de momento implica menos torque lumbar.'),
  (v_eval_id, 'Si aparece dolor lumbar en el peso muerto rumano, lo primero es…', 'opcion_multiple', 1, 11, 'El dolor exige revisar técnica y derivar si persiste.'),
  (v_eval_id, 'El ancho de agarre en el press de banca…', 'opcion_multiple', 1, 12, 'El agarre modifica el recorrido y la participación muscular.'),
  (v_eval_id, 'El torque depende de la fuerza y del brazo de momento.', 'verdadero_falso', 1, 13, 'Verdadero. Es el producto de ambos.'),
  (v_eval_id, 'En la sentadilla, las rodillas deben mantenerse alineadas con los pies.', 'verdadero_falso', 1, 14, 'Verdadero. Mejora el control y reduce el riesgo.'),
  (v_eval_id, 'En el peso muerto rumano la barra debe alejarse del cuerpo.', 'verdadero_falso', 1, 15, 'Falso. Debe mantenerse cerca.'),
  (v_eval_id, 'En el press de banca los pies deben estar apoyados y estables.', 'verdadero_falso', 1, 16, 'Verdadero. La base mejora la estabilidad.'),
  (v_eval_id, 'Los rangos parciales siempre son superiores a los completos.', 'verdadero_falso', 1, 17, 'Falso. Depende del objetivo y del ejercicio.'),
  (v_eval_id, 'En el remo es correcto usar impulso del tronco para mover más peso.', 'verdadero_falso', 1, 18, 'Falso. Se debe evitar el impulso.'),
  (v_eval_id, 'La posición alargada (stretch) parece importante para la hipertrofia.', 'verdadero_falso', 1, 19, 'Verdadero. La evidencia favorece rangos amplios.'),
  (v_eval_id, 'La técnica debe ajustarse a las proporciones del atleta.', 'verdadero_falso', 1, 20, 'Verdadero. No existe una única técnica universal.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'Fuerza × velocidad'::text, FALSE::boolean, 1::int),
    (1, 'Fuerza × brazo de momento', TRUE, 2),
    (1, 'Masa × gravedad', FALSE, 3),
    (1, 'Potencia × tiempo', FALSE, 4),
    (2, 'Vertical', FALSE, 1),
    (2, 'Horizontal', TRUE, 2),
    (2, 'A 45°', FALSE, 3),
    (2, 'Totalmente extendido', FALSE, 4),
    (3, 'Estar juntos y sin apoyo', FALSE, 1),
    (3, 'Tener apoyo estable y distribuido', TRUE, 2),
    (3, 'Apoyarse solo en las puntas', FALSE, 3),
    (3, 'Levantar los talones', FALSE, 4),
    (4, 'Bisagra de cadera con la barra cerca del cuerpo', TRUE, 1),
    (4, 'Flexión lumbar con la barra lejos', FALSE, 2),
    (4, 'Extensión de rodilla sin cadera', FALSE, 3),
    (4, 'Rotación de tronco', FALSE, 4),
    (5, 'Estabilidad escapular y pies apoyados', TRUE, 1),
    (5, 'La cadera levantada del banco', FALSE, 2),
    (5, 'Los codos abiertos a 90° siempre', FALSE, 3),
    (5, 'Rebote de la barra en el pecho', FALSE, 4),
    (6, 'Impulsar el tronco para mover más peso', FALSE, 1),
    (6, 'Evitar el impulso del tronco y controlar la trayectoria', TRUE, 2),
    (6, 'Redondear la espalda', FALSE, 3),
    (6, 'Tirar solo con los brazos sin retraer la escápula', FALSE, 4),
    (7, 'Controlar el tronco y evitar tirones', TRUE, 1),
    (7, 'Balancearse para ayudar', FALSE, 2),
    (7, 'Soltar la barra de golpe', FALSE, 3),
    (7, 'Tirar siempre por detrás de la nuca', FALSE, 4),
    (8, 'Usar solo rangos parciales', FALSE, 1),
    (8, 'Usar rangos amplios, con énfasis en la posición alargada', TRUE, 2),
    (8, 'Hacer solo media repetición', FALSE, 3),
    (8, 'Ignorar el rango', FALSE, 4),
    (9, 'Ser máxima para todos', FALSE, 1),
    (9, 'Ajustarse a las proporciones, el control y el objetivo', TRUE, 2),
    (9, 'Ser solo un cuarto de recorrido', FALSE, 3),
    (9, 'No importar', FALSE, 4),
    (10, 'Aumenta el brazo de momento', FALSE, 1),
    (10, 'Reduce el brazo de momento y la carga lumbar', TRUE, 2),
    (10, 'No influye', FALSE, 3),
    (10, 'Mejora solo el agarre', FALSE, 4),
    (11, 'Aumentar la carga', FALSE, 1),
    (11, 'Revisar la bisagra de cadera y el control antes de continuar', TRUE, 2),
    (11, 'Ignorarlo', FALSE, 3),
    (11, 'Hacer más repeticiones', FALSE, 4),
    (12, 'No influye', FALSE, 1),
    (12, 'Afecta el recorrido y la demanda muscular', TRUE, 2),
    (12, 'Solo importa en competencia', FALSE, 3),
    (12, 'Debe ser siempre muy estrecho', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', TRUE, 1),
    (14, 'Falso', FALSE, 2),
    (15, 'Verdadero', FALSE, 1),
    (15, 'Falso', TRUE, 2),
    (16, 'Verdadero', TRUE, 1),
    (16, 'Falso', FALSE, 2),
    (17, 'Verdadero', FALSE, 1),
    (17, 'Falso', TRUE, 2),
    (18, 'Verdadero', FALSE, 1),
    (18, 'Falso', TRUE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', TRUE, 1),
    (20, 'Falso', FALSE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 5: Hipertrofia
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 5
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 5';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué rango de repeticiones puede ser efectivo para hipertrofia?', 'opcion_multiple', 1, 1, 'Un rango amplio es efectivo si el esfuerzo es suficiente.'),
  (v_eval_id, 'Las cargas altas de 1-5 repeticiones son especialmente útiles para…', 'opcion_multiple', 1, 2, 'Las cargas altas priorizan la fuerza máxima.'),
  (v_eval_id, 'Según Schoenfeld (2017), el volumen semanal recomendado es…', 'opcion_multiple', 1, 3, '10-20 series semanales por grupo muestran buen equilibrio.'),
  (v_eval_id, 'Entrenar con RIR 1-3 frente a RIR 0 produce…', 'opcion_multiple', 1, 4, 'Acercarse al fallo sin llegar produce resultados similares.'),
  (v_eval_id, 'Entrenar al fallo…', 'opcion_multiple', 1, 5, 'El fallo añade fatiga sin ser necesario.'),
  (v_eval_id, 'El descanso entre series de ejercicios compuestos suele ser…', 'opcion_multiple', 1, 6, 'Los compuestos requieren más recuperación entre series.'),
  (v_eval_id, 'Una frecuencia recomendable por grupo muscular es…', 'opcion_multiple', 1, 7, 'Repartir el volumen en 2 o más sesiones suele ser útil.'),
  (v_eval_id, '¿Cómo se puede progresar sin aumentar el peso?', 'opcion_multiple', 1, 8, 'La progresión también es de repeticiones y esfuerzo.'),
  (v_eval_id, 'Ante un estancamiento de 4 meses, lo adecuado es…', 'opcion_multiple', 1, 9, 'Se identifica la causa y se ajusta una variable a la vez.'),
  (v_eval_id, 'La periodización consiste en…', 'opcion_multiple', 1, 10, 'Distribuye objetivos y cargas en fases.'),
  (v_eval_id, 'Se progresa sin llegar al fallo cuando…', 'opcion_multiple', 1, 11, 'La técnica y el esfuerzo objetivo guían la progresión.'),
  (v_eval_id, 'Un volumen excesivo produce…', 'opcion_multiple', 1, 12, 'Más volumen no siempre es mejor.'),
  (v_eval_id, 'Las 5-30 repeticiones pueden ser efectivas si el esfuerzo es adecuado.', 'verdadero_falso', 1, 13, 'Verdadero. El rango es amplio.'),
  (v_eval_id, 'El fallo es obligatorio para la hipertrofia.', 'verdadero_falso', 1, 14, 'Falso. No es necesario.'),
  (v_eval_id, 'Más volumen siempre es mejor.', 'verdadero_falso', 1, 15, 'Falso. Existe un punto de rendimientos decrecientes.'),
  (v_eval_id, 'RIR 1-3 produce una hipertrofia similar a RIR 0.', 'verdadero_falso', 1, 16, 'Verdadero. Con menos fatiga.'),
  (v_eval_id, 'Una frecuencia de 2 veces por semana puede ser útil.', 'verdadero_falso', 1, 17, 'Verdadero. Facilita repartir el volumen.'),
  (v_eval_id, 'La progresión solo puede hacerse aumentando el peso.', 'verdadero_falso', 1, 18, 'Falso. También con repeticiones, técnica o rango.'),
  (v_eval_id, 'Los ejercicios compuestos suelen requerir más descanso.', 'verdadero_falso', 1, 19, 'Verdadero. Implican más masa muscular y fatiga.'),
  (v_eval_id, 'La respuesta al volumen es individual.', 'verdadero_falso', 1, 20, 'Verdadero. Cada atleta tolera y responde distinto.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, '1-3'::text, FALSE::boolean, 1::int),
    (1, '5-30 con RIR adecuado', TRUE, 2),
    (1, '40-60', FALSE, 3),
    (1, 'Solo 10', FALSE, 4),
    (2, 'Hipertrofia', FALSE, 1),
    (2, 'Fuerza', TRUE, 2),
    (2, 'Resistencia aeróbica', FALSE, 3),
    (2, 'Movilidad', FALSE, 4),
    (3, '3-5 series por grupo', FALSE, 1),
    (3, '10-20 series por grupo', TRUE, 2),
    (3, '30-40 series por grupo', FALSE, 3),
    (3, 'No importa', FALSE, 4),
    (4, 'Mucho menos hipertrofia', FALSE, 1),
    (4, 'Hipertrofia similar con menos fatiga', TRUE, 2),
    (4, 'Solo fuerza', FALSE, 3),
    (4, 'Ningún efecto', FALSE, 4),
    (5, 'Es obligatorio', FALSE, 1),
    (5, 'Genera más fatiga y no es obligatorio', TRUE, 2),
    (5, 'Es mejor para principiantes', FALSE, 3),
    (5, 'Reduce siempre la hipertrofia', FALSE, 4),
    (6, 'Menor que en aislamiento', FALSE, 1),
    (6, 'Mayor que en aislamiento', TRUE, 2),
    (6, 'Igual siempre', FALSE, 3),
    (6, 'Irrelevante', FALSE, 4),
    (7, '1 vez por semana', FALSE, 1),
    (7, '2 veces por semana o más', TRUE, 2),
    (7, 'Cada 15 días', FALSE, 3),
    (7, 'Solo cuando hay agujetas', FALSE, 4),
    (8, 'Aumentando repeticiones o reduciendo RIR con buena técnica', TRUE, 1),
    (8, 'Cambiando de ejercicio', FALSE, 2),
    (8, 'Entrenando más días', FALSE, 3),
    (8, 'Descansando menos', FALSE, 4),
    (9, 'Seguir igual', FALSE, 1),
    (9, 'Diagnosticar y ajustar una variable', TRUE, 2),
    (9, 'Duplicar todo el volumen', FALSE, 3),
    (9, 'Descansar un año', FALSE, 4),
    (10, 'Organizar el entrenamiento en el tiempo', TRUE, 1),
    (10, 'Entrenar sin plan', FALSE, 2),
    (10, 'Cambiar de gimnasio', FALSE, 3),
    (10, 'Hacer solo cardio', FALSE, 4),
    (11, 'Se completan las repeticiones con buena técnica y el RIR objetivo', TRUE, 1),
    (11, 'Aparece dolor', FALSE, 2),
    (11, 'El atleta termina mareado', FALSE, 3),
    (11, 'Pasa una semana', FALSE, 4),
    (12, 'Siempre mejores resultados', FALSE, 1),
    (12, 'Rendimientos decrecientes y mayor fatiga', TRUE, 2),
    (12, 'Ningún límite', FALSE, 3),
    (12, 'Mejor técnica', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', FALSE, 1),
    (14, 'Falso', TRUE, 2),
    (15, 'Verdadero', FALSE, 1),
    (15, 'Falso', TRUE, 2),
    (16, 'Verdadero', TRUE, 1),
    (16, 'Falso', FALSE, 2),
    (17, 'Verdadero', TRUE, 1),
    (17, 'Falso', FALSE, 2),
    (18, 'Verdadero', FALSE, 1),
    (18, 'Falso', TRUE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', TRUE, 1),
    (20, 'Falso', FALSE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 6: Programación
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 6
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 6';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Cuál es el primer paso para diseñar un programa?', 'opcion_multiple', 1, 1, 'Primero se conoce al atleta y su contexto.'),
  (v_eval_id, '¿Qué dato de la entrevista es relevante?', 'opcion_multiple', 1, 2, 'Esos datos condicionan el plan.'),
  (v_eval_id, '¿Qué debe incluir la estructura del plan?', 'opcion_multiple', 1, 3, 'El plan define todas las variables del entrenamiento.'),
  (v_eval_id, 'Se progresa sin fallo cuando…', 'opcion_multiple', 1, 4, 'La técnica y el esfuerzo planificado guían el avance.'),
  (v_eval_id, 'Los ajustes del plan deben hacerse…', 'opcion_multiple', 1, 5, 'La respuesta individual manda, no el calendario.'),
  (v_eval_id, 'La periodización lineal se caracteriza por…', 'opcion_multiple', 1, 6, 'Aumenta la exigencia de forma progresiva.'),
  (v_eval_id, 'La periodización ondulada se caracteriza por…', 'opcion_multiple', 1, 7, 'Alterna estímulos con mayor frecuencia.'),
  (v_eval_id, 'La periodización por bloques organiza…', 'opcion_multiple', 1, 8, 'Cada bloque persigue un objetivo concreto.'),
  (v_eval_id, 'Si el atleta solo tiene 3 días disponibles, el plan debe…', 'opcion_multiple', 1, 9, 'La adherencia depende de un plan realista.'),
  (v_eval_id, '¿Cuándo conviene cambiar un ejercicio?', 'opcion_multiple', 1, 10, 'El cambio debe tener una razón concreta.'),
  (v_eval_id, 'La adherencia mejora cuando el plan es…', 'opcion_multiple', 1, 11, 'Un plan realista se sostiene en el tiempo.'),
  (v_eval_id, 'El calentamiento sirve para…', 'opcion_multiple', 1, 12, 'Prepara el cuerpo para la sesión principal.'),
  (v_eval_id, 'La entrevista inicial incluye historial y disponibilidad.', 'verdadero_falso', 1, 13, 'Verdadero. Es parte de la evaluación inicial.'),
  (v_eval_id, 'El plan debe ser igual para todos los atletas.', 'verdadero_falso', 1, 14, 'Falso. Se individualiza.'),
  (v_eval_id, 'Se progresa solo si se completa con buena técnica.', 'verdadero_falso', 1, 15, 'Verdadero. La técnica es un criterio central.'),
  (v_eval_id, 'El fallo es obligatorio para progresar.', 'verdadero_falso', 1, 16, 'Falso. No es necesario.'),
  (v_eval_id, 'La periodización organiza el entrenamiento por fases.', 'verdadero_falso', 1, 17, 'Verdadero. Distribuye objetivos en el tiempo.'),
  (v_eval_id, 'Los ajustes deben hacerse por calendario aunque el atleta progrese.', 'verdadero_falso', 1, 18, 'Falso. Se ajusta según la respuesta.'),
  (v_eval_id, 'El equipamiento disponible condiciona el plan.', 'verdadero_falso', 1, 19, 'Verdadero. Define las opciones de ejercicio.'),
  (v_eval_id, 'La adherencia es un criterio de diseño del plan.', 'verdadero_falso', 1, 20, 'Verdadero. Un plan que no se cumple no funciona.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'Elegir ejercicios'::text, FALSE::boolean, 1::int),
    (1, 'Realizar la entrevista y evaluación inicial', TRUE, 2),
    (1, 'Comprar suplementos', FALSE, 3),
    (1, 'Fijar el peso final', FALSE, 4),
    (2, 'Color favorito', FALSE, 1),
    (2, 'Disponibilidad, equipamiento e historial', TRUE, 2),
    (2, 'Marca de ropa', FALSE, 3),
    (2, 'Redes sociales', FALSE, 4),
    (3, 'Solo series y repeticiones', FALSE, 1),
    (3, 'Ejercicios, series, repeticiones, esfuerzo, descansos y progresión', TRUE, 2),
    (3, 'Solo el peso', FALSE, 3),
    (3, 'Solo cardio', FALSE, 4),
    (4, 'Se completan las repeticiones con técnica y RIR objetivo', TRUE, 1),
    (4, 'El atleta falla', FALSE, 2),
    (4, 'Aparece dolor', FALSE, 3),
    (4, 'Termina antes', FALSE, 4),
    (5, 'Por calendario', FALSE, 1),
    (5, 'Según la respuesta del atleta', TRUE, 2),
    (5, 'Cada día', FALSE, 3),
    (5, 'Nunca', FALSE, 4),
    (6, 'Progresión gradual de las variables', TRUE, 1),
    (6, 'Cambios diarios', FALSE, 2),
    (6, 'Ausencia de plan', FALSE, 3),
    (6, 'Solo circuitos', FALSE, 4),
    (7, 'Variación más frecuente de las variables', TRUE, 1),
    (7, 'Un solo peso fijo', FALSE, 2),
    (7, 'Sin descanso', FALSE, 3),
    (7, 'Solo fuerza', FALSE, 4),
    (8, 'Fases con objetivos específicos', TRUE, 1),
    (8, 'Un entrenamiento único', FALSE, 2),
    (8, 'Solo cardio', FALSE, 3),
    (8, 'Sin periodización', FALSE, 4),
    (9, 'Ignorar la disponibilidad', FALSE, 1),
    (9, 'Diseñarse según objetivos y disponibilidad', TRUE, 2),
    (9, 'Exigir 7 días', FALSE, 3),
    (9, 'No planificarse', FALSE, 4),
    (10, 'Siempre cada semana', FALSE, 1),
    (10, 'Por dolor, estancamiento o falta de equipamiento', TRUE, 2),
    (10, 'Nunca', FALSE, 3),
    (10, 'Solo por moda', FALSE, 4),
    (11, 'Realista y compatible con la disponibilidad', TRUE, 1),
    (11, 'Imposible de cumplir', FALSE, 2),
    (11, 'Sin registro', FALSE, 3),
    (11, 'Basado solo en motivación', FALSE, 4),
    (12, 'Preparar articulaciones y el patrón de movimiento', TRUE, 1),
    (12, 'Sustituir el entrenamiento', FALSE, 2),
    (12, 'Estirar 30 minutos', FALSE, 3),
    (12, 'Nada', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', FALSE, 1),
    (14, 'Falso', TRUE, 2),
    (15, 'Verdadero', TRUE, 1),
    (15, 'Falso', FALSE, 2),
    (16, 'Verdadero', FALSE, 1),
    (16, 'Falso', TRUE, 2),
    (17, 'Verdadero', TRUE, 1),
    (17, 'Falso', FALSE, 2),
    (18, 'Verdadero', FALSE, 1),
    (18, 'Falso', TRUE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', TRUE, 1),
    (20, 'Falso', FALSE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 7: Evaluación
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 7
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 7';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Cuál es el primer componente de la evaluación inicial?', 'opcion_multiple', 1, 1, 'La anamnesis recoge historial y contexto.'),
  (v_eval_id, '¿Qué métodos estiman la composición corporal?', 'opcion_multiple', 1, 2, 'Son métodos habituales de estimación.'),
  (v_eval_id, 'Las fotos estandarizadas requieren…', 'opcion_multiple', 1, 3, 'El consentimiento y la estandarización son imprescindibles.'),
  (v_eval_id, '¿Qué test evalúa movilidad?', 'opcion_multiple', 1, 4, 'La sentadilla overhead valora movilidad global.'),
  (v_eval_id, '¿Cómo se puede valorar la fuerza?', 'opcion_multiple', 1, 5, 'Los tests submáximos estiman la fuerza con menor riesgo.'),
  (v_eval_id, 'El seguimiento semanal debe incluir…', 'opcion_multiple', 1, 6, 'Varios indicadores dan una visión completa.'),
  (v_eval_id, 'Para interpretar el progreso conviene usar…', 'opcion_multiple', 1, 7, 'Las tendencias reducen el ruido de la medición.'),
  (v_eval_id, 'Ante una bandera roja, lo correcto es…', 'opcion_multiple', 1, 8, 'Las señales de alerta requieren derivación.'),
  (v_eval_id, 'Los perímetros sirven para…', 'opcion_multiple', 1, 9, 'Son una referencia útil de cambios corporales.'),
  (v_eval_id, 'El consentimiento informado…', 'opcion_multiple', 1, 10, 'Es un requisito ético y legal.'),
  (v_eval_id, 'Si el dolor persiste, el entrenador debe…', 'opcion_multiple', 1, 11, 'El dolor persistente excede el alcance del entrenador.'),
  (v_eval_id, 'La evaluación inicial busca…', 'opcion_multiple', 1, 12, 'Permite medir el progreso con una base objetiva.'),
  (v_eval_id, 'La anamnesis incluye historial y objetivos.', 'verdadero_falso', 1, 13, 'Verdadero. Es parte de la evaluación inicial.'),
  (v_eval_id, 'Un dato aislado de peso es suficiente para concluir.', 'verdadero_falso', 1, 14, 'Falso. Se necesitan tendencias y contexto.'),
  (v_eval_id, 'Las fotos requieren consentimiento.', 'verdadero_falso', 1, 15, 'Verdadero. Es un requisito ético.'),
  (v_eval_id, 'Las banderas rojas deben derivarse.', 'verdadero_falso', 1, 16, 'Verdadero. Superan el alcance del entrenador.'),
  (v_eval_id, 'El test de 1RM siempre es obligatorio.', 'verdadero_falso', 1, 17, 'Falso. Puede estimarse con tests submáximos.'),
  (v_eval_id, 'Los tests deben repetirse en condiciones similares.', 'verdadero_falso', 1, 18, 'Verdadero. La estandarización permite comparar.'),
  (v_eval_id, 'DEXA, pliegues y BIA estiman la composición corporal.', 'verdadero_falso', 1, 19, 'Verdadero. Son métodos de estimación.'),
  (v_eval_id, 'El seguimiento debe registrar sueño y molestias.', 'verdadero_falso', 1, 20, 'Verdadero. Aportan contexto a la carga.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'Anamnesis'::text, TRUE::boolean, 1::int),
    (1, 'Peso', FALSE, 2),
    (1, 'Fotos', FALSE, 3),
    (1, 'Test de 1RM', FALSE, 4),
    (2, 'DEXA, pliegues o BIA', TRUE, 1),
    (2, 'Solo la báscula', FALSE, 2),
    (2, 'Solo la cinta métrica', FALSE, 3),
    (2, 'Solo el espejo', FALSE, 4),
    (3, 'Nada especial', FALSE, 1),
    (3, 'Consentimiento y condiciones similares', TRUE, 2),
    (3, 'Ropa distinta cada vez', FALSE, 3),
    (3, 'Publicación obligatoria', FALSE, 4),
    (4, 'Overhead squat', TRUE, 1),
    (4, 'Press de banca', FALSE, 2),
    (4, 'Curl de bíceps', FALSE, 3),
    (4, 'Jalón al pecho', FALSE, 4),
    (5, '1RM estimado o tests submáximos', TRUE, 1),
    (5, 'Solo con flexiones', FALSE, 2),
    (5, 'Solo con cardio', FALSE, 3),
    (5, 'Solo con peso corporal', FALSE, 4),
    (6, 'Peso, cargas, sueño y molestias', TRUE, 1),
    (6, 'Solo el peso', FALSE, 2),
    (6, 'Solo fotos', FALSE, 3),
    (6, 'Nada', FALSE, 4),
    (7, 'Tendencias, no datos aislados', TRUE, 1),
    (7, 'Solo el último dato', FALSE, 2),
    (7, 'Ningún registro', FALSE, 3),
    (7, 'La comparación con otros atletas', FALSE, 4),
    (8, 'Derivar a un profesional', TRUE, 1),
    (8, 'Ignorarla', FALSE, 2),
    (8, 'Aumentar la carga', FALSE, 3),
    (8, 'Ocultarla', FALSE, 4),
    (9, 'Medir cambios de composición', TRUE, 1),
    (9, 'Diagnosticar enfermedades', FALSE, 2),
    (9, 'Sustituir la DEXA', FALSE, 3),
    (9, 'Calcular el 1RM', FALSE, 4),
    (10, 'Protege datos y autoriza el uso de fotos', TRUE, 1),
    (10, 'No es necesario', FALSE, 2),
    (10, 'Solo aplica a competidores', FALSE, 3),
    (10, 'Sustituye el contrato', FALSE, 4),
    (11, 'Derivar a un profesional', TRUE, 1),
    (11, 'Entrenar más', FALSE, 2),
    (11, 'Ignorarlo', FALSE, 3),
    (11, 'Medicar', FALSE, 4),
    (12, 'Establecer un punto de partida y objetivos', TRUE, 1),
    (12, 'Vender suplementos', FALSE, 2),
    (12, 'Elegir categoría', FALSE, 3),
    (12, 'Calificar al atleta', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', FALSE, 1),
    (14, 'Falso', TRUE, 2),
    (15, 'Verdadero', TRUE, 1),
    (15, 'Falso', FALSE, 2),
    (16, 'Verdadero', TRUE, 1),
    (16, 'Falso', FALSE, 2),
    (17, 'Verdadero', FALSE, 1),
    (17, 'Falso', TRUE, 2),
    (18, 'Verdadero', TRUE, 1),
    (18, 'Falso', FALSE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', TRUE, 1),
    (20, 'Falso', FALSE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 8: Nutrición
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 8
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 8';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, 'El balance energético indica que…', 'opcion_multiple', 1, 1, 'El balance determina la dirección del cambio de peso.'),
  (v_eval_id, 'La baja disponibilidad energética (LEA) se asocia a…', 'opcion_multiple', 1, 2, 'Por debajo de ese umbral aumentan los riesgos.'),
  (v_eval_id, '¿Qué ingesta de proteína se asocia a la saturación de la síntesis proteica?', 'opcion_multiple', 1, 3, 'Alrededor de 1.6 g/kg/d es el punto de saturación habitual.'),
  (v_eval_id, '¿Qué rango de carbohidratos se recomienda en entrenamiento?', 'opcion_multiple', 1, 4, '3-7 g/kg/d cubre la demanda según carga.'),
  (v_eval_id, '¿Qué ingesta mínima de grasas se sugiere?', 'opcion_multiple', 1, 5, 'Las grasas cumplen funciones hormonales y estructurales.'),
  (v_eval_id, 'La distribución de proteína recomendada es…', 'opcion_multiple', 1, 6, 'Repartirla favorece la síntesis proteica.'),
  (v_eval_id, 'La hidratación diaria recomendada es…', 'opcion_multiple', 1, 7, 'Se ajusta según sudoración y clima.'),
  (v_eval_id, '¿Cuántas horas de sueño se recomiendan?', 'opcion_multiple', 1, 8, '7-9 h favorece la recuperación.'),
  (v_eval_id, 'La creatina tiene evidencia de grado A con una dosis de…', 'opcion_multiple', 1, 9, '3-5 g/d es la dosis habitual.'),
  (v_eval_id, 'El checklist para evaluar un suplemento incluye…', 'opcion_multiple', 1, 10, 'Son los cinco criterios de evaluación crítica.'),
  (v_eval_id, 'Una certificación como Informed Sport o NSF…', 'opcion_multiple', 1, 11, 'Reduce el riesgo de contaminación, no lo elimina.'),
  (v_eval_id, 'El alcance del entrenador en nutrición es…', 'opcion_multiple', 1, 12, 'Los casos clínicos se derivan.'),
  (v_eval_id, 'La creatina tiene evidencia de grado A.', 'verdadero_falso', 1, 13, 'Verdadero. Es uno de los suplementos mejor estudiados.'),
  (v_eval_id, 'La etiqueta garantiza la ausencia de contaminantes.', 'verdadero_falso', 1, 14, 'Falso. No garantiza pureza.'),
  (v_eval_id, 'La proteína debe distribuirse en varias comidas.', 'verdadero_falso', 1, 15, 'Verdadero. Favorece la síntesis proteica.'),
  (v_eval_id, 'El entrenador puede prescribir dietas clínicas.', 'verdadero_falso', 1, 16, 'Falso. Eso corresponde a un nutricionista.'),
  (v_eval_id, 'La deshidratación severa es una estrategia segura.', 'verdadero_falso', 1, 17, 'Falso. Puede ser peligrosa.'),
  (v_eval_id, 'El déficit energético produce pérdida de grasa.', 'verdadero_falso', 1, 18, 'Verdadero. Es el principio del balance energético.'),
  (v_eval_id, 'La cafeína tiene evidencia como ayuda ergogénica.', 'verdadero_falso', 1, 19, 'Verdadero. Es un suplemento con respaldo.'),
  (v_eval_id, 'La hidratación solo importa en competencia.', 'verdadero_falso', 1, 20, 'Falso. Es diaria.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'El superávit favorece la masa y el déficit la pérdida de grasa'::text, TRUE::boolean, 1::int),
    (1, 'El déficit aumenta la masa', FALSE, 2),
    (1, 'El superávit pierde grasa', FALSE, 3),
    (1, 'No influye', FALSE, 4),
    (2, 'Menos de 30 kcal/kg de masa libre de grasa al día', TRUE, 1),
    (2, 'Menos de 10 kcal/kg', FALSE, 2),
    (2, '50-60 kcal/kg', FALSE, 3),
    (2, 'No existe', FALSE, 4),
    (3, '0.5 g/kg/d', FALSE, 1),
    (3, '1.6 g/kg/d', TRUE, 2),
    (3, '4 g/kg/d', FALSE, 3),
    (3, '10 g/kg/d', FALSE, 4),
    (4, '0-1 g/kg/d', FALSE, 1),
    (4, '3-7 g/kg/d', TRUE, 2),
    (4, '10-15 g/kg/d', FALSE, 3),
    (4, 'No importa', FALSE, 4),
    (5, '0 g/kg/d', FALSE, 1),
    (5, '≥0.8-1 g/kg/d', TRUE, 2),
    (5, '5 g/kg/d', FALSE, 3),
    (5, 'Solo saturadas', FALSE, 4),
    (6, 'Una sola comida', FALSE, 1),
    (6, '0.4-0.55 g/kg por comida en 4-5 comidas', TRUE, 2),
    (6, 'Solo después de entrenar', FALSE, 3),
    (6, 'No importa', FALSE, 4),
    (7, '35-45 ml/kg/d más pérdidas', TRUE, 1),
    (7, '1 vaso al día', FALSE, 2),
    (7, 'Solo en competencia', FALSE, 3),
    (7, 'No importa', FALSE, 4),
    (8, '4-5 h', FALSE, 1),
    (8, '7-9 h', TRUE, 2),
    (8, '12-14 h', FALSE, 3),
    (8, 'No influye', FALSE, 4),
    (9, '3-5 g/d', TRUE, 1),
    (9, '20 g cada hora', FALSE, 2),
    (9, 'Solo en competencia', FALSE, 3),
    (9, 'No tiene evidencia', FALSE, 4),
    (10, 'Evidencia, riesgos, certificación, WADA y necesidad', TRUE, 1),
    (10, 'Precio y sabor', FALSE, 2),
    (10, 'Marca y publicidad', FALSE, 3),
    (10, 'Seguidores en redes', FALSE, 4),
    (11, 'Garantiza pureza total', FALSE, 1),
    (11, 'Reduce el riesgo, pero no lo elimina', TRUE, 2),
    (11, 'No sirve', FALSE, 3),
    (11, 'Es solo marketing', FALSE, 4),
    (12, 'Prescribir dietas clínicas', FALSE, 1),
    (12, 'Derivar a un nutricionista', TRUE, 2),
    (12, 'Vender suplementos', FALSE, 3),
    (12, 'Diagnosticar', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', FALSE, 1),
    (14, 'Falso', TRUE, 2),
    (15, 'Verdadero', TRUE, 1),
    (15, 'Falso', FALSE, 2),
    (16, 'Verdadero', FALSE, 1),
    (16, 'Falso', TRUE, 2),
    (17, 'Verdadero', FALSE, 1),
    (17, 'Falso', TRUE, 2),
    (18, 'Verdadero', TRUE, 1),
    (18, 'Falso', FALSE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', FALSE, 1),
    (20, 'Falso', TRUE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 9: Recuperación
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 9
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 9';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Cuántas horas de sueño se recomiendan para recuperar?', 'opcion_multiple', 1, 1, '7-9 h es el rango recomendado.'),
  (v_eval_id, '¿Qué hábito mejora la higiene del sueño?', 'opcion_multiple', 1, 2, 'La regularidad favorece el descanso.'),
  (v_eval_id, 'La recuperación incluye aspectos…', 'opcion_multiple', 1, 3, 'Es un proceso multidimensional.'),
  (v_eval_id, 'La carga total de la vida incluye…', 'opcion_multiple', 1, 4, 'Todo suma a la capacidad de recuperación.'),
  (v_eval_id, '¿Qué señal sugiere ajustar el entrenamiento?', 'opcion_multiple', 1, 5, 'Son señales de carga excesiva.'),
  (v_eval_id, 'Si las señales persisten, conviene…', 'opcion_multiple', 1, 6, 'Puede requerir evaluación profesional.'),
  (v_eval_id, 'El estrés…', 'opcion_multiple', 1, 7, 'Es parte de la carga total.'),
  (v_eval_id, 'La recuperación es…', 'opcion_multiple', 1, 8, 'Sin recuperación no hay adaptación.'),
  (v_eval_id, 'Una caída de motivación puede ser…', 'opcion_multiple', 1, 9, 'Puede reflejar fatiga acumulada.'),
  (v_eval_id, 'Tener dificultad con cargas habituales sugiere…', 'opcion_multiple', 1, 10, 'Es una señal de que la recuperación no alcanza.'),
  (v_eval_id, 'Dormir poco…', 'opcion_multiple', 1, 11, 'El sueño es un pilar de la recuperación.'),
  (v_eval_id, 'Para ajustar el entrenamiento se puede…', 'opcion_multiple', 1, 12, 'El ajuste debe responder a las señales.'),
  (v_eval_id, 'Dormir 7-9 horas favorece la recuperación.', 'verdadero_falso', 1, 13, 'Verdadero. Es el rango recomendado.'),
  (v_eval_id, 'El estrés laboral no afecta el entrenamiento.', 'verdadero_falso', 1, 14, 'Falso. Suma a la carga total.'),
  (v_eval_id, 'La fatiga persistente es una señal para ajustar.', 'verdadero_falso', 1, 15, 'Verdadero. Indica que la recuperación no alcanza.'),
  (v_eval_id, 'La recuperación solo es física.', 'verdadero_falso', 1, 16, 'Falso. También es cognitiva y hormonal.'),
  (v_eval_id, 'Los horarios regulares ayudan al sueño.', 'verdadero_falso', 1, 17, 'Verdadero. Mejoran la higiene del sueño.'),
  (v_eval_id, 'Más entrenamiento siempre es mejor aunque no haya recuperación.', 'verdadero_falso', 1, 18, 'Falso. La adaptación requiere descanso.'),
  (v_eval_id, 'Los viajes y el estudio suman a la carga total.', 'verdadero_falso', 1, 19, 'Verdadero. Consumen capacidad de recuperación.'),
  (v_eval_id, 'Si las señales persisten conviene derivar.', 'verdadero_falso', 1, 20, 'Verdadero. Puede haber un problema que excede el alcance.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, '4-5 h'::text, FALSE::boolean, 1::int),
    (1, '7-9 h', TRUE, 2),
    (1, '10-12 h', FALSE, 3),
    (1, 'No importa', FALSE, 4),
    (2, 'Mantener horarios regulares', TRUE, 1),
    (2, 'Usar pantallas toda la noche', FALSE, 2),
    (2, 'Tomar cafeína antes de dormir', FALSE, 3),
    (2, 'Dormir 3 horas', FALSE, 4),
    (3, 'Solo físicos', FALSE, 1),
    (3, 'Físicos, cognitivos y hormonales', TRUE, 2),
    (3, 'Solo musculares', FALSE, 3),
    (3, 'Solo mentales', FALSE, 4),
    (4, 'Solo el entrenamiento', FALSE, 1),
    (4, 'Trabajo, estudio, estrés, viajes y responsabilidades', TRUE, 2),
    (4, 'Solo el cardio', FALSE, 3),
    (4, 'Solo el sueño', FALSE, 4),
    (5, 'Rendimiento ↓, sueño malo y fatiga persistente', TRUE, 1),
    (5, 'Más energía', FALSE, 2),
    (5, 'Mejor técnica', FALSE, 3),
    (5, 'Más motivación', FALSE, 4),
    (6, 'Revisar el programa y derivar', TRUE, 1),
    (6, 'Ignorar', FALSE, 2),
    (6, 'Aumentar la carga', FALSE, 3),
    (6, 'Entrenar más días', FALSE, 4),
    (7, 'No afecta el entrenamiento', FALSE, 1),
    (7, 'Consume capacidad de recuperación', TRUE, 2),
    (7, 'Mejora el sueño', FALSE, 3),
    (7, 'Sustituye el entrenamiento', FALSE, 4),
    (8, 'Opcional', FALSE, 1),
    (8, 'Parte del entrenamiento', TRUE, 2),
    (8, 'Solo para avanzados', FALSE, 3),
    (8, 'Lo contrario del entrenamiento', FALSE, 4),
    (9, 'Señal para revisar la carga', TRUE, 1),
    (9, 'Señal para entrenar más', FALSE, 2),
    (9, 'Algo normal siempre', FALSE, 3),
    (9, 'Irrelevante', FALSE, 4),
    (10, 'Fatiga', TRUE, 1),
    (10, 'Progreso', FALSE, 2),
    (10, 'Normalidad', FALSE, 3),
    (10, 'Aumentar el peso', FALSE, 4),
    (11, 'No afecta', FALSE, 1),
    (11, 'Afecta el rendimiento y la recuperación', TRUE, 2),
    (11, 'Mejora la fuerza', FALSE, 3),
    (11, 'Solo afecta a mayores', FALSE, 4),
    (12, 'Reducir volumen o intensidad según las señales', TRUE, 1),
    (12, 'Duplicar la carga', FALSE, 2),
    (12, 'Eliminar el descanso', FALSE, 3),
    (12, 'Ignorar', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', FALSE, 1),
    (14, 'Falso', TRUE, 2),
    (15, 'Verdadero', TRUE, 1),
    (15, 'Falso', FALSE, 2),
    (16, 'Verdadero', FALSE, 1),
    (16, 'Falso', TRUE, 2),
    (17, 'Verdadero', TRUE, 1),
    (17, 'Falso', FALSE, 2),
    (18, 'Verdadero', FALSE, 1),
    (18, 'Falso', TRUE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', TRUE, 1),
    (20, 'Falso', FALSE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 10: Suplementación/Antidopaje
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 10
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 10';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, 'Un suplemento…', 'opcion_multiple', 1, 1, 'Es un complemento, no un sustituto.'),
  (v_eval_id, '¿Cuál es la primera pregunta al evaluar un suplemento?', 'opcion_multiple', 1, 2, 'La evidencia es el primer filtro.'),
  (v_eval_id, '¿Qué certificaciones reducen el riesgo de contaminación?', 'opcion_multiple', 1, 3, 'Son certificaciones reconocidas.'),
  (v_eval_id, '¿Qué lista debe revisarse antes de recomendar?', 'opcion_multiple', 1, 4, 'La lista WADA se actualiza cada año.'),
  (v_eval_id, 'La responsabilidad antidopaje es…', 'opcion_multiple', 1, 5, 'El atleta es responsable de lo que consume.'),
  (v_eval_id, 'Una certificación…', 'opcion_multiple', 1, 6, 'Disminuye pero no elimina el riesgo.'),
  (v_eval_id, 'La dosis habitual de creatina es…', 'opcion_multiple', 1, 7, '3-5 g/d es la pauta estándar.'),
  (v_eval_id, 'Si un suplemento no tiene evidencia, lo correcto es…', 'opcion_multiple', 1, 8, 'Sin evidencia no se recomienda.'),
  (v_eval_id, 'El rol del entrenador frente al dopaje es…', 'opcion_multiple', 1, 9, 'Debe promover la integridad deportiva.'),
  (v_eval_id, 'Ante una duda sobre un producto, conviene…', 'opcion_multiple', 1, 10, 'La verificación y la derivación son la vía segura.'),
  (v_eval_id, 'La etiqueta de un suplemento…', 'opcion_multiple', 1, 11, 'La etiqueta no asegura ausencia de contaminantes.'),
  (v_eval_id, 'La integridad deportiva implica…', 'opcion_multiple', 1, 12, 'El entrenador debe actuar con transparencia.'),
  (v_eval_id, 'Los suplementos sustituyen una dieta equilibrada.', 'verdadero_falso', 1, 13, 'Falso. No la sustituyen.'),
  (v_eval_id, 'La certificación reduce el riesgo, pero no lo elimina.', 'verdadero_falso', 1, 14, 'Verdadero. Disminuye la probabilidad.'),
  (v_eval_id, 'El atleta es responsable de lo que consume.', 'verdadero_falso', 1, 15, 'Verdadero. Rige la responsabilidad estricta.'),
  (v_eval_id, 'La creatina tiene evidencia de grado A.', 'verdadero_falso', 1, 16, 'Verdadero. Es un suplemento bien estudiado.'),
  (v_eval_id, 'El entrenador puede prometer que un suplemento es seguro sin fundamento.', 'verdadero_falso', 1, 17, 'Falso. No debe hacer promesas sin respaldo.'),
  (v_eval_id, 'La lista WADA debe revisarse.', 'verdadero_falso', 1, 18, 'Verdadero. Se actualiza periódicamente.'),
  (v_eval_id, 'Se debe evaluar la necesidad real antes de recomendar.', 'verdadero_falso', 1, 19, 'Verdadero. Es parte del checklist.'),
  (v_eval_id, 'Ocultar una sustancia prohibida es aceptable si mejora el rendimiento.', 'verdadero_falso', 1, 20, 'Falso. Atenta contra la integridad deportiva.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'Sustituye la alimentación'::text, FALSE::boolean, 1::int),
    (1, 'No sustituye la alimentación ni el entrenamiento', TRUE, 2),
    (1, 'Reemplaza el sueño', FALSE, 3),
    (1, 'Es obligatorio', FALSE, 4),
    (2, '¿Tiene evidencia?', TRUE, 1),
    (2, '¿Es barato?', FALSE, 2),
    (2, '¿Sabe bien?', FALSE, 3),
    (2, '¿Es de moda?', FALSE, 4),
    (3, 'Informed Sport o NSF', TRUE, 1),
    (3, 'Cualquier sello', FALSE, 2),
    (3, 'Los seguidores en redes', FALSE, 3),
    (3, 'El color del envase', FALSE, 4),
    (4, 'La lista WADA vigente', TRUE, 1),
    (4, 'La del gimnasio', FALSE, 2),
    (4, 'La de un foro', FALSE, 3),
    (4, 'Ninguna', FALSE, 4),
    (5, 'Estricta del atleta', TRUE, 1),
    (5, 'Solo del entrenador', FALSE, 2),
    (5, 'Solo del fabricante', FALSE, 3),
    (5, 'De nadie', FALSE, 4),
    (6, 'Reduce el riesgo, no lo garantiza', TRUE, 1),
    (6, 'Garantiza pureza total', FALSE, 2),
    (6, 'No sirve', FALSE, 3),
    (6, 'Es solo marketing', FALSE, 4),
    (7, '3-5 g/d', TRUE, 1),
    (7, '50 g/d', FALSE, 2),
    (7, 'Una vez al año', FALSE, 3),
    (7, 'No recomendada', FALSE, 4),
    (8, 'Recomendarlo igual', FALSE, 1),
    (8, 'No recomendarlo', TRUE, 2),
    (8, 'Duplicar la dosis', FALSE, 3),
    (8, 'Ocultarlo', FALSE, 4),
    (9, 'No facilitar sustancias prohibidas', TRUE, 1),
    (9, 'Conseguir sustancias', FALSE, 2),
    (9, 'Ocultar positivos', FALSE, 3),
    (9, 'Prometer seguridad', FALSE, 4),
    (10, 'Consultar la lista y derivar', TRUE, 1),
    (10, 'Decidir solo', FALSE, 2),
    (10, 'Preguntar al vendedor', FALSE, 3),
    (10, 'Ignorar', FALSE, 4),
    (11, 'Garantiza pureza', FALSE, 1),
    (11, 'No garantiza pureza', TRUE, 2),
    (11, 'Es suficiente', FALSE, 3),
    (11, 'Sustituye la certificación', FALSE, 4),
    (12, 'Rechazar el dopaje y no ocultarlo', TRUE, 1),
    (12, 'Ocultar positivos', FALSE, 2),
    (12, 'Promover sustancias', FALSE, 3),
    (12, 'Vender productos', FALSE, 4),
    (13, 'Verdadero', FALSE, 1),
    (13, 'Falso', TRUE, 2),
    (14, 'Verdadero', TRUE, 1),
    (14, 'Falso', FALSE, 2),
    (15, 'Verdadero', TRUE, 1),
    (15, 'Falso', FALSE, 2),
    (16, 'Verdadero', TRUE, 1),
    (16, 'Falso', FALSE, 2),
    (17, 'Verdadero', FALSE, 1),
    (17, 'Falso', TRUE, 2),
    (18, 'Verdadero', TRUE, 1),
    (18, 'Falso', FALSE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', FALSE, 1),
    (20, 'Falso', TRUE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 11: Posing/Competencia
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 11
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 11';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, '¿Qué criterios definen una categoría?', 'opcion_multiple', 1, 1, 'Son los criterios de juicio del reglamento.'),
  (v_eval_id, 'Antes de orientar a un atleta en competencia se debe…', 'opcion_multiple', 1, 2, 'El reglamento define las exigencias de cada categoría.'),
  (v_eval_id, '¿Cuántas poses obligatorias suele incluir el posing?', 'opcion_multiple', 1, 3, 'Son siete poses obligatorias.'),
  (v_eval_id, 'Las transiciones deben hacerse con…', 'opcion_multiple', 1, 4, 'El control postural es parte de la presentación.'),
  (v_eval_id, '¿Cuál es un error frecuente en posing?', 'opcion_multiple', 1, 5, 'Afecta la línea y la presentación.'),
  (v_eval_id, 'El off-season suele durar…', 'opcion_multiple', 1, 6, 'Es la fase de construcción y desarrollo.'),
  (v_eval_id, 'El pre-contest suele durar…', 'opcion_multiple', 1, 7, 'Es una fase progresiva y controlada.'),
  (v_eval_id, 'El peak week suele durar…', 'opcion_multiple', 1, 8, 'Es la última semana de ajustes.'),
  (v_eval_id, '¿Cuál es un riesgo del peak week?', 'opcion_multiple', 1, 9, 'Son prácticas de alto riesgo.'),
  (v_eval_id, 'El peak week manipula principalmente…', 'opcion_multiple', 1, 10, 'Busca ajustar la apariencia en competencia.'),
  (v_eval_id, 'Si una práctica implica riesgo, el entrenador debe…', 'opcion_multiple', 1, 11, 'La seguridad del atleta es prioritaria.'),
  (v_eval_id, 'La categoría debe elegirse…', 'opcion_multiple', 1, 12, 'El reglamento y el físico orientan la categoría.'),
  (v_eval_id, 'Las 7 poses incluyen Front Double Biceps y Rear Lat Spread.', 'verdadero_falso', 1, 13, 'Verdadero. Son poses obligatorias.'),
  (v_eval_id, 'La categoría se elige sin leer el reglamento.', 'verdadero_falso', 1, 14, 'Falso. El reglamento es obligatorio.'),
  (v_eval_id, 'El peak week puede implicar riesgos.', 'verdadero_falso', 1, 15, 'Verdadero. Requiere supervisión.'),
  (v_eval_id, 'Los diuréticos son seguros sin supervisión.', 'verdadero_falso', 1, 16, 'Falso. Pueden ser peligrosos.'),
  (v_eval_id, 'La preparación pre-contest busca 0.5-1% de peso por semana.', 'verdadero_falso', 1, 17, 'Verdadero. Es un ritmo controlado.'),
  (v_eval_id, 'Las transiciones deben ser controladas.', 'verdadero_falso', 1, 18, 'Verdadero. Forman parte de la presentación.'),
  (v_eval_id, 'El off-season puede durar 4-12 meses o más.', 'verdadero_falso', 1, 19, 'Verdadero. Depende del objetivo.'),
  (v_eval_id, 'El corte de agua mayor al 3% es una práctica recomendada.', 'verdadero_falso', 1, 20, 'Falso. Es una práctica de riesgo.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'Muscularidad, proporción, condición y presentación'::text, TRUE::boolean, 1::int),
    (1, 'Solo el peso', FALSE, 2),
    (1, 'Solo la altura', FALSE, 3),
    (1, 'Solo la simpatía', FALSE, 4),
    (2, 'Leer el reglamento oficial', TRUE, 1),
    (2, 'Improvisar', FALSE, 2),
    (2, 'Copiar a otro atleta', FALSE, 3),
    (2, 'Preguntar al público', FALSE, 4),
    (3, '5', FALSE, 1),
    (3, '7', TRUE, 2),
    (3, '10', FALSE, 3),
    (3, '3', FALSE, 4),
    (4, 'Control postural', TRUE, 1),
    (4, 'Carreras', FALSE, 2),
    (4, 'Gritos', FALSE, 3),
    (4, 'Saltos', FALSE, 4),
    (5, 'Hombros elevados y escápulas protraídas', TRUE, 1),
    (5, 'Rodillas bloqueadas', FALSE, 2),
    (5, 'Respirar', FALSE, 3),
    (5, 'Mirar al frente', FALSE, 4),
    (6, '4-12 meses o más', TRUE, 1),
    (6, '1 semana', FALSE, 2),
    (6, '1 día', FALSE, 3),
    (6, 'No existe', FALSE, 4),
    (7, '12-20 semanas, con 0.5-1% de peso por semana', TRUE, 1),
    (7, '2 días', FALSE, 2),
    (7, '1 año', FALSE, 3),
    (7, 'Sin control', FALSE, 4),
    (8, '7 días', TRUE, 1),
    (8, '1 hora', FALSE, 2),
    (8, '1 mes', FALSE, 3),
    (8, 'No existe', FALSE, 4),
    (9, 'Diuréticos, corte de agua mayor al 3% y sodio a cero', TRUE, 1),
    (9, 'Dormir bien', FALSE, 2),
    (9, 'Comer carbohidratos', FALSE, 3),
    (9, 'Entrenar suave', FALSE, 4),
    (10, 'Carbohidratos, agua y sodio', TRUE, 1),
    (10, 'Solo proteína', FALSE, 2),
    (10, 'Solo cafeína', FALSE, 3),
    (10, 'Nada', FALSE, 4),
    (11, 'No aplicarla y derivar', TRUE, 1),
    (11, 'Aplicarla igual', FALSE, 2),
    (11, 'Ocultarla', FALSE, 3),
    (11, 'Aumentarla', FALSE, 4),
    (12, 'Según el reglamento y las características del atleta', TRUE, 1),
    (12, 'Al azar', FALSE, 2),
    (12, 'Solo por edad', FALSE, 3),
    (12, 'Solo por estatura', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', FALSE, 1),
    (14, 'Falso', TRUE, 2),
    (15, 'Verdadero', TRUE, 1),
    (15, 'Falso', FALSE, 2),
    (16, 'Verdadero', FALSE, 1),
    (16, 'Falso', TRUE, 2),
    (17, 'Verdadero', TRUE, 1),
    (17, 'Falso', FALSE, 2),
    (18, 'Verdadero', TRUE, 1),
    (18, 'Falso', FALSE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', FALSE, 1),
    (20, 'Falso', TRUE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 12: Ética/Gestión
DO $$
DECLARE
  v_eval_id uuid;
  v_total integer;
  v_invalidas integer;
BEGIN
  SELECT e.id INTO v_eval_id
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 12
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 12';
    RETURN;
  END IF;

  SELECT count(*), count(*) FILTER (WHERE tipo NOT IN ('opcion_multiple', 'verdadero_falso'))
    INTO v_total, v_invalidas
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  -- Idempotente: si ya está migrada, no toca las respuestas existentes.
  IF v_total >= 20 AND v_invalidas = 0 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con calificación automática.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion)
  VALUES
  (v_eval_id, 'La comunicación efectiva con el atleta implica…', 'opcion_multiple', 1, 1, 'Escuchar y ser claro construye confianza.'),
  (v_eval_id, 'Las instrucciones deben ser…', 'opcion_multiple', 1, 2, 'La claridad mejora la ejecución.'),
  (v_eval_id, '¿Qué conducta NO es aceptable?', 'opcion_multiple', 1, 3, 'Atenta contra la ética profesional.'),
  (v_eval_id, 'La privacidad del atleta implica…', 'opcion_multiple', 1, 4, 'Los datos personales deben protegerse.'),
  (v_eval_id, 'Para usar fotos del atleta se necesita…', 'opcion_multiple', 1, 5, 'El consentimiento es obligatorio.'),
  (v_eval_id, 'Un conflicto de interés debe…', 'opcion_multiple', 1, 6, 'La transparencia protege al atleta.'),
  (v_eval_id, 'Cuando el caso excede el alcance, se debe…', 'opcion_multiple', 1, 7, 'La derivación es parte del rol profesional.'),
  (v_eval_id, '¿Qué NO corresponde al entrenador?', 'opcion_multiple', 1, 8, 'Diagnosticar y prescribir son actos clínicos.'),
  (v_eval_id, 'El registro profesional incluye…', 'opcion_multiple', 1, 9, 'Documenta el servicio y protege a ambas partes.'),
  (v_eval_id, 'La formación continua exige…', 'opcion_multiple', 1, 10, 'Mantiene la calidad y la seguridad.'),
  (v_eval_id, 'Se debe distinguir entre…', 'opcion_multiple', 1, 11, 'No toda la información tiene el mismo valor.'),
  (v_eval_id, 'Un código de conducta debe incluir…', 'opcion_multiple', 1, 12, 'Define cómo actuar ante casos fuera de alcance.'),
  (v_eval_id, 'La privacidad del atleta debe protegerse.', 'verdadero_falso', 1, 13, 'Verdadero. Es un deber ético.'),
  (v_eval_id, 'Las fotos requieren consentimiento.', 'verdadero_falso', 1, 14, 'Verdadero. Es obligatorio.'),
  (v_eval_id, 'El entrenador puede diagnosticar y prescribir.', 'verdadero_falso', 1, 15, 'Falso. Eso corresponde a profesionales de salud.'),
  (v_eval_id, 'La comunicación debe ser clara y respetuosa.', 'verdadero_falso', 1, 16, 'Verdadero. Es parte de la buena práctica.'),
  (v_eval_id, 'El contrato y el registro son parte del servicio.', 'verdadero_falso', 1, 17, 'Verdadero. Documentan el proceso.'),
  (v_eval_id, 'La formación continua es opcional y no influye.', 'verdadero_falso', 1, 18, 'Falso. Es parte de la responsabilidad profesional.'),
  (v_eval_id, 'Se debe derivar cuando el caso excede el alcance.', 'verdadero_falso', 1, 19, 'Verdadero. Protege al atleta.'),
  (v_eval_id, 'Prometer resultados garantizados es ético.', 'verdadero_falso', 1, 20, 'Falso. Es una promesa engañosa.');

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::int, 'Escuchar y definir objetivos claros'::text, TRUE::boolean, 1::int),
    (1, 'Gritar', FALSE, 2),
    (1, 'Ignorar sus dudas', FALSE, 3),
    (1, 'Prometer todo', FALSE, 4),
    (2, 'Concretas', TRUE, 1),
    (2, 'Vagas', FALSE, 2),
    (2, 'Largas', FALSE, 3),
    (2, 'Confusas', FALSE, 4),
    (3, 'Humillar o prometer resultados falsos', TRUE, 1),
    (3, 'Explicar', FALSE, 2),
    (3, 'Escuchar', FALSE, 3),
    (3, 'Registrar', FALSE, 4),
    (4, 'Proteger sus datos', TRUE, 1),
    (4, 'Publicar todo', FALSE, 2),
    (4, 'Compartir sin permiso', FALSE, 3),
    (4, 'Vender la información', FALSE, 4),
    (5, 'Consentimiento', TRUE, 1),
    (5, 'Nada', FALSE, 2),
    (5, 'Que sean gratis', FALSE, 3),
    (5, 'Solo avisar', FALSE, 4),
    (6, 'Declararse y evitarse', TRUE, 1),
    (6, 'Ocultarse', FALSE, 2),
    (6, 'Aprovecharse', FALSE, 3),
    (6, 'Ignorarse', FALSE, 4),
    (7, 'Derivar a médico, nutricionista o fisio', TRUE, 1),
    (7, 'Resolverlo solo', FALSE, 2),
    (7, 'Ignorarlo', FALSE, 3),
    (7, 'Improvisar', FALSE, 4),
    (8, 'Diagnosticar o prescribir', TRUE, 1),
    (8, 'Evaluar', FALSE, 2),
    (8, 'Planificar', FALSE, 3),
    (8, 'Registrar', FALSE, 4),
    (9, 'Contrato, plan, seguimiento y cambios', TRUE, 1),
    (9, 'Solo el pago', FALSE, 2),
    (9, 'Nada', FALSE, 3),
    (9, 'Solo fotos', FALSE, 4),
    (10, 'Evaluar fuentes y evidencia', TRUE, 1),
    (10, 'Solo seguir redes', FALSE, 2),
    (10, 'Nada', FALSE, 3),
    (10, 'Solo experiencia', FALSE, 4),
    (11, 'Evidencia, experiencia y publicidad', TRUE, 1),
    (11, 'Solo precio', FALSE, 2),
    (11, 'Solo marca', FALSE, 3),
    (11, 'Solo fama', FALSE, 4),
    (12, 'Un protocolo de derivación', TRUE, 1),
    (12, 'Improvisación', FALSE, 2),
    (12, 'Ocultamiento', FALSE, 3),
    (12, 'Promesas', FALSE, 4),
    (13, 'Verdadero', TRUE, 1),
    (13, 'Falso', FALSE, 2),
    (14, 'Verdadero', TRUE, 1),
    (14, 'Falso', FALSE, 2),
    (15, 'Verdadero', FALSE, 1),
    (15, 'Falso', TRUE, 2),
    (16, 'Verdadero', TRUE, 1),
    (16, 'Falso', FALSE, 2),
    (17, 'Verdadero', TRUE, 1),
    (17, 'Falso', FALSE, 2),
    (18, 'Verdadero', FALSE, 1),
    (18, 'Falso', TRUE, 2),
    (19, 'Verdadero', TRUE, 1),
    (19, 'Falso', FALSE, 2),
    (20, 'Verdadero', FALSE, 1),
    (20, 'Falso', TRUE, 2)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- ============================================================
-- CONTENIDO AMPLIADO (incluido desde supabase/seed/019_lecciones_ampliadas.sql)
-- ============================================================

-- ============================================================
-- 019. CONTENIDO AMPLIADO DE LAS 52 LECCIONES
-- Generado por scripts/build-lecciones.mjs. No editar a mano.
-- Cada lección incluye objetivo, desarrollo, ejemplo práctico y cierre.
-- Idempotente: se puede ejecutar varias veces.
-- ============================================================

DO $$
DECLARE
  v_curso_id UUID;
BEGIN
  SELECT id INTO v_curso_id FROM cursos WHERE codigo = 'CERT-ENT-2026';

  IF v_curso_id IS NULL THEN
    RAISE EXCEPTION 'No existe el curso CERT-ENT-2026';
  END IF;

  -- Módulo 1, tema 1, lección 1: ¿Qué es el culturismo natural?
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar qué es el culturismo natural, qué se evalúa en una tarima y por qué la condición natural no se deduce del aspecto físico. También podrás responder dudas frecuentes de alumnos y clientes sin prometer lo que el reglamento no garantiza.

## Desarrollo
### Qué es el culturismo
El culturismo es un deporte de presentación física. El atleta construye musculatura con entrenamiento de fuerza, planifica su alimentación y practica poses para mostrar el resultado ante un jurado. La evaluación combina varios criterios: masa muscular, proporción entre grupos, simetría, condición física y presentación escénica. El peso de cada criterio depende de la categoría y del reglamento vigente, no del gusto del entrenador.

### Qué añade la palabra natural
La palabra natural no describe un tipo de cuerpo. Describe una condición reglamentaria: el atleta compite sin sustancias prohibidas por la organización y se somete a sus controles y procedimientos. Una persona muy definida no es necesariamente natural, y una persona con más grasa corporal puede serlo. La apariencia no certifica nada.

Conviene evitar dos errores frecuentes. El primero es prometer resultados naturales por el aspecto del cliente. El segundo es acusar a un competidor por su físico. La condición se acredita con reglas, documentación y controles, no con impresiones.

### Criterios de evaluación
- Muscularidad: cantidad y calidad de masa muscular visible.
- Proporción: equilibrio entre tren superior e inferior y entre grupos musculares.
- Simetría: correspondencia entre el lado derecho y el izquierdo.
- Condición física: definición y separación muscular, sin comprometer la salud.
- Presentación: control de poses, transiciones, actitud y dominio del escenario.

### El marco ético
Competir como natural implica aceptar reglas de elegibilidad, una política antidopaje y un código de conducta. El entrenador no decide quién es natural. Aplica el reglamento y consulta a la organización cuando hay dudas.

## Ejemplo práctico
Un alumno con 18 % de grasa corporal pregunta si puede competir en la categoría natural. La respuesta útil no es sí ni no. Primero se revisan la categoría, la edad, la experiencia y los requisitos de la convocatoria. Después se explica que la elegibilidad depende de la normativa y de los controles, no del porcentaje de grasa. Con esos datos se planifica una preparación de 16 a 24 semanas y se fija un control intermedio a las ocho semanas. Si el alumno basa su duda en lo que ve en redes sociales, se aclara que la apariencia no sustituye la verificación.

## Cierre
- El culturismo se juzga por muscularidad, proporción, simetría, condición y presentación.
- Natural es una condición reglamentaria, no un aspecto físico.
- El entrenador aplica el reglamento y no certifica la naturalidad de nadie.
- Ante dudas de elegibilidad, se consulta a la organización antes de inscribir.

Si puedes explicar estas cuatro ideas con tus palabras, estás listo para la siguiente lección.$txt$,
        'objetivos', $obj$["Explicar qué es el culturismo y qué criterios se evalúan en tarima","Distinguir la condición natural de la apariencia física","Reconocer el marco normativo y ético de la competición"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 1
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 1, tema 2, lección 1: Principios del entrenamiento
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar los principios que sostienen cualquier programa y usarlos para diagnosticar por qué un alumno no progresa. La meta no es memorizar una lista, sino decidir qué ajustar y en qué orden.

## Desarrollo
### Sobrecarga progresiva
El cuerpo se adapta a una exigencia que aumenta de forma gradual. Esa exigencia puede crecer con más carga, más repeticiones, mejor técnica, más rango de movimiento o menos descanso. Sin sobrecarga no hay motivo para adaptarse, y con sobrecarga excesiva el organismo no alcanza a recuperarse.

La progresión se planifica, no se improvisa. Un error común es subir peso cada semana aunque la técnica se deteriore. Otra forma de progresar es consolidar la misma carga con mejor control y una repetición más.

### Especificidad
El entrenamiento produce la adaptación que se le pide. Un programa de fuerza máxima no prepara igual que uno de hipertrofia, y ninguno de los dos prepara la puesta en escena. Si el objetivo es competir, el plan debe incluir entrenamiento de fuerza, práctica de poses y trabajo de condición física.

### Individualización
Dos personas con el mismo objetivo no responden igual. La edad, la experiencia, el historial de lesiones, el sueño, el trabajo y el tiempo disponible cambian la dosis tolerable. Copiar el plan de un atleta avanzado a un principiante suele terminar en abandono o lesión.

### Consistencia y recuperación
Los resultados se construyen con meses de trabajo repetido. La recuperación no es un lujo: es la fase en la que ocurre la adaptación. Dormir, comer y respetar los días de descanso forma parte del programa.

### Adherencia y reversibilidad
El mejor programa es el que la persona puede sostener. Un plan de seis días que el alumno cumple dos veces no funciona. Además, las adaptaciones se pierden si el estímulo desaparece, así que conviene diseñar temporadas con menos carga en lugar de abandonos totales.

## Ejemplo práctico
Una alumna hace sentadilla con 40 kg y 3 series de 8 repeticiones. Durante tres semanas completa las 8 repeticiones con técnica estable y una repetición en reserva. En la cuarta semana sube a 42,5 kg y baja a 3 series de 6. En la quinta mantiene 42,5 kg y busca 7 repeticiones. En la sexta intenta 8. Esa es sobrecarga progresiva medible: no cambia todo a la vez y registra cada sesión.

Si en la cuarta semana no logra las 6 repeticiones con técnica aceptable, el problema puede ser recuperación, sueño o salto de carga demasiado grande. Se retrocede un paso antes de añadir más trabajo.

## Cierre
- La sobrecarga debe ser gradual y registrada.
- El entrenamiento debe parecerse al objetivo.
- La individualización evita lesiones y abandono.
- Sin consistencia y recuperación no hay adaptación.
- Un plan sostenible supera a un plan perfecto que no se cumple.$txt$,
        'objetivos', $obj$["Explicar los principios que sostienen cualquier programa de entrenamiento","Aplicar sobrecarga progresiva y especificidad a un caso concreto","Reconocer cuándo la falta de progreso se debe a recuperación o adherencia"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 1
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 1, tema 3, lección 1: El papel del entrenador
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás describir qué hace un entrenador, qué no le corresponde hacer y cómo derivar a otro profesional sin perder la relación con el alumno. Este límite protege al cliente y también al entrenador.

## Desarrollo
### Cuatro funciones centrales
El entrenador evalúa, planifica, enseña y ajusta. Evaluar significa recoger información útil: historial, objetivos, disponibilidad, técnica y limitaciones. Planificar es convertir esa información en un programa con semanas y criterios de progreso. Enseñar es transmitir la técnica y el porqué de cada decisión. Ajustar es revisar resultados y corregir el rumbo.

### Lo que no corresponde
El entrenador no diagnostica enfermedades, no prescribe medicamentos, no interpreta exámenes médicos y no diseña dietas clínicas. Tampoco recomienda sustancias prohibidas ni sugiere protocolos de dopaje. Cuando el caso supera su formación, deriva.

Derivar no es perder al cliente. Es parte del servicio profesional. Una derivación oportuna evita un problema de salud y refuerza la confianza.

### Cómo se ve un límite en la práctica
Un alumno cuenta que tiene dolor articular que aumenta con el press de banca. El entrenador puede ajustar la técnica, reducir el rango sin dolor y modificar la carga. Lo que no puede es decir que se trata de una tendinitis ni recetar antiinflamatorios. Ese caso se deriva a un médico o a un fisioterapeuta.

### Comunicación y registro
Cada decisión debe quedar registrada: qué se probó, qué funcionó y qué se derivó. Un registro simple evita repetir errores y permite explicar el proceso si el alumno cambia de profesional.

## Ejemplo práctico
Un cliente de 45 años quiere perder grasa y empieza a entrenar después de diez años de sedentarismo. El entrenador hace una entrevista, mide movilidad básica y acuerda tres sesiones semanales. En la cuarta semana el cliente menciona mareos al levantarse. El entrenador no diagnostica: suspende la progresión, recomienda consultar a un médico y mantiene el trabajo de técnica con cargas ligeras mientras llega la evaluación. La decisión queda registrada y el plan se retoma con información nueva.

## Cierre
- El entrenador evalúa, planifica, enseña y ajusta.
- No diagnostica, no prescribe medicamentos ni dietas clínicas.
- Deriva cuando el caso supera su formación.
- Registra decisiones para dar continuidad y transparencia.

Si un caso te genera duda, la respuesta profesional no es improvisar: es consultar y derivar.$txt$,
        'objetivos', $obj$["Definir las funciones del entrenador dentro del proceso de preparación","Identificar los límites profesionales y las situaciones que exigen derivación","Distinguir entre educar, prescribir y diagnosticar"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 1
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 2, tema 1, lección 1: Sistema musculoesquelético
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás describir cómo se organiza el sistema musculoesquelético y usar esa base para entender por qué un ejercicio produce movimiento en una articulación y no en otra.

## Desarrollo
### Huesos, articulaciones y palancas
El esqueleto es la estructura rígida que sostiene el cuerpo y transmite fuerzas. Las articulaciones son las uniones entre huesos y determinan qué movimientos son posibles. Una articulación como la rodilla permite flexión y extensión, pero no rotación amplia. Conocer ese límite evita pedirle al cuerpo algo que su diseño no permite.

Los huesos funcionan como palancas. El músculo aplica fuerza en un punto y el movimiento ocurre alrededor de la articulación. Cuanto más lejos del eje se aplica la fuerza, mayor es el torque, un concepto que se desarrolla en el módulo de biomecánica.

### El músculo esquelético
El músculo esquelético está formado por fibras organizadas en haces. Cada fibra contiene miofibrillas con sarcómeros, la unidad donde interactúan actina y miosina. Cuando el sistema nervioso envía una señal, el calcio permite que esas proteínas se unan y generen tensión.

Existen fibras de contracción lenta, más resistentes a la fatiga, y fibras de contracción rápida, con mayor capacidad de producir fuerza. La proporción varía entre personas y no determina por sí sola el resultado de un programa.

### Tendones y tejido conectivo
El tendón une el músculo al hueso y transmite la fuerza. También almacena y devuelve energía elástica en movimientos como el salto. El tejido conectivo necesita adaptación progresiva: aumentar cargas muy rápido puede superar su tolerancia antes que la del músculo.

### Tipos de contracción
- Concéntrica: el músculo se acorta y vence una resistencia.
- Excéntrica: el músculo se alarga bajo tensión y frena el movimiento.
- Isométrica: la longitud no cambia y se mantiene la posición.

Las tres ocurren en una repetición. En una sentadilla, la bajada es excéntrica, la pausa abajo es isométrica y la subida es concéntrica.

### Qué estructuras limitan el movimiento
El rango de movimiento depende de la articulación, la longitud muscular, la flexibilidad del tejido conectivo y el control motor. Cuando falta rango, no siempre hay que estirar: a veces falta fuerza en el final del recorrido o control de la escápula.

## Ejemplo práctico
Un alumno no logra bajar el press de banca hasta el pecho. El entrenador revisa tres cosas antes de concluir que "le falta flexibilidad". Primero, si el agarre es demasiado estrecho. Segundo, si el codo y el hombro se mueven en un plano cómodo. Tercero, si puede controlar la escápula durante todo el recorrido. En este caso el problema era el agarre: al ampliarlo unos centímetros, el recorrido mejoró sin dolor. No era un problema de músculo acortado.

## Cierre
- El hueso es palanca; la articulación define el movimiento posible.
- El músculo genera tensión y el tendón transmite la fuerza.
- Concéntrica, excéntrica e isométrica coexisten en cada repetición.
- Antes de estirar, revisa técnica, control y rango disponible.$txt$,
        'objetivos', $obj$["Describir cómo se organiza el sistema musculoesquelético","Explicar la relación entre músculo, tendón y articulación","Identificar qué estructuras limitan el movimiento en un ejercicio"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 2
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 2, tema 2, lección 1: Principales grupos musculares - Pecho, espalda, hombros
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás nombrar los grupos musculares del tren superior, explicar qué movimiento produce cada uno y elegir ejercicios que realmente los trabajen.

## Desarrollo
### Pectoral
El pectoral mayor mueve el brazo hacia el cuerpo (aducción), lo lleva hacia adelante (flexión) y lo rota internamente. Sus fibras superiores e inferiores tienen énfasis distintos. El press de banca, el press inclinado y las aperturas con mancuernas trabajan el grupo con diferentes ángulos.

El pectoral no "sube" ni "baja" por sí solo. Lo que cambia con la inclinación es el énfasis relativo entre porciones, no la posibilidad de aislar una sola fibra.

### Espalda
El dorsal ancho extiende, aduce y rota internamente el brazo. Es el motor principal de los jalones y del remo cuando el codo viaja hacia el cuerpo. Los romboides y el trapecio medio participan en llevar la escápula hacia la columna (retracción). El erector espinal mantiene la columna estable en bisagras y sentadillas.

Un error común es convertir el remo en un ejercicio de bíceps. Si el codo se flexiona antes de que la escápula se retraiga, el dorsal trabaja menos.

### Hombros
El deltoides tiene tres porciones. La anterior flexiona y rota internamente el brazo, la media lo separa del cuerpo (abducción) y la posterior lo extiende y rota externamente. El supraespinal ayuda a iniciar la abducción y el manguito rotador estabiliza la cabeza del húmero.

El press militar trabaja sobre todo la porción anterior y media. Las elevaciones laterales enfatizan la media. El trabajo de rotadores externos no es opcional si el alumno pasa muchas horas en press.

### Trapecio
El trapecio superior eleva la escápula, el medio la retrae y el inferior ayuda a rotarla hacia arriba. Los tres deben coordinarse para levantar el brazo por encima de la cabeza sin que el hombro se acerque a la oreja.

## Ejemplo práctico
Una alumna se queja de que "no siente la espalda" en el jalón al pecho. En video se observa que inicia el movimiento con los codos y encoge los hombros. La corrección es simple: primero baja la escápula, después lleva el codo hacia el bolsillo del pantalón y solo al final flexiona el codo. Con esa secuencia empieza a notar el dorsal y puede reducir la carga sin perder estímulo.

## Cierre
- Pectoral: aducción y flexión del brazo.
- Dorsal: extensión y aducción del brazo.
- Deltoides: tres porciones con funciones distintas.
- Trapecio: eleva, retrae y rota la escápula.
- La secuencia escápula, brazo, codo cambia el músculo que hace el trabajo.$txt$,
        'objetivos', $obj$["Identificar la función principal de pectoral, dorsal, deltoides y trapecio","Relacionar cada grupo con ejercicios de gimnasio","Detectar compensaciones frecuentes en press y jalones"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 2
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 2, tema 2, lección 2: Principales grupos musculares - Piernas, glúteos, brazos
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar qué hace cada grupo del tren inferior y de los brazos, y elegir ejercicios en función del movimiento articular y no de la costumbre.

## Desarrollo
### Cuádriceps
El cuádriceps está formado por el recto femoral y los vastos lateral, medial e intermedio. Su función principal es extender la rodilla. El recto femoral además flexiona la cadera, por eso participa más en movimientos que combinan ambas acciones.

La sentadilla, la prensa y la extensión de rodilla trabajan el grupo con distintos niveles de carga y estabilidad. La sentadilla exige más control del tronco; la extensión aísla mejor la rodilla.

### Isquiosurales
Los isquiosurales son el bíceps femoral, el semitendinoso y el semimembranoso. Flexionan la rodilla y extienden la cadera. Esa doble función explica por qué el peso muerto rumano y la curl femoral no son intercambiables: uno enfatiza la cadera y el otro la rodilla.

### Glúteos
El glúteo mayor extiende y rota externamente la cadera. El glúteo medio separa el muslo del cuerpo y estabiliza la pelvis al caminar. Un programa que solo hace sentadilla trabaja el glúteo mayor, pero puede descuidar la abducción y la estabilidad lateral.

### Brazos
El bíceps braquial flexiona el codo y supina el antebrazo. El braquial también flexiona el codo y aporta grosor. El tríceps extiende el codo y su porción larga participa en la extensión del hombro. El antebrazo controla la muñeca y el agarre.

Para el bíceps, un curl con supinación y otro martillo cubren funciones relacionadas pero no idénticas. Para el tríceps, las extensiones por encima de la cabeza ponen la porción larga en mayor elongación.

### Selección con criterio
Elegir ejercicios es elegir funciones. Si un alumno necesita fuerza de empuje de cadera, el peso muerto rumano y el hip thrust son más específicos que la extensión de rodilla. Si necesita hipertrofia del cuádriceps con poca carga axial, la prensa o la sentadilla con mancuernas pueden ser mejores opciones.

## Ejemplo práctico
Un alumno entrena pierna dos veces por semana con sentadilla, prensa y extensión de rodilla. Tiene buen cuádriceps, pero se cansa al correr y siente los isquios débiles. El plan se reequilibra: se mantiene la sentadilla, se añade peso muerto rumano y curl femoral, y se reduce una serie de extensión. En ocho semanas mejora la fuerza en el peso muerto rumano y refiere menos fatiga al correr. El cambio no fue "más volumen", fue mejor cobertura de funciones.

## Cierre
- Cuádriceps: extiende la rodilla.
- Isquiosurales: flexionan la rodilla y extienden la cadera.
- Glúteo mayor: extiende la cadera; glúteo medio: estabiliza la pelvis.
- Bíceps: flexiona y supina; tríceps: extiende el codo.
- Elige ejercicios por función, no por costumbre.$txt$,
        'objetivos', $obj$["Identificar la función de cuádriceps, isquiosurales, glúteos y brazos","Elegir ejercicios según la función articular","Reconocer errores de selección en rutinas de pierna"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 2
    AND t.orden = 2
    AND l.orden = 2;

  -- Módulo 2, tema 3, lección 1: Planos y ejes anatómicos
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás describir los planos y ejes del movimiento y usarlos para revisar si un programa cubre todas las direcciones relevantes.

## Desarrollo
### Los tres planos
El plano sagital divide el cuerpo en derecha e izquierda. En él ocurren la flexión y la extensión, como en la sentadilla, el peso muerto o el curl de bíceps.

El plano frontal divide el cuerpo en delante y detrás. En él ocurren la abducción y la aducción, como en las elevaciones laterales o el jalón al pecho con codos abiertos.

El plano transversal divide el cuerpo en arriba y abajo. En él ocurren las rotaciones, como el giro del tronco o la rotación externa del hombro.

### Ejes y movimiento
Cada plano tiene un eje perpendicular. El movimiento ocurre alrededor de ese eje. En el plano sagital, el eje es transversal y atraviesa el cuerpo de lado a lado. En el frontal, el eje es anteroposterior. En el transversal, el eje es vertical.

Esta relación ayuda a explicar por qué un ejercicio puede parecer "el mismo" pero trabajar distinto: cambiar el plano cambia el eje y la demanda muscular.

### Movimientos combinados
La mayoría de los ejercicios no ocurren en un solo plano. El press de banca combina flexión y aducción del brazo. La sentadilla combina flexión de cadera, rodilla y tobillo con una ligera rotación. El análisis por planos es una herramienta, no una camisa de fuerza.

### Cobertura del programa
Un programa completo suele incluir empujes y tracciones en el plano sagital, abducción y aducción en el frontal, y algo de rotación controlada en el transversal. Si todo el plan es sagital, el atleta puede verse fuerte en lo que entrena y frágil en lo que evita.

## Ejemplo práctico
Un alumno entrena press de banca, sentadilla, peso muerto y curl de bíceps. Todo su plan es sagital. Al revisar su historial, aparece dolor al lanzar una pelota o al hacer un movimiento lateral rápido. Se añaden elevaciones laterales, remo con codos abiertos y trabajo de rotación externa con banda. No se trata de "hacer más", sino de cubrir direcciones que el plan ignoraba.

## Cierre
- Sagital: flexión y extensión.
- Frontal: abducción y aducción.
- Transversal: rotación.
- Cada plano tiene un eje perpendicular.
- Un plan solo sagital deja huecos en la cobertura.$txt$,
        'objetivos', $obj$["Describir los tres planos y ejes del movimiento","Clasificar un ejercicio según el plano principal","Detectar ejercicios que no cubren todos los planos"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 2
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 2, tema 4, lección 1: La escápula y sus movimientos
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás describir los movimientos de la escápula y aplicar ese control a los ejercicios de empuje y tracción. La escápula es la base móvil del hombro: si no se mueve bien, el brazo compensa.

## Desarrollo
### Los movimientos
- Elevación: la escápula sube, como al encoger los hombros.
- Depresión: baja, como al llevar los hombros hacia los bolsillos.
- Protracción: se aleja de la columna, como al empujar una puerta.
- Retracción: se acerca a la columna, como al juntar los omóplatos.
- Rotación hacia arriba: el ángulo inferior gira hacia afuera, necesaria para levantar el brazo.
- Rotación hacia abajo: el movimiento inverso, presente al bajar el brazo con control.

### Por qué importa
El hombro es la articulación con mayor movilidad del cuerpo y depende de la escápula para tener estabilidad. Cuando la escápula no rota hacia arriba, el brazo no alcanza la vertical sin compensar con la columna o con el hombro.

En el press por encima de la cabeza, la escápula debe rotar hacia arriba mientras el brazo sube. En el jalón, debe bajar y retraerse antes de que el codo se flexione.

### Músculos que la mueven
El trapecio superior eleva, el medio retrae y el inferior ayuda a rotar hacia arriba. El serrato anterior protrae y participa en la rotación hacia arriba. Los romboides retraen y rotan hacia abajo. El equilibrio entre estos grupos es más útil que fortalecer solo uno.

### Errores frecuentes
- Encoger los hombros en el press militar y perder rango.
- Iniciar el jalón con los codos y no con la escápula.
- Hacer remo con la columna en flexión y la escápula bloqueada.
- Ignorar el serrato y quedarse con un hombro "adelantado".

## Ejemplo práctico
Un alumno no puede levantar los brazos por encima de la cabeza sin arquear la espalda. En la evaluación se observa que eleva los hombros y no rota la escápula. Se trabaja durante cuatro semanas con elevaciones controladas, serrato con banda y press en pared. Al mejorar la rotación escapular, el press militar gana rango y la espalda deja de compensar. No fue un problema de "hombro rígido", fue falta de control escapular.

## Cierre
- La escápula se eleva, deprime, protrae, retrae y rota.
- Su rotación hacia arriba es imprescindible para levantar el brazo.
- El serrato, el trapecio y los romboides deben trabajar coordinados.
- Revisa la escápula antes de culpar a la flexibilidad del hombro.$txt$,
        'objetivos', $obj$["Nombrar los movimientos de la escápula","Explicar su papel en los movimientos por encima de la cabeza","Corregir un press y un jalón con control escapular"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 2
    AND t.orden = 4
    AND l.orden = 1;

  -- Módulo 2, tema 5, lección 1: Agonistas, antagonistas y estabilizadores
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás clasificar el papel de cada músculo en un movimiento y usar esa clasificación para equilibrar un programa.

## Desarrollo
### Agonista
El agonista es el músculo que produce el movimiento principal. En un curl de bíceps, el bíceps braquial es agonista de la flexión del codo. En una sentadilla, el cuádriceps y el glúteo mayor son agonistas de la extensión de rodilla y cadera.

### Antagonista
El antagonista produce el movimiento opuesto. En el curl, el tríceps es antagonista. En la extensión de rodilla, los isquiosurales son antagonistas. Esto no significa que estén "en contra": su relajación controlada permite que el movimiento ocurra con fluidez.

### Sinergista
El sinergista ayuda al agonista sin ser el motor principal. En el press de banca, el tríceps y el deltoides anterior colaboran con el pectoral. En el remo, el bíceps ayuda, pero el motor principal es la espalda.

### Estabilizador
El estabilizador mantiene una posición para que el agonista trabaje. En la sentadilla, el core y los erectores estabilizan la columna. En el press con mancuernas, el manguito rotador estabiliza la cabeza del húmero.

### Equilibrio en el programa
Un plan que solo entrena agonistas acumula desequilibrios. Si todas las semanas hay press de banca y nunca remo, el tren superior empuja más de lo que tracciona. La proporción exacta depende del objetivo, pero la regla práctica es cubrir ambos lados del movimiento.

## Ejemplo práctico
Un alumno hace press de banca tres veces por semana y remo una vez. Refiere molestia en el hombro anterior. Al revisar el plan, el volumen de empuje duplica el de tracción. Se iguala el volumen de remo y se añade trabajo de rotadores externos. En seis semanas la molestia disminuye y el press no pierde fuerza. El cambio no fue "descansar el hombro", fue equilibrar la demanda.

## Cierre
- Agonista: produce el movimiento.
- Antagonista: produce el movimiento opuesto.
- Sinergista: ayuda al agonista.
- Estabilizador: mantiene la posición.
- Equilibra empuje y tracción, y no descuides la estabilidad.$txt$,
        'objetivos', $obj$["Distinguir agonista, antagonista, sinergista y estabilizador","Aplicar los conceptos al análisis de un ejercicio","Diseñar un par de ejercicios equilibrado"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 2
    AND t.orden = 5
    AND l.orden = 1;

  -- Módulo 3, tema 1, lección 1: Contracción muscular
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás describir cómo se produce una contracción muscular y por qué el sistema nervioso, y no solo el músculo, determina cuánta fuerza se genera.

## Desarrollo
### De la señal nerviosa al músculo
El movimiento comienza en el sistema nervioso. Una motoneurona alfa conduce un impulso hasta las fibras que inerva. Ese conjunto, neurona y fibras, es una unidad motora. Cuando el impulso llega, se libera acetilcolina en la unión neuromuscular y se genera un potencial de acción en la fibra.

### El papel del calcio
El potencial de acción se propaga por la membrana y llega al retículo sarcoplásmico, donde se almacena calcio. El calcio se libera y se une a la troponina, lo que desplaza la tropomiosina y deja libres los sitios de unión de la actina. Sin calcio, la miosina no puede unirse y el músculo permanece relajado.

### Puentes cruzados
Con los sitios libres, las cabezas de miosina se unen a la actina y forman puentes cruzados. Cada puente gira y arrastra el filamento de actina hacia el centro del sarcómero. El sarcómero se acorta y el músculo genera tensión. Para que el ciclo continúe se necesita ATP: sin energía, los puentes quedan unidos y el músculo no puede relajarse.

### Reclutamiento
El sistema nervioso aumenta la fuerza de dos maneras: reclutando más unidades motoras y aumentando la frecuencia de descarga. Las unidades motoras se reclutan de menor a mayor tamaño. Por eso, para trabajar fibras de mayor umbral hace falta un esfuerzo considerable, no solo muchas repeticiones.

### Tipos de fibras
Las fibras tipo I son más resistentes a la fatiga y adecuadas para esfuerzos sostenidos. Las tipo II producen más fuerza y se fatigan antes. La proporción varía entre personas, pero el entrenamiento modifica la capacidad de cada fibra y la coordinación nerviosa.

## Ejemplo práctico
Un alumno hace curl con 10 kg y siente que "no le trabaja" el bíceps. El peso no es el problema principal: hace 20 repeticiones rápidas sin llegar cerca del esfuerzo necesario para reclutar fibras de mayor umbral. Se reduce el peso a 12 kg, se controla la bajada y se trabaja en un rango de 8 a 12 repeticiones con una o dos en reserva. La sensación cambia porque cambió el reclutamiento y la tensión, no porque apareciera un músculo nuevo.

## Cierre
- La unidad motora es la neurona y las fibras que inerva.
- El calcio permite la unión de actina y miosina.
- El ATP es necesario para el ciclo y para relajarse.
- Más fuerza requiere más reclutamiento o más frecuencia.
- El esfuerzo determina qué fibras participan.$txt$,
        'objetivos', $obj$["Describir la secuencia de la contracción muscular","Explicar el papel del calcio, la actina, la miosina y el ATP","Relacionar el reclutamiento de unidades motoras con la producción de fuerza"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 3
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 3, tema 2, lección 1: Sistemas energéticos
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar cómo el organismo obtiene energía para entrenar y usar ese conocimiento para ajustar duración de series y descansos.

## Desarrollo
### ATP, la moneda común
Todo movimiento consume ATP. El cuerpo tiene una cantidad pequeña almacenada y debe regenerarla de forma continua. Los tres sistemas energéticos no son compartimentos separados: funcionan al mismo tiempo y uno predomina según la intensidad y la duración del esfuerzo.

### Sistema de fosfágenos
Es el más rápido y el que menos dura. Utiliza ATP almacenado y fosfocreatina para regenerarlo. Predomina en esfuerzos muy breves y explosivos, como una repetición pesada o un salto. Se recupera en gran parte en uno a tres minutos de descanso.

### Glucólisis
La glucólisis degrada glucosa y produce ATP sin necesidad de oxígeno. Predomina en esfuerzos intensos de aproximadamente diez segundos a dos minutos, como una serie de 10 a 15 repeticiones o un sprint corto. Genera subproductos que contribuyen a la acidez y a la fatiga local.

### Sistema oxidativo
El sistema oxidativo utiliza oxígeno para degradar carbohidratos y grasas. Produce ATP más lentamente, pero puede sostener el esfuerzo durante mucho tiempo. Predomina en caminatas, trote suave y series largas con descansos cortos.

### Cómo se combinan
En una serie de sentadilla de 30 segundos, el sistema de fosfágenos aporta al inicio, la glucólisis toma el relevo y el sistema oxidativo participa en la recuperación entre series. El entrenamiento de fuerza no es "anaeróbico puro": el metabolismo aeróbico también sostiene la recuperación.

### Implicación práctica
Series muy cortas y pesadas dependen de fosfágenos y necesitan descansos más largos. Series de 10 a 15 repeticiones con descansos cortos acumulan metabolitos y generan más estrés local. Ninguno es mejor por sí solo: se elige según el objetivo.

## Ejemplo práctico
Un alumno quiere mejorar su press de banca y hace series de 15 repeticiones con 40 segundos de descanso. Se cansa mucho y la carga no sube. Para fuerza, se cambia a series de 4 a 6 repeticiones con 2 a 3 minutos de descanso, que permiten recuperar fosfágenos y mantener calidad. Para hipertrofia, se mantiene un rango medio con descansos de 1 a 2 minutos. El sistema energético no cambió, cambió la forma de dosificar el esfuerzo.

## Cierre
- Los tres sistemas funcionan a la vez y uno predomina.
- Fosfágenos: esfuerzos muy breves y potentes.
- Glucólisis: esfuerzos intensos de decenas de segundos a dos minutos.
- Oxidativo: esfuerzos prolongados y recuperación.
- La duración y el descanso deben corresponder al objetivo.$txt$,
        'objetivos', $obj$["Describir los tres sistemas energéticos y su predominio según la duración","Explicar por qué se activan de forma simultánea","Aplicar el concepto al diseño de series y descansos"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 3
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 3, tema 3, lección 1: Hipertrofia y mecanotransducción
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar por qué el músculo crece y qué papel tienen la tensión mecánica, el estrés metabólico y la recuperación. También podrás evitar la idea de que "más dolor significa más crecimiento".

## Desarrollo
### Qué es la hipertrofia
La hipertrofia es el aumento del tamaño de la fibra muscular. Ocurre por un aumento de proteínas contráctiles y, con el tiempo, por la incorporación de nuevos núcleos que permiten sostener un volumen mayor de citoplasma. No es lo mismo que fuerza: la fuerza también mejora por coordinación nerviosa y por técnica.

### Tensión mecánica
El estímulo principal es la tensión mecánica. Las fibras detectan la deformación y la transmiten al interior celular mediante proteínas de la membrana y del citoesqueleto. Ese proceso se llama mecanotransducción. La señal activa rutas como mTOR, que promueven la síntesis de proteínas.

La tensión depende de la carga, del número de fibras reclutadas y del tiempo bajo tensión. Una serie pesada con pocas repeticiones y una serie moderada cerca del fallo pueden generar tensión suficiente por caminos distintos.

### Estrés metabólico y daño
El estrés metabólico, asociado a la acumulación de subproductos y a la congestión, también se relaciona con la hipertrofia, aunque su contribución exacta sigue en estudio. El daño muscular no es un requisito: entrenar con dolor intenso y recuperación incompleta puede reducir el volumen total y empeorar el resultado.

### El papel de la recuperación
La síntesis de proteínas aumenta después del entrenamiento y se mantiene elevada durante horas. Dormir, comer suficiente proteína y respetar el descanso permiten que esa síntesis supere la degradación. Sin recuperación, el estímulo se convierte en fatiga acumulada.

### Hipertrofia frente a fuerza
Un programa de fuerza prioriza cargas altas y pocas repeticiones. Uno de hipertrofia busca suficiente tensión con volumen tolerable. Ambos se solapan, pero no son idénticos. Un atleta puede volverse más fuerte sin ganar mucho tamaño y viceversa.

## Ejemplo práctico
Dos alumnos entrenan el mismo grupo dos veces por semana. El primero hace 4 series de 6 repeticiones pesadas; el segundo, 3 series de 12 a 15 cerca del fallo. Ambos ganan masa muscular en 12 semanas, pero el primero mejora más en fuerza máxima y el segundo tolera más volumen. La diferencia no es "mejor o peor": es el estímulo dominante y el objetivo.

## Cierre
- La hipertrofia es crecimiento de la fibra, no solo del músculo visible.
- La tensión mecánica es el estímulo principal.
- El estrés metabólico colabora, pero no es obligatorio.
- El daño muscular no es la meta.
- Sin recuperación no hay adaptación.$txt$,
        'objetivos', $obj$["Explicar qué estímulos se asocian a la hipertrofia","Describir la mecanotransducción y el papel de la tensión mecánica","Diferenciar hipertrofia de fuerza y de daño muscular"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 3
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 3, tema 4, lección 1: Fatiga y recuperación
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar de dónde viene la fatiga, cómo se manifiesta y qué hacer para que no se acumule hasta arruinar el programa.

## Desarrollo
### Fatiga central y periférica
La fatiga periférica ocurre en el músculo: se agotan sustratos, se acumulan metabolitos y disminuye la capacidad de generar fuerza. La fatiga central ocurre en el sistema nervioso: baja el reclutamiento, empeora la coordinación y aumenta la percepción de esfuerzo.

En la práctica se mezclan. Después de una serie pesada de sentadilla, las piernas fallan (periférica) y también cuesta concentrarse para la siguiente serie (central).

### Fatiga aguda y acumulada
La fatiga aguda aparece en una sesión y se resuelve con descanso. La fatiga acumulada se instala durante semanas de entrenamiento intenso sin suficiente recuperación. Se manifiesta como estancamiento, sueño irregular, irritabilidad, frecuencia cardíaca elevada en reposo o pérdida de motivación.

### Qué la produce
Contribuyen el volumen alto, la intensidad alta, el poco sueño, el estrés laboral, la restricción calórica y la falta de descanso entre sesiones. La carga total no es solo el entrenamiento: es todo lo que el cuerpo tiene que recuperar.

### Estrategias
- Dormir entre 7 y 9 horas.
- Alternar semanas de carga y semanas de descarga.
- Reducir volumen antes que intensidad cuando hay fatiga.
- Mantener proteína y calorías suficientes.
- Separar sesiones intensas del mismo grupo.
- Usar autorregulación: si el rendimiento cae dos sesiones seguidas, ajustar.

### Señales de alarma
Dolor que no mejora con el descanso, lesiones repetidas, insomnio persistente o pérdida de peso no intencional requieren evaluación profesional. El entrenador ajusta la carga, no diagnostica.

## Ejemplo práctico
Un alumno lleva seis semanas subiendo volumen de sentadilla. En la quinta semana la carga se estanca, duerme peor y llega cansado a las sesiones. En lugar de añadir una serie más, se programa una semana de descarga con la misma técnica y la mitad del volumen. Al volver, recupera la carga anterior y supera su marca en dos semanas. La descarga no fue perder tiempo: fue permitir la adaptación.

## Cierre
- La fatiga tiene componentes centrales y periféricos.
- La fatiga acumulada se detecta por tendencias, no por una sesión.
- El sueño, la nutrición y la descarga son parte del plan.
- Ante señales de alarma, se deriva a un profesional de la salud.$txt$,
        'objetivos', $obj$["Distinguir fatiga central y periférica","Reconocer señales de fatiga acumulada","Aplicar estrategias de recuperación dentro del plan"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 3
    AND t.orden = 4
    AND l.orden = 1;

  -- Módulo 4, tema 1, lección 1: Torque y palancas en el ejercicio
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar por qué un ejercicio se siente más difícil en cierto ángulo y cómo la posición del cuerpo cambia la demanda muscular.

## Desarrollo
### Qué es el torque
El torque es la capacidad de una fuerza para producir rotación alrededor de un eje. Se calcula multiplicando la fuerza por la distancia perpendicular entre la línea de acción de la fuerza y el eje. La unidad es el newton metro.

En el cuerpo, el músculo aplica fuerza a través de un tendón y el hueso actúa como palanca. Cuanto mayor es el brazo de momento, mayor es el torque para la misma fuerza.

### Palancas del cuerpo
La mayoría de las articulaciones funcionan como palancas de tercera clase: la fuerza muscular se aplica entre el eje y la carga. Eso favorece la velocidad y el rango, pero exige más fuerza muscular para mover una carga externa.

En una flexión de codo con mancuerna, el bíceps aplica fuerza cerca del codo y la carga está en la mano. El brazo de momento de la carga es largo, por eso el ejercicio se vuelve más difícil cuando el antebrazo está horizontal.

### Punto de desventaja mecánica
El punto donde el torque de la carga es mayor o donde el músculo tiene peor ventaja se conoce como punto de desventaja o sticking point. En el press de banca suele aparecer a medio recorrido. En la sentadilla, al salir del punto más bajo.

Reconocerlo permite entrenar esa zona con variantes, pausas o cargas específicas.

### Cambiar el énfasis
La posición modifica el brazo de momento y la longitud muscular. Inclinar el banco cambia el énfasis del pectoral. Adelantar el tronco en una sentadilla cambia la demanda de cadera y rodilla. Elevar los pies en una flexión cambia el rango y la tensión.

No existe una posición universalmente "correcta": existe la posición que corresponde al objetivo y a la anatomía de la persona.

## Ejemplo práctico
Un alumno hace elevaciones laterales con mancuernas y solo siente el hombro al inicio. Al analizar, el codo está casi recto y la mancuerna pasa lejos del cuerpo. Se flexiona ligeramente el codo y se inclina el tronco unos grados, lo que mantiene la tensión en el deltoides medio durante más recorrido. No se cambió el peso: se cambió el brazo de momento.

## Cierre
- Torque es fuerza por distancia perpendicular.
- La mayoría de articulaciones funcionan como palancas de tercera clase.
- El punto de desventaja explica dónde falla una repetición.
- La posición cambia el énfasis muscular.
- Ajusta la técnica al objetivo y a la anatomía.$txt$,
        'objetivos', $obj$["Calcular el torque en una situación simple","Explicar cómo el brazo de momento cambia la dificultad","Ajustar la posición para modificar el énfasis muscular"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 4
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 4, tema 2, lección 1: Técnica: Sentadilla
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás enseñar una sentadilla segura y eficaz, corregir los errores más comunes y adaptar la variante a la movilidad de cada alumno.

## Desarrollo
### Preparación
Coloca la barra sobre la espalda alta o media, según la variante. Aprieta los omóplatos y genera presión abdominal antes de descolgar. Los pies se separan aproximadamente al ancho de los hombros o algo más, con las puntas ligeramente hacia afuera.

### Descenso
Inicia con una flexión simultánea de cadera y rodilla. Mantén la columna neutra y el peso repartido en todo el pie. Las rodillas siguen la dirección de los pies; pueden avanzar por delante de los dedos sin que eso sea un error. Baja hasta donde puedas mantener el control y la columna estable.

### Subida
Empuja el suelo y extiende cadera y rodilla a la vez. Evita que la cadera suba antes que el pecho. Mantén la presión abdominal hasta pasar el punto de desventaja.

### Errores frecuentes
- Talones que se levantan: revisa movilidad de tobillo o cambia a una elevación temporal.
- Rodillas que colapsan hacia adentro: reduce carga y trabaja abducción de cadera.
- Columna que se redondea al bajar: limita profundidad y mejora control.
- Mirada al techo y pérdida de neutro: mira al frente o ligeramente abajo.

### Variantes
La sentadilla trasera carga más la espalda. La frontal enfatiza el cuádriceps y el tronco. La goblet es útil para aprender el patrón con menos carga axial. La profundidad depende de la movilidad y del objetivo, no de una norma única.

## Ejemplo práctico
Una alumna no logra bajar por debajo de la paralela sin que los talones se despeguen. Se prueba una elevación de talón de dos centímetros y la sentadilla mejora de inmediato. Durante cuatro semanas se trabaja movilidad de tobillo y se mantiene la elevación. Después se retira y conserva la profundidad. La solución no fue "forzar la rodilla", fue dar el rango que faltaba.

## Cierre
- La barra se apoya con los omóplatos apretados y el core activo.
- Cadera y rodilla descienden juntas.
- Las rodillas pueden avanzar; deben seguir la línea de los pies.
- La profundidad se adapta a la movilidad y al control.
- Corrige la causa antes de añadir carga.$txt$,
        'objetivos', $obj$["Ejecutar una sentadilla con control de tronco y rodilla","Identificar errores frecuentes y sus correcciones","Adaptar la profundidad y la posición según la persona"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 4
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 4, tema 2, lección 2: Técnica: Peso muerto rumano
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás enseñar una bisagra de cadera con control y explicar por qué el peso muerto rumano enfatiza los isquiosurales y el glúteo.

## Desarrollo
### Qué es una bisagra
La bisagra de cadera es un movimiento en el que la cadera va hacia atrás mientras el tronco se inclina y las rodillas se flexionan poco. Es distinta de la sentadilla, donde la rodilla se flexiona mucho más.

### Preparación
Sujeta la barra con las manos frente a los muslos, pies al ancho de cadera. Aprieta el core, mantén la columna neutra y desbloquea ligeramente las rodillas.

### Descenso
Lleva la cadera hacia atrás y deja que la barra baje pegada a las piernas. El tronco se inclina como una tabla, sin redondear la espalda. Detente cuando sientas estiramiento en los isquiosurales y ya no puedas mantener la columna neutra.

### Subida
Empuja la cadera hacia adelante y extiende el cuerpo. No hiperextiendas la espalda al final. La barra debe recorrer una línea vertical cerca del cuerpo.

### Errores frecuentes
- Convertirlo en sentadilla: demasiada flexión de rodilla y poco recorrido de cadera.
- Redondear la espalda al bajar: reduce el rango y revisa la carga.
- Barra separada del cuerpo: aumenta el torque en la columna.
- Hiperextensión al final: termina en posición neutra, no arqueado.

### Diferencia con el peso muerto convencional
El convencional parte del suelo y exige más flexión de rodilla. El rumano parte de pie y se centra en la cadera. Ambos son útiles, pero no entrenan lo mismo.

## Ejemplo práctico
Un alumno hace peso muerto rumano con 80 kg, pero la barra se separa del cuerpo y la espalda se redondea en la parte baja. Se baja a 60 kg, se coloca la barra a ras de muslo y se marca el rango con un tope. En tres semanas recupera 80 kg con columna neutra y nota más trabajo en los isquiosurales. La carga bajó para que la técnica subiera.

## Cierre
- La bisagra lleva la cadera atrás con poca flexión de rodilla.
- La barra se mantiene cerca del cuerpo.
- El rango termina cuando se pierde la columna neutra.
- No hiperextiendas al final.
- Menos carga con técnica estable es más productivo que más carga con compensaciones.$txt$,
        'objetivos', $obj$["Ejecutar una bisagra de cadera con columna neutra","Diferenciar peso muerto rumano de peso muerto convencional","Corregir errores de recorrido y de tensión"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 4
    AND t.orden = 2
    AND l.orden = 2;

  -- Módulo 4, tema 2, lección 3: Técnica: Press de banca
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás enseñar un press de banca estable, ajustar el agarre y el recorrido, y reconocer los errores que aumentan el riesgo en el hombro.

## Desarrollo
### Base y estabilidad
Apoya los pies en el suelo y mantén los glúteos en el banco. Antes de descolgar la barra, retrae y deprime la escápula: lleva los omóplatos hacia abajo y hacia la columna. Esa base protege el hombro y da estabilidad.

### Agarre
El agarre suele ser algo más ancho que los hombros, sin llegar a una apertura excesiva. Un agarre demasiado estrecho aumenta el recorrido y la demanda del tríceps; uno demasiado ancho acorta el recorrido y puede incomodar el hombro.

### Descenso y subida
Baja la barra con control hacia la línea del pecho o ligeramente por debajo, según la variante. Los codos no se abren a 90 grados: un ángulo de aproximadamente 45 a 70 grados respecto al tronco suele ser más cómodo para el hombro. Empuja hasta extender los codos sin perder la escápula.

### Errores frecuentes
- Hombros adelantados y escápula suelta.
- Rebote en el pecho.
- Glúteos levantados del banco.
- Codos completamente abiertos.
- Barra que sube en diagonal hacia la cara.

### Seguridad
Con cargas altas, usa un compañero o barras de seguridad. No entrenes al fallo sin protección. Si aparece dolor en el hombro anterior, revisa técnica y consulta a un profesional si persiste.

## Ejemplo práctico
Un alumno levanta 70 kg pero siente pinchazos en el hombro. En video se ve que abre los codos casi 90 grados y pierde la retracción escapular. Se reduce a 50 kg, se corrige la base y se acerca el agarre dos centímetros. En cuatro semanas vuelve a 70 kg sin molestia. El problema no era la carga, era la posición.

## Cierre
- Retrae y deprime la escápula antes de bajar la barra.
- Mantén los pies y los glúteos estables.
- Codos a un ángulo cómodo, no completamente abiertos.
- Controla el descenso y evita el rebote.
- Usa protección con cargas altas.$txt$,
        'objetivos', $obj$["Ejecutar un press de banca con escápula estable","Ajustar agarre, codo y recorrido","Prevenir errores que sobrecargan el hombro"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 4
    AND t.orden = 2
    AND l.orden = 3;

  -- Módulo 4, tema 2, lección 4: Técnica: Remo y Jalón
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás enseñar un remo y un jalón en los que la espalda haga el trabajo principal y el bíceps sea un colaborador, no el motor.

## Desarrollo
### La secuencia correcta
En un remo o un jalón, el orden es escápula, brazo y codo. Primero se retrae y deprime la escápula, después el codo viaja hacia el cuerpo y solo al final se flexiona. Si el codo se flexiona primero, el dorsal pierde tensión.

### Remo con barra
Inclina el tronco con una bisagra de cadera, columna neutra y core activo. Lleva la barra hacia el abdomen bajo y junta los omóplatos al final. Evita balancear el tronco para ganar impulso.

### Remo con mancuerna
Apoya una rodilla y una mano en el banco. Mantén la espalda plana y lleva la mancuerna hacia la cadera, no hacia el hombro. El codo debe viajar cerca del cuerpo.

### Jalón al pecho
Siéntate con el tronco ligeramente inclinado hacia atrás y la escápula deprimida. Lleva la barra hacia la parte alta del pecho, no detrás del cuello. Controla la subida y no dejes que el peso tire de ti.

### Errores frecuentes
- Encoger los hombros en lugar de retraer la escápula.
- Usar el impulso de la cadera en el remo.
- Jalar con los codos antes que con la espalda.
- Rango incompleto por demasiada carga.
- Barra detrás del cuello en el jalón.

## Ejemplo práctico
Una alumna hace jalón con 45 kg y siente solo los brazos. Se baja a 35 kg, se le pide iniciar con la escápula y pensar en llevar los codos hacia los bolsillos. En la primera serie ya nota el dorsal. En dos semanas vuelve a 45 kg con mejor control y menos fatiga en el bíceps.

## Cierre
- Escápula primero, brazo después, codo al final.
- La barra va hacia el abdomen o la cadera, no hacia el cuello.
- Evita el impulso del tronco.
- Menos carga con secuencia correcta entrena más la espalda.
- El bíceps ayuda, pero no debe ser el motor.$txt$,
        'objetivos', $obj$["Ejecutar un remo y un jalón con secuencia escapular correcta","Diferenciar el trabajo de dorsal y de bíceps","Corregir el uso de impulso"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 4
    AND t.orden = 2
    AND l.orden = 4;

  -- Módulo 4, tema 3, lección 1: Rango de movimiento: evidencia y aplicación
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás decidir qué rango de movimiento usar en cada ejercicio, sin caer en la idea de que "más rango siempre es mejor" ni en la de "solo importa la parte media".

## Desarrollo
### Rango completo y rango útil
El rango completo es el recorrido que la articulación permite sin dolor ni compensaciones. El rango útil es el tramo donde el músculo sigue bajo tensión y puede controlar la carga. No siempre coinciden: en algunos ejercicios el final del recorrido descarga el músculo y en otros lo pone en elongación.

### Qué dice la evidencia
Las revisiones disponibles tienden a favorecer los rangos completos para la hipertrofia, especialmente cuando incluyen la posición de elongación. Sin embargo, el rango óptimo depende de la articulación, del ejercicio y de la persona. Un rango completo forzado con dolor no es mejor que un rango algo menor con control.

### Rango y riesgo
Ampliar el rango aumenta el brazo de momento y la tensión en el tejido. Eso puede ser productivo si la carga se ajusta, y riesgoso si se hace con demasiado peso. La progresión del rango debe ser gradual, como la progresión de la carga.

### Cuándo usar parciales
Los parciales pueden ser útiles para acumular volumen en una zona específica, para trabajar alrededor de una molestia o para reforzar el punto de desventaja. No reemplazan al rango completo como base del programa.

### Cómo evaluarlo
Observa si la persona compensa con la columna, si pierde control al final del recorrido o si el dolor aparece en un ángulo concreto. Ajusta el rango a lo que puede controlar hoy, no a lo que debería poder hacer.

## Ejemplo práctico
Un alumno hace press inclinado con mancuernas y baja hasta que los codos quedan muy por debajo del banco. Refiere molestia en el hombro. Se limita el descenso hasta donde mantiene la escápula estable y el dolor desaparece. Después de cuatro semanas de movilidad y control, recupera parte del rango sin molestia. El rango no se eliminó: se recuperó de forma progresiva.

## Cierre
- Rango completo no es sinónimo de forzar.
- La evidencia favorece rangos amplios con control.
- El rango útil depende del ejercicio y de la persona.
- Los parciales son una herramienta, no la base.
- Progresa el rango como progresas la carga.$txt$,
        'objetivos', $obj$["Explicar qué se entiende por rango completo y rango útil","Aplicar el rango adecuado según articulación y objetivo","Reconocer cuándo un rango parcial es una herramienta y cuándo un error"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 4
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 5, tema 1, lección 1: Carga y repeticiones: evidencia
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás usar con precisión los términos de carga y esfuerzo, y elegir un rango de repeticiones con criterio en lugar de repetir fórmulas vacías.

## Desarrollo
### Definiciones que conviene fijar
La repetición máxima (1RM) es la carga máxima que se puede levantar una vez con técnica aceptable. El porcentaje de 1RM expresa la carga relativa a esa marca. Las repeticiones en reserva (RIR) indican cuántas repeticiones quedaban antes del fallo técnico. El esfuerzo percibido (RPE) es una escala subjetiva de 1 a 10, donde 10 corresponde al esfuerzo máximo.

Una serie con RIR 2 deja dos repeticiones posibles. En la escala RPE de 10 puntos, un RIR 2 suele equivaler a un RPE 8. La relación es aproximada y mejora con la práctica.

### Qué dice la evidencia
La hipertrofia puede lograrse en un rango amplio de cargas, aproximadamente entre 5 y 30 repeticiones, siempre que el esfuerzo sea suficiente. Un meta-análisis de Schoenfeld y colaboradores (J Sports Sci, 2017; PMID 27433992) encontró que el volumen semanal se relaciona con la hipertrofia, con rendimientos decrecientes. Otro meta-análisis (J Strength Cond Res, 2017; PMID 28834797) mostró que cargas bajas y altas producen hipertrofia similar cuando el esfuerzo se iguala.

La fuerza máxima, en cambio, responde mejor a cargas más altas. Por eso un programa de fuerza suele usar series de 1 a 6 repeticiones, mientras uno de hipertrofia puede moverse entre 6 y 20 o más.

### Cómo elegir
- Fuerza: 1 a 6 repeticiones, cargas altas, descansos largos.
- Hipertrofia: 6 a 20 repeticiones, esfuerzo moderado a alto.
- Resistencia muscular: 15 a 30 repeticiones con esfuerzo alto.
- Aprendizaje técnico: cargas moderadas, repeticiones controladas, lejos del fallo.

El rango no es una regla rígida. Un alumno con poco control puede hipertrofiar con 12 repeticiones y otro necesita 6 para tolerar mejor la sesión.

### El error de copiar porcentajes
Los porcentajes de 1RM solo son útiles si el 1RM está bien medido o estimado. En principiantes conviene trabajar por RIR y por calidad de ejecución antes que por tablas.

## Ejemplo práctico
Un alumno quiere ganar masa muscular y hace 4 series de 10 con un peso que podría levantar 20 veces. Está lejos del estímulo necesario. Se sube la carga para que termine cada serie con 2 repeticiones en reserva. La sesión se vuelve más exigente, pero el volumen total se mantiene. En ocho semanas gana masa y mejora la técnica, sin necesidad de cambiar el rango.

## Cierre
- 1RM, %1RM, RIR y RPE describen cosas distintas.
- La hipertrofia ocurre en un rango amplio si el esfuerzo es suficiente.
- La fuerza máxima prefiere cargas altas.
- El rango se elige por objetivo y por tolerancia.
- En principiantes, RIR y técnica valen más que los porcentajes.$txt$,
        'objetivos', $obj$["Definir 1RM, porcentaje de 1RM, RIR y RPE","Explicar por qué distintos rangos de repeticiones pueden hipertrofiar","Elegir carga y repeticiones según el objetivo"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 5
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 5, tema 2, lección 1: Volumen semanal: Schoenfeld 2017
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás definir volumen de forma operativa, interpretar la relación dosis-respuesta y ajustar las series semanales sin copiar cifras absolutas.

## Desarrollo
### Qué cuenta como volumen
En la práctica, el volumen se mide en series efectivas por grupo muscular por semana. Una serie efectiva es aquella que se acerca al esfuerzo suficiente para estimular el músculo. Calentar con poco peso no cuenta igual que una serie llevada cerca del fallo.

También se usa el volumen como carga total (series por repeticiones por peso), pero para hipertrofia la cuenta por grupo muscular es más útil.

### La relación dosis-respuesta
El meta-análisis de Schoenfeld, Ogborn y Krieger (J Sports Sci, 2017; PMID 27433992) analizó la relación entre volumen semanal y aumento de masa muscular. El resultado muestra que más volumen se asocia con más hipertrofia, pero con rendimientos decrecientes: cada serie adicional aporta menos que la anterior y llega un punto en que la recuperación se vuelve el límite.

### Un rango práctico
Para la mayoría de personas, un rango de aproximadamente 10 a 20 series semanales por grupo muscular es un punto de partida razonable. Algunos progresan con 8 y otros toleran más de 20. La cifra no es una receta: es un rango para empezar y ajustar.

### Cómo progresar el volumen
Se empieza en la parte baja del rango y se sube si el alumno progresa, duerme bien y no acumula dolor. Si el rendimiento cae dos semanas seguidas, el volumen es demasiado alto para ese contexto. La descarga también forma parte de la gestión del volumen.

### Volumen y calidad
Más series con técnica deteriorada no equivalen a más estímulo. Una serie efectiva requiere tensión y control. Es mejor bajar el número y mantener la calidad que sumar series de relleno.

## Ejemplo práctico
Un alumno entrena pecho con 6 series semanales y se estanca. Se sube a 12 series repartidas en dos sesiones, manteniendo 1 o 2 repeticiones en reserva. Durante cuatro semanas progresa. Luego intenta 18 series y el rendimiento cae. Se queda en 14. El volumen óptimo no es el más alto: es el más alto que puede recuperar.

## Cierre
- El volumen se cuenta en series efectivas por grupo y semana.
- Más volumen ayuda, con rendimientos decrecientes.
- Un rango de 10 a 20 series es un punto de partida, no una ley.
- La recuperación limita el volumen útil.
- Calidad de serie antes que cantidad.$txt$,
        'objetivos', $obj$["Explicar la relación entre volumen semanal e hipertrofia","Aplicar un rango práctico de series por grupo muscular","Ajustar el volumen según recuperación y respuesta"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 5
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 5, tema 3, lección 1: Proximidad al fallo: Refalo 2023
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás decidir cuán cerca del fallo entrenar cada serie y explicar por qué el fallo no es obligatorio para ganar masa muscular.

## Desarrollo
### Dos tipos de fallo
El fallo muscular ocurre cuando ya no se puede completar una repetición con la técnica prevista. El fallo técnico aparece antes: la repetición sale, pero con compensaciones que cambian el ejercicio. Para programar, el fallo técnico es la referencia útil.

### Qué dice la evidencia
Una revisión sistemática con meta-análisis de Refalo y colaboradores (Sports Med, 2023; PMID 36334240) comparó entrenar al fallo con entrenar cerca del fallo. La hipertrofia fue similar cuando el esfuerzo se igualaba, y entrenar al fallo generó más fatiga. La conclusión práctica es que no hace falta llegar al fallo en todas las series.

### RIR como herramienta
Programar RIR 1 a 3 permite acumular volumen con menos fatiga. En ejercicios multiarticulares y con cargas altas, un RIR 2 o 3 suele ser suficiente. En aislamientos y en series finales, un RIR 0 o 1 puede ser razonable si la técnica se mantiene.

### Cuándo el fallo puede servir
- Para aprender a calibrar el esfuerzo.
- En la última serie de un ejercicio seguro.
- En máquinas o aislamientos con bajo riesgo.
- En pruebas puntuales, no como norma diaria.

### Cuándo evitarlo
- En sentadilla, peso muerto y press con barra libre sin protección.
- Cuando la técnica se deteriora antes que el músculo.
- En semanas de alta acumulación o poco sueño.
- En principiantes que aún no controlan el movimiento.

## Ejemplo práctico
Una alumna hace sentadilla y press de banca el mismo día. En sentadilla trabaja con RIR 2 y en press llega al fallo en la última serie. Al día siguiente no puede completar su sesión de espalda por fatiga general. Se cambia el press a RIR 1 y la sentadilla se mantiene en RIR 2. La calidad de la semana mejora y el volumen total sube. El fallo no era necesario para progresar.

## Cierre
- Fallo muscular y fallo técnico no son lo mismo.
- La hipertrofia es similar cerca del fallo con menos fatiga.
- RIR 1 a 3 es una zona práctica para la mayoría de series.
- El fallo se usa con intención, no por costumbre.
- La técnica manda sobre el número de repeticiones.$txt$,
        'objetivos', $obj$["Definir fallo técnico y fallo muscular","Explicar qué dice la evidencia sobre entrenar cerca del fallo","Programar RIR de forma segura y sostenible"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 5
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 5, tema 4, lección 1: Descanso, frecuencia y progresión
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás ajustar descansos, frecuencia y progresión para que el volumen planificado se convierta en estímulo real y no en fatiga.

## Desarrollo
### Descanso entre series
El descanso determina cuánto se recupera la capacidad de producir fuerza. En ejercicios multiarticulares pesados, 2 a 3 minutos permiten mantener la carga y la técnica. En aislamientos, 60 a 90 segundos suelen ser suficientes. Descansos muy cortos acumulan fatiga y reducen las repeticiones de las series siguientes.

No hay un descanso universal. Si la siguiente serie pierde muchas repeticiones o la técnica se rompe, el descanso fue corto para ese objetivo.

### Frecuencia
Repartir el volumen en dos sesiones por grupo muscular suele ser más eficiente que acumularlo en una sola. Con dos sesiones, cada una puede tener menos series y mejor calidad. La frecuencia no es un fin en sí mismo: es una forma de distribuir el volumen.

Para la mayoría de alumnos, entrenar cada grupo dos veces por semana es un punto de partida sólido. Algunos avanzados necesitan más frecuencia para acumular volumen; otros progresan con menos.

### Progresión medible
La progresión puede ser por carga, repeticiones, series, rango o calidad técnica. Lo importante es registrar una variable y cambiarla de forma controlada. Sin registro, la memoria engaña.

Un sistema simple: doble progresión. Se elige un rango de repeticiones, por ejemplo 8 a 12. Se sube el peso cuando se completan las 12 en todas las series con RIR 2. Si no se llega, se mantiene el peso y se suman repeticiones.

### Cuándo no progresar
Si el alumno duerme mal, está en déficit calórico agresivo o vuelve de una pausa, mantener la carga puede ser la decisión correcta. Progresar no es subir siempre: es adaptar el estímulo al contexto.

## Ejemplo práctico
Un alumno entrena espalda una vez por semana con 16 series. Las últimas series son de baja calidad y al día siguiente no puede rendir en pierna. Se reparte en dos sesiones de 8 series. La calidad mejora, el volumen semanal se mantiene y la fatiga baja. La frecuencia no añadió trabajo: lo distribuyó mejor.

## Cierre
- Descansos largos en multiarticulares pesados, más cortos en aislamientos.
- Dos sesiones por grupo suelen distribuir mejor el volumen.
- Progresa una variable a la vez y regístrala.
- La doble progresión es simple y medible.
- Adapta la progresión al contexto, no solo al calendario.$txt$,
        'objetivos', $obj$["Elegir descansos según ejercicio y objetivo","Distribuir la frecuencia semanal por grupo muscular","Diseñar una progresión medible"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 5
    AND t.orden = 4
    AND l.orden = 1;

  -- Módulo 5, tema 5, lección 1: Periodización y caso práctico de estancamiento
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar los modelos de periodización más usados y resolver un estancamiento con un procedimiento ordenado, sin cambiar todo el plan a la vez.

## Desarrollo
### Qué es periodizar
Periodizar es organizar el entrenamiento en el tiempo para que el estímulo cambie y la fatiga no se acumule sin control. No es un requisito exclusivo del atleta avanzado: cualquier plan con semanas de carga y descarga ya es una forma simple de periodización.

### Modelos frecuentes
- Lineal: la intensidad sube y el volumen baja a lo largo de las semanas.
- Por bloques: se acumulan fases con objetivos distintos, por ejemplo hipertrofia, fuerza y puesta a punto.
- Autorregulada: la carga del día se ajusta según RIR, RPE o rendimiento.

Ninguno es superior en todos los casos. La elección depende del objetivo, del calendario y de la experiencia del alumno.

### Descarga
Una descarga reduce el volumen, la intensidad o ambos durante una semana. Sirve para disipar fatiga y permitir que la adaptación se exprese. No es una semana perdida: es parte del plan.

### Diagnosticar un estancamiento
Antes de cambiar el programa, revisa cinco cosas:
1. ¿Está comiendo y durmiendo lo suficiente?
2. ¿El volumen semanal es recuperable?
3. ¿La técnica se deterioró?
4. ¿La carga se estancó en todos los ejercicios o solo en uno?
5. ¿Hubo un cambio de contexto, como estrés o viaje?

Si el problema es recuperación, la solución no es más volumen. Si el problema es falta de estímulo, la solución no es descansar más.

## Ejemplo práctico
Un alumno lleva ocho semanas subiendo peso en sentadilla. En las últimas tres no supera 100 kg y llega cansado. Se revisan los datos: duerme seis horas, entrena cinco días y no ha hecho descarga. Se aplica una semana de descarga con 50 % del volumen y la misma técnica. A la vuelta, sube a 102,5 kg. Después se reduce un día de entrenamiento y se mantiene el volumen por sesión. El estancamiento no era falta de esfuerzo, era exceso de fatiga.

## Cierre
- Periodizar es organizar el estímulo y la fatiga en el tiempo.
- Lineal, por bloques y autorregulada son herramientas, no dogmas.
- La descarga forma parte del plan.
- Antes de cambiar el programa, revisa sueño, volumen, técnica y contexto.
- Un cambio a la vez permite saber qué funcionó.$txt$,
        'objetivos', $obj$["Diferenciar periodización lineal, por bloques y autorregulada","Diagnosticar un estancamiento con datos","Aplicar una descarga y un ajuste de variables"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 5
    AND t.orden = 5
    AND l.orden = 1;

  -- Módulo 6, tema 1, lección 1: Entrevista inicial completa
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás conducir una entrevista inicial ordenada, distinguir los datos que cambian el plan de los que solo decoran la ficha y detectar cuándo derivar antes de entrenar.

## Desarrollo
### Por qué la entrevista define el programa
Un plan no empieza en la hoja de ejercicios. Empieza con información: qué quiere la persona, qué hizo antes, cuánto tiempo tiene, qué le duele y qué equipo tiene disponible. Sin esos datos, cualquier programa es una suposición.

### Bloques de la entrevista
1. Objetivo y plazo: qué quiere lograr y para cuándo.
2. Historial de entrenamiento: experiencia, ejercicios conocidos, lesiones previas.
3. Salud y medicación: condiciones diagnosticadas, molestias actuales, autorización médica cuando corresponda.
4. Disponibilidad: días, duración de sesión, horario y viajes.
5. Equipamiento: gimnasio, casa, material disponible.
6. Alimentación y sueño: hábitos generales, sin prescribir dietas.
7. Preferencias y barreras: qué disfruta, qué evita y por qué.

### Preguntas que abren información
En lugar de preguntar "¿tienes alguna lesión?", conviene preguntar "¿hay algún movimiento que te moleste o que evites?". En lugar de "¿comes bien?", conviene preguntar "¿cómo es un día habitual de comidas?". Las preguntas concretas producen respuestas útiles.

### Señales para derivar
Dolor torácico, desmayos, mareos con el esfuerzo, dolor articular que aumenta, pérdida de peso no intencional o una condición cardíaca conocida requieren evaluación médica antes de un programa intenso. El entrenador no diagnostica ni autoriza: deriva.

### Convertir datos en decisiones
Si el alumno tiene tres días y 45 minutos, el plan no puede tener cinco sesiones de 90 minutos. Si tiene dolor lumbar al peso muerto, se elige una variante con menos carga axial. La entrevista no es un trámite: es el primer acto de programación.

## Ejemplo práctico
Una persona de 38 años quiere "tonificar" y tiene dos días disponibles. En la entrevista aparece que duerme cinco horas, trabaja de pie y tiene molestia lumbar al estar mucho tiempo sentada. El plan se diseña con dos sesiones full body de 45 minutos, énfasis en bisagra de cadera y core, y una pauta de sueño. No se promete un cambio en cuatro semanas: se fija un control a las seis.

## Cierre
- La entrevista recoge objetivo, historial, salud, tiempo, equipo y hábitos.
- Las preguntas concretas producen información útil.
- Las señales de alarma se derivan, no se gestionan con entrenamiento.
- Los datos deben cambiar el plan, no solo llenar la ficha.
- Sin plazo y sin contexto, el objetivo no es medible.$txt$,
        'objetivos', $obj$["Diseñar una entrevista inicial que recoja la información necesaria","Detectar señales que requieren evaluación médica previa","Convertir la información en decisiones de programación"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 6
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 6, tema 2, lección 1: Estructura de planificación
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás armar una sesión y una semana completas, con orden, dosificación y criterios de ajuste.

## Desarrollo
### La sesión
Una sesión útil tiene tres partes. El calentamiento prepara articulaciones, eleva la temperatura y ensaya el movimiento. La parte principal contiene los ejercicios que buscan el objetivo. El cierre baja la intensidad y deja registro de lo hecho.

El calentamiento no es estiramiento pasivo de veinte minutos. Es movimiento progresivo: movilidad dinámica, activación y series de aproximación con carga creciente.

### Orden de los ejercicios
Lo más exigente va primero, cuando hay más energía y control. Después se colocan los accesorios. Si un ejercicio es prioritario para el objetivo, no se deja para el final cuando la técnica ya se deterioró.

### El microciclo
Un microciclo es la organización de una semana. Debe incluir los grupos musculares con la frecuencia prevista, dejar al menos un día de descanso o trabajo ligero y respetar el calendario real del alumno. Un plan de cuatro días que se convierte en dos no es un plan de cuatro días.

### Volumen y recuperación
El volumen semanal se reparte según la frecuencia. Si un grupo se entrena dos veces, cada sesión lleva la mitad. Si se entrena una vez, la sesión puede ser más larga, pero la calidad cae al final. Para la mayoría, dos sesiones por grupo son un buen equilibrio.

### Progresión dentro de la estructura
La estructura no cambia cada semana. Cambian las variables: carga, repeticiones, series o rango. Mantener los ejercicios estables permite comparar y progresar. Cambiar todo el plan cada lunes impide saber qué funcionó.

### Un ejemplo de semana
Lunes: tren superior con empuje y tracción. Martes: pierna con sentadilla y bisagra. Jueves: tren superior con tracción y hombro. Viernes: pierna con bisagra y accesorios. Miércoles y fin de semana: descanso o caminata.

## Ejemplo práctico
Un alumno quiere entrenar cinco días, pero solo puede cuatro. Se diseña un plan de cuatro sesiones con dos estímulos por grupo. La quinta sesión queda como opcional de movilidad. A las seis semanas cumple el 90 % de las sesiones. Un plan de cinco días que no se cumple habría producido menos resultado.

## Cierre
- Calentamiento, parte principal y cierre tienen funciones distintas.
- Lo prioritario va primero.
- El microciclo debe caber en la vida real.
- Reparte el volumen según la frecuencia.
- Mantén la estructura y progresa las variables.$txt$,
        'objetivos', $obj$["Construir una sesión con calentamiento, parte principal y cierre","Organizar un microciclo semanal coherente","Equilibrar volumen, frecuencia y recuperación"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 6
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 6, tema 3, lección 1: Progresión sin fallo obligatorio
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás planificar semanas de progresión sin depender del fallo en cada serie, y explicar por qué esa decisión mejora la consistencia.

## Desarrollo
### El problema del fallo diario
Llegar al fallo en todas las series produce fatiga y alarga la recuperación. En una semana con varios ejercicios, esa fatiga se acumula y reduce la calidad de las sesiones siguientes. El fallo puede ser una herramienta puntual, no una norma.

### RIR como brújula
Trabajar con 1 a 3 repeticiones en reserva permite mantener la tensión sin destruir la sesión. En la práctica, el alumno termina la serie sabiendo que podría hacer una o dos repeticiones más con la misma técnica.

### Doble progresión
Se define un rango, por ejemplo 8 a 12 repeticiones. El alumno empieza con un peso que le permite 8 con RIR 2. Cada semana intenta sumar una repetición. Cuando completa 12 en todas las series, sube el peso y vuelve a 8. Es simple, medible y sostenible.

### Progresión por series
Otra opción es añadir una serie cada una o dos semanas hasta llegar al volumen objetivo, y luego mantener. Es útil cuando la carga ya es alta y el margen de repeticiones es pequeño.

### Cuándo usar el fallo
En la última serie de un aislamiento seguro, para calibrar el esfuerzo o en una prueba puntual. No en todos los ejercicios ni en todas las semanas.

### Ajuste por contexto
Si el alumno durmió mal o está en déficit calórico, mantener la carga es progresar en consistencia. La progresión no es solo añadir peso: es sostener el estímulo cuando el contexto empeora.

## Ejemplo práctico
Una alumna hace press militar con 25 kg y 8 repeticiones. Durante tres semanas sube a 9, 10 y 11 repeticiones. En la cuarta llega a 12 con RIR 2 y sube a 27,5 kg, volviendo a 8. En la quinta semana duerme mal y se queda en 8. No retrocede: consolida. En la sexta vuelve a 9. La progresión no fue lineal, pero fue medible.

## Cierre
- El fallo diario acumula fatiga innecesaria.
- RIR 1 a 3 permite entrenar con calidad.
- La doble progresión es simple y verificable.
- Añadir series es otra forma de progresar.
- Sostener el estímulo en semanas difíciles también es progresar.$txt$,
        'objetivos', $obj$["Diseñar una progresión basada en RIR","Aplicar la doble progresión a un ejercicio","Reconocer cuándo el fallo aporta y cuándo solo acumula fatiga"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 6
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 6, tema 4, lección 1: Periodización y ajustes según respuesta
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás elegir un modelo de planificación y establecer controles que permitan corregir el rumbo con datos, no con impresiones.

## Desarrollo
### Elegir el modelo
La periodización lineal sirve para objetivos con fecha y para principiantes que necesitan orden. La periodización por bloques sirve cuando hay fases claras, por ejemplo una preparación de competencia. La autorregulación sirve cuando el contexto cambia mucho y se necesita flexibilidad.

No hay que elegir un modelo para siempre. Un alumno puede empezar con lineal y pasar a autorregulado cuando acumula experiencia.

### Puntos de control
Un punto de control es una fecha en la que se revisan datos. Puede ser cada cuatro semanas. Se miran medidas de proceso, como sesiones completadas y sueño, y medidas de resultado, como carga, repeticiones o perímetros. No se decide con una sola medición.

### Criterios de ajuste
- Si el rendimiento sube y la recuperación es buena, mantener o progresar.
- Si el rendimiento se estanca y la fatiga es alta, descargar.
- Si el rendimiento se estanca y la fatiga es baja, aumentar estímulo.
- Si aparece dolor, ajustar la variante y derivar si persiste.
- Si la adherencia cae, simplificar el plan.

### Documentar
Registrar qué se cambió y por qué permite evaluar el efecto. Sin registro, el ajuste se convierte en una sucesión de opiniones. Una hoja simple con fecha, cambio y resultado es suficiente.

### La fecha de competencia
Si hay competencia, el plan se organiza hacia atrás. Se define la fecha, se reservan las últimas semanas para puesta a punto y se evita introducir cambios grandes cerca del evento.

## Ejemplo práctico
Un alumno planea competir en 20 semanas. Se dividen en tres bloques: acumulación, intensificación y puesta a punto. Cada cuatro semanas hay un control. En la semana 12 el peso baja más rápido de lo previsto y la fuerza cae; se reduce el déficit y se mantiene el volumen. El ajuste se registra y se revisa en el control siguiente. La planificación no se rompió: se corrigió con datos.

## Cierre
- El modelo se elige según objetivo, experiencia y contexto.
- Los puntos de control permiten decidir con datos.
- Progresar, descargar o simplificar son respuestas válidas.
- Documenta cada cambio para saber si funcionó.
- Cerca de la competencia, evita cambios grandes.$txt$,
        'objetivos', $obj$["Elegir un modelo de periodización según el caso","Definir puntos de control y criterios de ajuste","Documentar cambios para evaluar su efecto"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 6
    AND t.orden = 4
    AND l.orden = 1;

  -- Módulo 7, tema 1, lección 1: Evaluación inicial completa
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás elegir qué medir al inicio, qué métodos son razonables y cómo interpretar los resultados sin convertirlos en verdades absolutas.

## Desarrollo
### Qué se evalúa
Una evaluación inicial útil cubre cinco áreas: historial y salud, composición corporal, fuerza y capacidad física, movilidad y hábitos. No todo se mide con instrumentos. La entrevista y la observación también son evaluación.

### Composición corporal
La absorciometría de rayos X de doble energía (DEXA) se considera una referencia para medir masa grasa y masa libre de grasa, aunque también tiene error y supuestos. La bioimpedancia es accesible y rápida, pero depende de la hidratación y del equipo. Los pliegues cutáneos requieren técnica y experiencia. Los perímetros son simples y reproducibles si se miden siempre igual.

Ningún método es perfecto. Lo importante es usar el mismo método, en las mismas condiciones, y mirar la tendencia.

### Fuerza
Se puede medir con un 1RM directo o estimar con tests submáximos. En principiantes, un test de 5 a 10 repeticiones con una carga conocida y una fórmula de estimación es más seguro que un 1RM máximo. También sirven pruebas funcionales como sentarse y levantarse de una silla o una flexión mantenida.

### Movilidad
La movilidad se evalúa con pruebas específicas: sentadilla profunda, elevación de brazos, rotación de cadera, tobillo. No se trata de aprobar un test, sino de detectar qué movimiento falta para el objetivo.

### Hábitos
Sueño, pasos, adherencia y estrés explican buena parte de los resultados. Medirlos ayuda a interpretar por qué el plan funciona o no.

### Cómo registrar
Una ficha simple con fecha, método, condiciones y resultado es suficiente. Sin condiciones estandarizadas, la comparación pierde valor.

## Ejemplo práctico
Un alumno quiere perder grasa. Se mide con bioimpedancia un lunes por la mañana, después de desayunar. A las cuatro semanas se mide un viernes por la tarde, después de entrenar. El resultado parece peor, pero las condiciones cambiaron. Se repite la medición con el mismo protocolo y se compara la tendencia de cuatro semanas. La diferencia era ruido, no fracaso.

## Cierre
- La evaluación cubre salud, composición, fuerza, movilidad y hábitos.
- DEXA es referencia, no verdad absoluta.
- Bioimpedancia y pliegues tienen error y requieren protocolo.
- La tendencia vale más que una medición aislada.
- Estandariza las condiciones antes de comparar.$txt$,
        'objetivos', $obj$["Seleccionar mediciones útiles para el objetivo del alumno","Explicar el error de cada método de composición corporal","Interpretar una evaluación sin sobreestimar su precisión"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 7
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 7, tema 2, lección 1: Tests de movilidad y fuerza
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás aplicar una batería breve de tests, interpretar sus resultados con cautela y convertir lo observado en decisiones de entrenamiento.

## Desarrollo
### Criterios de un buen test
Un test útil es seguro, reproducible y relevante para el objetivo. Debe poder repetirse en las mismas condiciones y no depender del evaluador. Un test que produce dolor o riesgo no aporta información suficiente para justificarlo.

### Movilidad
- Sentadilla profunda con brazos arriba: observa tobillo, rodilla, cadera y columna.
- Elevación activa de brazos contra pared: detecta falta de rotación escapular.
- Rotación interna y externa de cadera: útil antes de sentadilla y peso muerto.
- Dorsiflexión de tobillo contra pared: mide el rango necesario para sentadilla.

Estos tests son cribados, no diagnósticos. Si hay dolor, se deriva.

### Fuerza
- 5RM o 10RM en un ejercicio principal, con estimación de 1RM.
- Flexiones o dominadas en un tiempo o hasta el fallo técnico.
- Prensión manual con dinamómetro, si se dispone.
- Sentarse y levantarse de una silla en 30 segundos.

La fuerza se compara consigo misma a lo largo del tiempo, no con tablas absolutas.

### Capacidad aeróbica
Un test de caminata de seis minutos o una prueba submáxima en bicicleta pueden dar una idea general. No sustituyen una prueba médica cuando hay síntomas o factores de riesgo.

### Interpretación
Un resultado bajo no es una etiqueta. Es una información para elegir la variante, la carga y la progresión. Si el tobillo no alcanza el rango, se eleva el talón o se trabaja movilidad. Si la fuerza de prensión es baja, se ajusta el agarre y se progresa.

## Ejemplo práctico
Una alumna quiere empezar peso muerto. En el test de bisagra pierde la columna neutra a mitad de recorrido. Se elige peso muerto desde bloques, se trabaja movilidad de isquiosurales y se progresa el rango durante cuatro semanas. Al repetir el test, completa el recorrido con control. No se cambió el objetivo: se cambió el punto de partida.

## Cierre
- Un buen test es seguro, reproducible y relevante.
- Los tests de movilidad son cribados, no diagnósticos.
- La fuerza se compara con uno mismo.
- El resultado orienta la variante y la carga.
- Ante dolor, se deriva.$txt$,
        'objetivos', $obj$["Aplicar tests simples y reproducibles","Distinguir un test de cribado de un diagnóstico","Usar los resultados para elegir variantes y cargas"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 7
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 7, tema 3, lección 1: Seguimiento semanal y banderas rojas
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás llevar un seguimiento semanal que informe decisiones y reconocer las señales que obligan a detener el plan y derivar.

## Desarrollo
### Qué seguir cada semana
No hace falta medir todo. Con cuatro datos basta para empezar: sesiones completadas, calidad del sueño, molestias y una medida de rendimiento. Si el objetivo es composición corporal, se añade peso o perímetro con protocolo.

El seguimiento debe tomar menos de cinco minutos. Si es pesado, se abandona.

### Medidas de proceso y de resultado
Las medidas de proceso son las que dependen del alumno: asistencia, pasos, sueño, adherencia. Las de resultado son las que dependen de la adaptación: carga, repeticiones, perímetros. Las primeras explican a las segundas. Si el resultado no cambia pero el proceso tampoco, el problema no es el programa.

### Variación normal
El peso puede variar uno o dos kilos en un día por hidratación, comida y sueño. Una sesión mala no es un estancamiento. Se decide con tendencias de dos a cuatro semanas, no con un día.

### Banderas rojas
- Dolor torácico, desmayo o mareo intenso durante el esfuerzo.
- Dolor articular que aumenta y no mejora con el descanso.
- Pérdida de peso no intencional.
- Insomnio persistente o fatiga que no mejora.
- Cambios en el ciclo menstrual sin explicación.
- Lesión repetida en el mismo punto.

Ante cualquiera de estas señales, se suspende la progresión y se deriva a un profesional de la salud.

### Ajustar sin dramatizar
Si el alumno durmió mal, se mantiene la carga. Si la molestia es leve y localizada, se cambia la variante. Si el dolor persiste, se deriva. La respuesta debe ser proporcional a la señal.

## Ejemplo práctico
Un alumno reporta tres semanas de sueño de cinco horas, entrenamientos completados al 60 % y una molestia en el hombro que aumenta con el press. No es un problema de programación: es una señal de sobrecarga y falta de recuperación. Se reduce el volumen, se cambia el press por una variante sin dolor y se recomienda consultar. El plan se retoma cuando el contexto mejora.

## Cierre
- Cuatro datos semanales son suficientes para empezar.
- Proceso y resultado se interpretan juntos.
- Decide con tendencias, no con un día.
- Las banderas rojas se derivan, no se entrenan.
- Ajusta de forma proporcional a la señal.$txt$,
        'objetivos', $obj$["Diseñar un seguimiento semanal simple","Distinguir una variación normal de una señal de alarma","Decidir cuándo ajustar la carga y cuándo derivar"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 7
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 8, tema 1, lección 1: Balance energético y disponibilidad energética
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar cómo el balance energético influye en el peso corporal y por qué la velocidad del cambio importa tanto como la dirección.

## Desarrollo
### Qué es el balance energético
El balance energético es la diferencia entre la energía que se consume y la que se gasta. Si el ingreso supera al gasto, el peso tiende a subir. Si ocurre lo contrario, tiende a bajar. Es un principio útil, pero no una calculadora exacta: el gasto cambia con la actividad, la masa corporal y la adaptación.

### Déficit y superávit
Para perder grasa se busca un déficit moderado, del orden de 300 a 500 kcal diarias para muchas personas. Para ganar masa muscular se busca un superávit pequeño, de 200 a 300 kcal. Cambios más agresivos aceleran la pérdida de peso, pero también la pérdida de masa magra, el hambre y la fatiga.

Una referencia práctica es perder entre 0,5 % y 1 % del peso corporal por semana. Por encima de ese ritmo, el riesgo de perder músculo aumenta.

### Disponibilidad energética
La disponibilidad energética es la energía que queda para las funciones del cuerpo después de descontar el gasto del entrenamiento. Cuando es muy baja durante mucho tiempo, aparecen señales como fatiga persistente, pérdida de rendimiento, alteraciones del sueño y cambios hormonales. En deportistas, una disponibilidad baja sostenida es un problema de salud, no una estrategia.

### Por qué el entrenador no prescribe dietas
El entrenador puede educar sobre principios, ayudar a organizar comidas y detectar señales de riesgo. No puede prescribir una dieta clínica ni tratar un trastorno de la conducta alimentaria. Ese trabajo corresponde a un nutricionista o a un médico.

### Medir sin obsesionarse
El peso diario fluctúa. Se compara el promedio semanal y se ajusta cada dos o tres semanas. Si el alumno se pesa a diario y se angustia, se reduce la frecuencia.

## Ejemplo práctico
Una alumna quiere perder grasa para una competencia. Pesa 62 kg y entrena cuatro días. Se plantea un déficit de 350 kcal y una pérdida objetivo de 0,4 kg por semana. A las tres semanas baja 1,2 kg y mantiene fuerza. Se continúa. Si hubiera bajado 2 kg por semana con caída de fuerza, se habría reducido el déficit. El ritmo es parte del plan.

## Cierre
- El balance energético explica la dirección del cambio de peso.
- El ritmo moderado protege la masa muscular.
- La disponibilidad energética baja sostenida es un riesgo.
- El entrenador educa y deriva; no prescribe dietas clínicas.
- Decide con promedios, no con el peso de un día.$txt$,
        'objetivos', $obj$["Explicar el balance energético y sus límites","Calcular un déficit o superávit moderado","Reconocer los riesgos de una disponibilidad energética baja"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 8
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 8, tema 2, lección 1: Macronutrientes: proteína, carbohidratos, grasas
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar qué aporta cada macronutriente y usar rangos de referencia razonables para orientar, sin reemplazar el trabajo de un nutricionista.

## Desarrollo
### Proteína
La proteína aporta aminoácidos para construir y reparar tejido. Para personas que entrenan fuerza, la evidencia apunta a un beneficio que se estabiliza alrededor de 1,6 g por kilogramo de peso corporal al día. Un meta-análisis de Morton y colaboradores (British Journal of Sports Medicine, 2018) encontró ese punto de estabilización. En déficit calórico, algunos autores recomiendan hasta 2,2 g/kg para preservar masa magra.

La distribución importa menos que el total, pero repartir en tres o cuatro comidas con 25 a 40 g de proteína cada una es una práctica razonable.

### Carbohidratos
Los carbohidratos son la fuente principal de energía para el entrenamiento intenso. Se almacenan como glucógeno en músculo e hígado. Una persona que entrena fuerza tres o cuatro veces por semana puede cubrir sus necesidades con 3 a 5 g/kg al día. Volúmenes altos o dobles sesiones requieren más.

No son obligatorios en una dieta, pero reducir mucho su ingesta en un atleta que entrena intenso suele empeorar el rendimiento.

### Grasas
Las grasas participan en la producción hormonal, en la absorción de vitaminas liposolubles y en la estructura celular. Un rango de 0,5 a 1 g/kg al día es una referencia habitual. Bajar demasiado durante mucho tiempo puede afectar la salud y el rendimiento.

### Fibra y micronutrientes
La fibra favorece la saciedad y la salud digestiva. Verduras, frutas, legumbres y cereales integrales aportan vitaminas y minerales. Ningún macronutriente sustituye una dieta variada.

### Cómo orientar sin prescribir
El entrenador puede ayudar a construir un plato equilibrado, revisar el total de proteína y detectar déficits evidentes. No calcula dietas clínicas ni ajusta insulina o patologías.

## Ejemplo práctico
Un alumno de 80 kg entrena cuatro días y quiere ganar masa muscular. Su ingesta actual ronda 90 g de proteína. Se le orienta hacia 130 a 160 g al día, repartidos en cuatro comidas, y se mantienen carbohidratos suficientes para entrenar. No se cambia todo de golpe: se añade proteína en el desayuno y en la merienda. En ocho semanas gana 1,5 kg y mejora la recuperación.

## Cierre
- La proteína se estabiliza alrededor de 1,6 g/kg al día.
- Los carbohidratos sostienen el entrenamiento intenso.
- Las grasas no deben bajar demasiado de forma sostenida.
- La fibra y los micronutrientes vienen de una dieta variada.
- Orienta con rangos; no prescribas dietas clínicas.$txt$,
        'objetivos', $obj$["Explicar la función de cada macronutriente","Aplicar rangos de referencia sin convertirlos en dogmas","Ajustar la distribución según objetivo y contexto"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 8
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 8, tema 3, lección 1: Hidratación, sueño y suplementos con evidencia
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás dar pautas básicas de hidratación y sueño, y evaluar un suplemento con criterios científicos antes de recomendarlo.

## Desarrollo
### Hidratación
El agua representa una parte importante del peso corporal y participa en la temperatura, el transporte de nutrientes y el rendimiento. Una pérdida de líquido del 2 % del peso puede afectar el rendimiento y la percepción de esfuerzo.

Signos simples para orientar: sed, color de la orina y cambios de peso antes y después de entrenar. Una orina muy oscura y una pérdida de más del 2 % del peso en una sesión sugieren reponer líquidos. No hace falta beber en exceso: el exceso también es peligroso.

### Sueño
Dormir entre 7 y 9 horas se asocia con mejor recuperación, regulación del apetito y rendimiento. La restricción crónica de sueño afecta la fuerza, la motivación y la sensibilidad a la insulina. El entrenador no trata el insomnio: puede dar pautas de higiene del sueño y derivar si persiste.

### Suplementos con evidencia
- Creatina monohidrato: 3 a 5 g al día, con evidencia sólida para fuerza y masa muscular.
- Cafeína: 3 a 6 mg/kg antes del ejercicio, con evidencia para rendimiento y percepción de esfuerzo.
- Proteína en polvo: útil cuando la dieta no cubre el total.
- Beta-alanina: 3,2 a 6,4 g al día durante varias semanas, para esfuerzos de uno a cuatro minutos.

Ninguno sustituye una dieta suficiente ni compensa falta de sueño.

### Suplementos sin evidencia suficiente
Los productos "quema grasa", los aminoácidos ramificados aislados y muchas mezclas propietarias no tienen respaldo consistente. Si una etiqueta promete resultados rápidos y no declara dosis, conviene desconfiar.

### Cómo evaluar
Antes de recomendar, revisa si hay estudios en personas similares, si la dosis es la del estudio y si el producto tiene certificación de análisis por lote. La evidencia no es una opinión de una tienda.

## Ejemplo práctico
Un alumno quiere "más energía" y compra un preentreno con una mezcla propietaria. La etiqueta no declara dosis y contiene estimulantes sin especificar. Se le propone cafeína sola, con dosis conocida, y una revisión del sueño. En dos semanas mejora la sesión y gasta menos. No era falta de suplemento: era falta de descanso y de una dosis clara.

## Cierre
- La hidratación se evalúa con sed, orina y cambios de peso.
- Dormir 7 a 9 horas es parte de la recuperación.
- Creatina, cafeína, proteína y beta-alanina tienen evidencia en contextos concretos.
- Las mezclas propietarias suelen ocultar dosis.
- Un suplemento no compensa una dieta o un sueño insuficientes.$txt$,
        'objetivos', $obj$["Evaluar el estado de hidratación con signos simples","Explicar la relación entre sueño y recuperación","Distinguir suplementos con evidencia de promesas comerciales"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 8
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 8, tema 4, lección 1: Suplementación responsable: checklist y antidopaje
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás revisar un suplemento con una lista de verificación y explicar por qué la certificación por lote importa en un deporte con controles.

## Desarrollo
### Lista de verificación
1. ¿Qué problema concreto pretende resolver?
2. ¿Existe evidencia en personas similares?
3. ¿La dosis coincide con la estudiada?
4. ¿El producto declara todos los ingredientes?
5. ¿Tiene certificación de análisis por lote?
6. ¿Está permitido en la lista de prohibiciones vigente?
7. ¿El costo es proporcional al beneficio esperado?

Si alguna respuesta es "no sé", no se recomienda.

### Contaminación
Los suplementos no están regulados igual que los medicamentos en todos los países. Un producto puede contener sustancias no declaradas, ya sea por contaminación de la cadena de producción o por fraude. En un deporte con controles, eso puede producir un positivo involuntario.

Las certificaciones como Informed Sport, NSF Certified for Sport o Cologne List analizan lotes y reducen el riesgo, aunque no lo eliminan por completo.

### Lista de prohibiciones
La Agencia Mundial Antidopaje publica cada año la lista de sustancias y métodos prohibidos. La lista cambia y aplica en competencia y fuera de ella. Antes de recomendar cualquier producto, se consulta la versión vigente.

### Responsabilidad del atleta
El atleta es responsable de lo que entra a su cuerpo. "No lo sabía" no anula un positivo. El entrenador debe enseñar a verificar y a conservar los envases y certificados.

### Lo que el entrenador no hace
No recomienda sustancias prohibidas, no sugiere protocolos para ocultar su uso y no interpreta resultados de laboratorio. Si sospecha un problema de salud o de dopaje, deriva a la organización o a un profesional.

## Ejemplo práctico
Un alumno compra creatina de una marca sin certificación porque es más barata. Se revisa la etiqueta: no declara análisis por lote ni fabricante. Se le explica el riesgo y se elige una presentación con certificación. La creatina es la misma sustancia, pero el riesgo de contaminación no es el mismo. La decisión no fue "no tomar nada", fue reducir una incertidumbre evitable.

## Cierre
- Usa una lista de verificación antes de recomendar.
- La contaminación es un riesgo real y puede causar un positivo.
- Las certificaciones reducen el riesgo, no lo eliminan.
- La lista de prohibiciones se consulta cada año.
- El atleta es responsable de lo que consume.$txt$,
        'objetivos', $obj$["Aplicar una lista de verificación antes de recomendar un suplemento","Explicar el riesgo de contaminación y las certificaciones","Reconocer la responsabilidad del atleta frente al dopaje"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 8
    AND t.orden = 4
    AND l.orden = 1;

  -- Módulo 8, tema 5, lección 1: Alimentación en preparación competitiva y alcance profesional
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar cómo se organiza la alimentación en una preparación natural y por qué el entrenador debe trabajar junto a un nutricionista.

## Desarrollo
### El objetivo de la preparación
En una preparación para competir se busca reducir grasa corporal y conservar la mayor cantidad posible de masa muscular. Eso exige un déficit moderado, proteína suficiente, entrenamiento de fuerza y un seguimiento cercano. La velocidad importa: perder muy rápido suele costar músculo y rendimiento.

### Déficit y proteína
Un déficit de 300 a 500 kcal al día es un punto de partida habitual. La proteína suele subir a 1,8 a 2,2 g/kg en déficit para proteger la masa magra. Los carbohidratos se ajustan según el entrenamiento y la energía disponible. Las grasas se mantienen en un mínimo razonable.

### Riesgos de las prácticas agresivas
Las dietas muy bajas en calorías, los ayunos prolongados sin supervisión, el uso de diuréticos y las "semanas de carga" extremas pueden causar deshidratación, pérdida de masa magra, alteraciones hormonales y problemas cardíacos. El entrenador no las recomienda ni las supervisa.

### El alcance del entrenador
El entrenador puede ayudar a organizar horarios de comida, revisar que la proteína esté cubierta y detectar señales de riesgo. No prescribe dietas clínicas, no ajusta medicación y no trata trastornos alimentarios. En competencia, el trabajo se coordina con un nutricionista y, si hay síntomas, con un médico.

### Señales de alarma
Obsesión con el peso, atracones, aislamiento social, pérdida de la menstruación, insomnio, caída del rendimiento y miedo intenso a comer son señales que requieren derivación inmediata.

## Ejemplo práctico
Una competidora quiere bajar 6 kg en seis semanas. El ritmo sería de 1 kg por semana, agresivo para su peso. Se propone un plan de diez semanas con déficit moderado, proteína alta y controles de fuerza cada dos semanas. Si la fuerza cae o aparecen señales de alarma, se detiene la preparación. El objetivo no es llegar a la fecha a cualquier costo: es llegar en condiciones de competir.

## Cierre
- La preparación busca perder grasa y conservar músculo.
- El déficit moderado y la proteína alta son la base.
- Las prácticas agresivas tienen riesgos serios.
- El entrenador educa y deriva; no prescribe dietas clínicas.
- Las señales de alarma detienen el plan.$txt$,
        'objetivos', $obj$["Describir los principios de una preparación con déficit moderado","Explicar los riesgos de las prácticas agresivas","Delimitar el alcance del entrenador en nutrición"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 8
    AND t.orden = 5
    AND l.orden = 1;

  -- Módulo 9, tema 1, lección 1: Sueño: pilar de la recuperación
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar la relación entre sueño, recuperación y rendimiento, y dar pautas básicas sin convertirte en especialista en medicina del sueño.

## Desarrollo
### Qué ocurre mientras dormimos
El sueño no es una pausa. Durante la noche se consolidan procesos de reparación, se regula el apetito y se estabiliza el sistema nervioso. La privación de sueño afecta la fuerza, la resistencia, la coordinación y la motivación.

### Cuánto necesita un adulto
La referencia general para adultos es de 7 a 9 horas. En deportistas con cargas altas, algunos autores sugieren ampliar ese margen. La cantidad importa, pero también la regularidad: acostarse y levantarse a la misma hora ayuda más que recuperar el fin de semana.

### Higiene del sueño
- Mantener un horario estable, incluso los fines de semana.
- Evitar cafeína por la tarde.
- Reducir pantallas y luz intensa antes de dormir.
- Mantener la habitación oscura y fresca.
- Evitar comidas muy copiosas y alcohol cerca de la hora de dormir.
- Hacer actividad física regular, pero no intensa justo antes de acostarse.

### Sueño y composición corporal
La falta de sueño aumenta el hambre y reduce la saciedad. En un déficit calórico, dormir poco favorece la pérdida de masa magra y dificulta la adherencia. No es un detalle estético: es parte del resultado.

### Cuándo derivar
Ronquidos intensos con pausas respiratorias, insomnio persistente, somnolencia diurna incapacitante o sueño que no mejora con higiene requieren evaluación médica. El entrenador no diagnostica apnea ni prescribe fármacos.

## Ejemplo práctico
Un alumno duerme seis horas de lunes a viernes y intenta compensar el sábado. Refiere hambre constante y entrenamientos flojos. Se acuerda adelantar la hora de acostarse 30 minutos, limitar la cafeína después de las 14 y dejar el móvil fuera de la habitación. En tres semanas duerme casi siete horas y mejora la adherencia. No cambió el programa: cambió el contexto.

## Cierre
- El sueño es parte de la recuperación, no un extra.
- La referencia para adultos es de 7 a 9 horas.
- La regularidad importa tanto como la cantidad.
- La falta de sueño afecta el apetito y la composición corporal.
- Los problemas persistentes se derivan.$txt$,
        'objetivos', $obj$["Explicar por qué el sueño afecta la recuperación y el rendimiento","Aplicar pautas de higiene del sueño","Reconocer cuándo derivar un problema de sueño"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 9
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 9, tema 2, lección 1: Estrés y carga total de la vida
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar por qué dos personas con el mismo programa responden distinto y cómo ajustar la carga cuando la vida fuera del gimnasio cambia.

## Desarrollo
### La carga total
El cuerpo no distingue entre el estrés del entrenamiento y el estrés del trabajo, el estudio, el sueño o la familia. Todos consumen recursos de recuperación. La carga total es la suma de esas demandas.

Un alumno puede tener un programa perfecto y no progresar porque duerme cinco horas, trabaja doce y está en un duelo. El problema no es el programa: es el contexto.

### Estrés agudo y crónico
El estrés agudo es puntual y suele resolverse. El estrés crónico se sostiene durante semanas y afecta el sueño, el apetito, la motivación y la recuperación. En ese contexto, añadir volumen suele empeorar la situación.

### Cómo detectarlo
- Rendimiento que cae sin cambio de programa.
- Frecuencia cardíaca en reposo más alta de lo habitual.
- Sueño fragmentado o insomnio.
- Irritabilidad, falta de motivación o ansiedad.
- Molestias musculares que no mejoran.

Ninguna señal aislada confirma nada. Se interpretan juntas y en tendencia.

### Ajustar sin abandonar
Cuando la carga total sube, se puede mantener la frecuencia y reducir el volumen, acortar las sesiones, bajar la intensidad o cambiar temporalmente el objetivo. Entrenar no es todo o nada: es una dosis.

### El papel del entrenador
El entrenador no es psicólogo ni médico. Puede escuchar, ajustar el plan y recomendar apoyo profesional cuando el malestar es intenso o persistente.

## Ejemplo práctico
Una alumna prepara una competencia y cambia de trabajo. Durante tres semanas duerme menos y llega tarde a entrenar. En lugar de mantener el plan de cinco días, se pasa a tres sesiones full body y se conserva la fuerza en los básicos. Al estabilizarse el horario, se recupera el plan original. No se perdió el objetivo: se adaptó el camino.

## Cierre
- La carga total incluye entrenamiento, trabajo, sueño y vida personal.
- El estrés crónico afecta la recuperación y el rendimiento.
- Se detecta por tendencias, no por una señal aislada.
- Ajustar el plan es parte de la profesionalidad.
- El entrenador acompaña y deriva cuando hace falta.$txt$,
        'objetivos', $obj$["Explicar qué es la carga total y por qué el entrenamiento no es el único estresor","Identificar fuentes de estrés que afectan la recuperación","Ajustar el plan según el contexto"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 9
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 9, tema 3, lección 1: Señales para ajustar el entrenamiento
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás decidir cuándo mantener, reducir o suspender el entrenamiento con base en señales observables.

## Desarrollo
### Fatiga normal
Después de una sesión intensa es normal sentir cansancio, algo de dolor muscular y una ligera caída de rendimiento durante uno o dos días. Esa fatiga se resuelve con descanso, comida y sueño.

### Sobrecarga
La sobrecarga aparece cuando la fatiga se acumula durante semanas. Se ve en el rendimiento, no solo en la sensación. El alumno levanta menos, duerme peor, pierde motivación y tarda más en recuperarse.

### Una regla simple
Si el rendimiento cae en dos sesiones consecutivas del mismo ejercicio y el contexto no explica la caída, se reduce el volumen un 30 a 50 % durante una semana. Si no mejora, se revisa el sueño, la alimentación y el estrés. Si aun así no mejora, se deriva.

### Señales para suspender
- Dolor agudo o que aumenta durante el ejercicio.
- Mareo, desmayo o dolor torácico.
- Fiebre o infección activa.
- Lesión que impide la técnica correcta.

En estos casos no se "entrena a través del dolor". Se suspende y se consulta.

### Señales para derivar
Dolor que no mejora en dos semanas, pérdida de peso no intencional, insomnio persistente, cambios en el ciclo menstrual o síntomas depresivos requieren atención profesional.

### El registro como apoyo
Anotar carga, repeticiones, sueño y molestias permite ver patrones. Sin registro, la decisión se basa en la memoria del último entrenamiento.

## Ejemplo práctico
Un alumno baja 10 kg de carga en sentadilla durante dos sesiones seguidas. Duerme siete horas y come suficiente. Se reduce el volumen de pierna a la mitad durante una semana y se mantiene la técnica. Al volver, recupera la carga. Si hubiera añadido series para "compensar", habría prolongado la fatiga.

## Cierre
- La fatiga normal se resuelve en uno o dos días.
- La sobrecarga se detecta por tendencia de rendimiento.
- Ante una caída sostenida, reduce volumen antes que intensidad.
- El dolor agudo y los síntomas sistémicos suspenden el entrenamiento.
- Si no mejora, deriva.$txt$,
        'objetivos', $obj$["Distinguir fatiga normal de sobrecarga","Aplicar una regla simple de ajuste","Reconocer cuándo suspender y derivar"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 9
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 10, tema 1, lección 1: Qué es un suplemento y sus límites
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás definir qué es un suplemento, qué lugar ocupa en la alimentación y por qué la mayoría de productos no son necesarios.

## Desarrollo
### Definición
Un suplemento dietético es un producto que se consume además de la dieta para aportar nutrientes, hierbas, aminoácidos u otras sustancias. No es un medicamento y no está regulado igual en todos los países. Esa diferencia es importante: la aprobación para la venta no garantiza eficacia ni pureza.

### Qué puede aportar
Un suplemento puede cubrir un déficit concreto: proteína cuando no se alcanza el total, creatina para fuerza, cafeína para rendimiento, vitamina D en caso de déficit diagnosticado. También puede ser útil cuando hay una necesidad clínica, siempre con indicación profesional.

### Qué no puede hacer
No compensa una dieta insuficiente, no sustituye el sueño, no reemplaza el entrenamiento y no convierte a nadie en atleta. La mayoría de las mejoras en composición corporal vienen de la dieta, el entrenamiento y el descanso.

### Categorías y riesgos
- Proteína en polvo: alimento procesado, útil por comodidad.
- Creatina: suplemento con evidencia sólida.
- Estimulantes: riesgo de dosis altas y de interacción con medicamentos.
- Mezclas propietarias: dosis ocultas y difícil evaluación.
- Productos "naturales": no significa inocuos ni libres de contaminación.

### El riesgo regulatorio
En algunos mercados, un producto puede contener sustancias no declaradas o dosis distintas a las de la etiqueta. En deporte con controles, eso puede producir un positivo. La certificación por lote reduce el riesgo, pero no lo elimina.

## Ejemplo práctico
Un alumno gasta cada mes en tres productos: un quemador, un aminoácido y un multivitamínico. Su dieta cubre vitaminas, entrena cuatro días y duerme seis horas. Se revisa el gasto y se propone priorizar comida, sueño y una creatina certificada. En dos meses gasta menos y rinde mejor. El cambio no fue añadir algo nuevo: fue quitar lo que no aportaba.

## Cierre
- Un suplemento complementa la dieta, no la reemplaza.
- No es un medicamento ni garantiza eficacia.
- La mayoría de productos no son necesarios.
- Las mezclas propietarias ocultan dosis.
- La certificación reduce el riesgo de contaminación.$txt$,
        'objetivos', $obj$["Definir qué es un suplemento dietético","Explicar por qué no sustituye una dieta","Reconocer las categorías de productos y sus riesgos"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 10
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 10, tema 2, lección 1: Evaluación crítica: cinco preguntas y creatina
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás evaluar un suplemento con cinco preguntas y explicar por qué la creatina monohidrato es uno de los pocos con evidencia consistente.

## Desarrollo
### Las cinco preguntas
1. ¿Qué efecto concreto promete y en cuánto tiempo?
2. ¿Hay estudios en personas como el alumno?
3. ¿La dosis del estudio coincide con la del producto?
4. ¿Están declarados todos los ingredientes y sus cantidades?
5. ¿Tiene certificación de análisis por lote?

Si la respuesta a alguna es vaga, el producto no pasa el filtro.

### Creatina monohidrato
La creatina aumenta las reservas de fosfocreatina y puede mejorar la fuerza y la masa muscular cuando se combina con entrenamiento. La dosis habitual es de 3 a 5 g al día. No requiere fase de carga, aunque una carga rápida puede saturar antes. Es uno de los suplementos con más estudios y con un perfil de seguridad razonable en personas sanas.

No es un esteroide, no "daña los riñones" en personas sanas y no es necesario ciclarla. En personas con enfermedad renal, la indicación debe venir de un médico.

### Promesas que deben alertar
- "Resultados en una semana sin cambiar la dieta".
- "Quema grasa mientras duermes".
- "Aumenta la testosterona de forma natural" sin datos.
- "Sin efectos secundarios" en un producto con estimulantes.
- Testimonios sin método ni medición.

### Cómo leer una etiqueta
Busca la cantidad por porción, el número de porciones, la forma química y la certificación. Una etiqueta que no declara dosis no permite evaluar nada.

## Ejemplo práctico
Un alumno quiere "definir" y compra un producto con 12 ingredientes y una mezcla de 3 g. La etiqueta no dice cuánto hay de cada uno. Se descarta. Se mantiene la creatina certificada y se ajusta la dieta. En ocho semanas baja grasa y mantiene fuerza. El producto no era la solución; el déficit y el entrenamiento sí.

## Cierre
- Cinco preguntas filtran la mayoría de productos.
- La creatina monohidrato tiene evidencia y dosis clara.
- No es un esteroide ni requiere ciclo en personas sanas.
- Las promesas rápidas y las mezclas ocultas son señales de alerta.
- Si no hay dosis, no hay evaluación posible.$txt$,
        'objetivos', $obj$["Aplicar cinco preguntas a cualquier suplemento","Explicar la evidencia de la creatina monohidrato","Detectar promesas comerciales sin respaldo"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 10
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 10, tema 3, lección 1: Normas antidopaje: WADA y asociaciones
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar el marco antidopaje, qué se considera prohibido y por qué el atleta responde por lo que consume.

## Desarrollo
### La lista de prohibiciones
La Agencia Mundial Antidopaje publica una lista de sustancias y métodos prohibidos que se revisa cada año. Incluye estimulantes, hormonas, moduladores, diuréticos, manipulaciones de sangre y métodos que alteran el resultado de un control. La lista aplica en competencia y, en muchos casos, también fuera de ella.

### Responsabilidad estricta
El principio de responsabilidad estricta significa que el atleta es responsable de cualquier sustancia encontrada en su muestra, haya sido intencional o no. Por eso la verificación de suplementos y medicamentos es parte del trabajo profesional.

### Autorizaciones terapéuticas
Un atleta con una condición médica puede solicitar una autorización de uso terapéutico para un medicamento prohibido. Ese proceso lo gestiona el atleta con su médico y la organización; no es una decisión del entrenador.

### El papel de la organización
Cada federación establece sus reglas de elegibilidad, controles y sanciones. El entrenador debe conocer el reglamento de la organización para la que compite su atleta y consultar las actualizaciones.

### Lo que no se debe hacer
No se recomiendan sustancias prohibidas, no se sugieren métodos para ocultarlas y no se interpretan resultados de laboratorio. Si hay una duda, se consulta a la organización o a un profesional.

## Ejemplo práctico
Un alumno toma un medicamento para una condición diagnosticada y no sabe si está prohibido. El entrenador no decide: le pide consultar con su médico y con la organización, y revisar la lista vigente. Mientras tanto, se suspende la competición si el medicamento está en la lista y no hay autorización. La decisión correcta es la que protege al atleta y respeta el reglamento.

## Cierre
- La lista de prohibiciones se actualiza cada año.
- La responsabilidad estricta recae en el atleta.
- Las autorizaciones terapéuticas se gestionan con médico y organización.
- Cada federación aplica sus reglas y sanciones.
- Ante la duda, se consulta antes de competir.$txt$,
        'objetivos', $obj$["Explicar qué es la lista de prohibiciones y cómo se actualiza","Describir el concepto de responsabilidad estricta","Reconocer el papel de la organización deportiva"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 10
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 10, tema 4, lección 1: Integridad deportiva y rol del entrenador
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar qué significa integridad deportiva y cómo actuar cuando la presión comercial choca con el reglamento y la salud del atleta.

## Desarrollo
### Qué es la integridad deportiva
La integridad deportiva es el compromiso con reglas claras, competencia justa y respeto por la salud. En el culturismo natural incluye no recomendar sustancias prohibidas, no promover atajos y no vender resultados que no se pueden sostener.

### Presiones frecuentes
- Un patrocinador que pide promocionar un producto sin evidencia.
- Un alumno que quiere "acelerar" y pregunta por sustancias.
- Un gimnasio que compite con promesas de transformación rápida.
- Redes sociales que premian el físico por encima del proceso.

El entrenador no está fuera de esas presiones, pero sí puede decidir cómo responde.

### Criterios de actuación
- Si un producto no tiene evidencia, no se recomienda aunque lo pague un patrocinador.
- Si un alumno pide sustancias prohibidas, se explica el riesgo y se deriva.
- Si una promesa comercial es falsa, no se repite.
- Si hay conflicto de interés, se declara.

### Consecuencias de no cuidar la integridad
Un positivo daña al atleta, al entrenador y a la organización. Una promesa incumplida daña la confianza. La reputación se construye con decisiones pequeñas y repetidas.

### El ejemplo como método
El entrenador enseña más con lo que hace que con lo que dice. Si predica el descanso y duerme cuatro horas, el mensaje pierde fuerza. La coherencia es parte del currículo.

## Ejemplo práctico
Una marca ofrece pagar a un entrenador por recomendar un "quemador" sin estudios. El entrenador declina la colaboración y explica a sus alumnos por qué. Pierde un ingreso puntual, pero conserva la confianza y evita un conflicto con su propio discurso. La decisión se registra en su código de conducta personal.

## Cierre
- La integridad une reglas, salud y competencia justa.
- Las presiones comerciales existen y deben nombrarse.
- No se recomienda lo que no tiene evidencia, aunque haya pago.
- Los conflictos de interés se declaran.
- La coherencia del entrenador es parte de la enseñanza.$txt$,
        'objetivos', $obj$["Definir integridad deportiva en el contexto del culturismo natural","Identificar conflictos de interés y presiones del entorno","Aplicar criterios éticos en la recomendación de productos"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 10
    AND t.orden = 4
    AND l.orden = 1;

  -- Módulo 11, tema 1, lección 1: Evaluación de categorías y reglamento
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás orientar a un atleta en la elección de categoría y explicar qué documentos y requisitos debe confirmar con la organización.

## Desarrollo
### Por qué la categoría se decide con el reglamento
Las categorías se organizan por criterios como sexo, edad, estatura, peso o nivel de experiencia, según la federación y el evento. No existe una lista universal. Lo que vale para una competencia puede no valer para otra, y el reglamento cambia con el tiempo.

El entrenador no debe recitar categorías de memoria. Debe enseñar al atleta a leer la convocatoria vigente.

### Qué revisar antes de inscribirse
- Categoría y subcategoría disponibles.
- Requisitos de edad y documentación.
- Criterios de elegibilidad natural y controles.
- Fecha límite de inscripción y costo.
- Poses y criterios de juzgamiento de esa categoría.
- Reglas de vestimenta, color de traje y accesorios.

### Cómo ayudar a elegir
La elección combina el objetivo del atleta, su estructura, su experiencia y el tiempo de preparación. Un atleta que recién empieza no necesita la categoría más exigente. Una persona con poca experiencia escénica necesita más semanas de práctica de poses.

La decisión final es del atleta. El entrenador aporta información y un análisis honesto de riesgos.

### Errores frecuentes
- Inscribirse sin leer la convocatoria.
- Asumir que la categoría de otro año se mantiene igual.
- Elegir por lo que hizo un referente en redes.
- Prometer un lugar en el podio antes de competir.

## Ejemplo práctico
Una alumna quiere competir en tres meses. Revisa la convocatoria y descubre que su categoría exige una pose adicional y una revisión de elegibilidad con documentación. El plan se ajusta: se añade práctica de esa pose y se reúne la documentación con dos semanas de margen. No se cambió el objetivo, se ajustó el calendario a las reglas reales.

## Cierre
- Las categorías dependen de la federación y del evento.
- El reglamento vigente es la única fuente válida.
- Revisa edad, documentación, elegibilidad, fechas y vestimenta.
- La elección combina estructura, experiencia y tiempo.
- No prometas resultados que no dependen de ti.$txt$,
        'objetivos', $obj$["Explicar cómo se organizan las categorías en una competencia","Identificar los requisitos de elegibilidad que debe revisar el atleta","Ayudar a elegir categoría sin inventar reglas"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 11
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 11, tema 2, lección 1: Posing: siete poses obligatorias
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás enseñar las poses básicas, corregir la alineación y explicar qué observa el juez en cada una. La lista exacta y el orden dependen de la categoría y del reglamento vigente.

## Desarrollo
### Antes de la pose
La pose empieza en los pies. Una base estable permite controlar el resto del cuerpo. Después se ajusta la pelvis, se activa el core y se coloca la caja torácica. Sin esa base, la pose se ve forzada y el atleta se cansa antes.

### Las poses más frecuentes
En varias categorías masculinas se comparan siete poses: doble bíceps frontal, expansión dorsal frontal, lateral de pecho, doble bíceps posterior, expansión dorsal posterior, lateral de tríceps y abdominales con muslos. Algunas categorías añaden o sustituyen poses, y el orden puede variar. Confirma siempre la lista de tu categoría.

### Qué observa el juez
- Muscularidad y desarrollo general.
- Proporción y simetría.
- Condición física.
- Control, respiración y presencia escénica.

La pose no crea músculo: lo muestra. Si el atleta pierde la alineación por tensar demasiado, el juez ve menos, no más.

### Errores frecuentes
- Hombros elevados y cuello tenso.
- Pelvis inclinada que rompe la línea.
- Rodillas bloqueadas y respiración contenida.
- Manos que tapan el torso.
- Cambios de pose sin transición.

### Cómo entrenar la pose
Se practica frente a espejo y en video, con series cortas y descansos. Se trabaja la resistencia a la posición, la respiración y la capacidad de repetir la misma pose varias veces sin perder la línea.

## Ejemplo práctico
Un alumno ejecuta la doble bíceps frontal con los hombros subidos y la espalda arqueada. Se corrige primero la base: pies, pelvis y costillas. Después se baja la tensión del cuello y se busca la respiración. En video, la pose se ve más ancha y el atleta puede mantenerla 20 segundos sin perder la línea. El cambio no fue "posar más fuerte", fue posar con menos tensión innecesaria.

## Cierre
- La pose se construye desde los pies y la pelvis.
- La lista de poses depende de la categoría y del reglamento.
- El juez evalúa muscularidad, proporción, simetría, condición y presentación.
- La tensión excesiva oculta en lugar de mostrar.
- Practica con video y repite la pose sin perder la línea.$txt$,
        'objetivos', $obj$["Ejecutar las poses básicas con control y alineación","Explicar qué busca el juez en cada pose","Adaptar la ejecución a la categoría y al reglamento"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 11
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 11, tema 2, lección 2: Transiciones y correcciones frecuentes
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás construir transiciones limpias y corregir los errores que más puntos cuestan en tarima.

## Desarrollo
### Qué es una buena transición
Una transición es el paso de una pose a otra sin perder la línea ni el control. No se trata de moverse rápido, sino de llegar a la siguiente pose con la base ya preparada. Una transición limpia transmite dominio y ahorra energía.

### Cómo diseñarla
Se elige el pie de apoyo, se define el orden de las poses y se marca el punto de llegada. Después se ensaya lento, luego a velocidad de competencia y finalmente con cansancio simulado. La respiración se coordina con el cambio.

### Errores frecuentes
- Cambiar de pose con los hombros subidos.
- Girar sobre las rodillas en lugar de sobre los pies.
- Perder la pelvis neutra al girar.
- Mirar al suelo durante el cambio.
- Llegar a la pose siguiente sin haber colocado la base.

### Correcciones simples
- Baja los hombros antes de girar.
- Piensa en el pie que sostiene el giro.
- Mantén las costillas abajo.
- Mira al frente o al punto de referencia.
- Repite la transición hasta que sea automática.

### Ensayo con tiempo real
La rutina se ensaya con la duración y el orden de la competencia. Si el atleta se cansa a los 30 segundos, necesita más resistencia específica o una rutina más eficiente. El ensayo también sirve para memorizar sin pensar.

## Ejemplo práctico
Una alumna pierde la línea al pasar de la expansión dorsal posterior al lateral de tríceps. En video se ve que gira sobre las rodillas y sube los hombros. Se marca el pie de giro y se practica la transición diez veces por sesión durante tres semanas. En el ensayo general la transición ya no rompe la pose. La corrección fue específica, no "posar más".

## Cierre
- La transición se diseña, no se improvisa.
- La base se prepara antes de llegar a la pose.
- Los errores suelen estar en pies, pelvis y hombros.
- Ensaya a velocidad y duración de competencia.
- La resistencia específica se entrena como cualquier otra capacidad.$txt$,
        'objetivos', $obj$["Diseñar transiciones fluidas entre poses","Corregir los errores más comunes de alineación","Ensayar la rutina con el tiempo real de competencia"]$obj$::jsonb
      ),
      duracion_minutos = 45
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 11
    AND t.orden = 2
    AND l.orden = 2;

  -- Módulo 11, tema 3, lección 1: Preparación competitiva: tres fases macro
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás estructurar una preparación en fases con objetivos claros y explicar por qué el calendario no se negocia con la biología.

## Desarrollo
### Fase 1: base y desarrollo
El objetivo es construir músculo y fuerza con un superávit pequeño o mantenimiento. Se trabaja la técnica, el volumen tolerable y la adherencia. Esta fase puede durar meses y no tiene sentido acortarla si el atleta aún está lejos de su potencial.

### Fase 2: preparación
El objetivo es reducir grasa y conservar masa muscular. El déficit es moderado, la proteína sube y el entrenamiento de fuerza se mantiene. Se añade trabajo de poses y se ajusta el cardio según la respuesta. Los controles son frecuentes: fuerza, peso, medidas y bienestar.

### Fase 3: puesta a punto
Las últimas semanas buscan llegar descansado y con la mejor condición posible. Se reduce el volumen, se mantiene la intensidad y se practica la rutina. Los cambios grandes se evitan: el cuerpo no responde bien a sorpresas cerca de la fecha.

### Distribución del tiempo
Una preparación natural razonable suele durar entre 16 y 24 semanas, según el punto de partida. Acortarla fuerza déficits agresivos y aumenta la pérdida de músculo. Alargarla sin control puede producir fatiga y problemas de salud.

### Riesgos de acortar
- Pérdida de masa muscular.
- Fatiga, insomnio y caída del rendimiento.
- Mayor riesgo de lesión.
- Problemas hormonales y de estado de ánimo.
- Llegar a la fecha sin haber practicado poses.

## Ejemplo práctico
Un atleta quiere competir en 12 semanas y está a 10 kg de su peso objetivo. El ritmo necesario sería agresivo. Se le presentan dos opciones: elegir un evento posterior o aceptar un resultado deportivo peor con más riesgo. El atleta decide esperar. La decisión no fue falta de ambición: fue planificación.

## Cierre
- La preparación tiene base, déficit y puesta a punto.
- Cada fase tiene un objetivo distinto.
- El tiempo se planifica según el punto de partida.
- Acortar la preparación aumenta el riesgo.
- La salud y la práctica de poses son parte del resultado.$txt$,
        'objetivos', $obj$["Describir las fases de una preparación natural","Distribuir el tiempo y los objetivos de cada fase","Reconocer los riesgos de acortar la preparación"]$obj$::jsonb
      ),
      duracion_minutos = 90
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 11
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 11, tema 4, lección 2: Peak week: manipulación de carbohidratos, agua y sodio
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás explicar qué es la peak week, por qué no es una fórmula universal y por qué no debes aplicar protocolos de agua o sodio sin supervisión.

## Desarrollo
### Qué es la peak week
La peak week es la última semana antes de competir. Algunos atletas ajustan carbohidratos, agua, sodio y entrenamiento para intentar llegar más definidos y con más volumen muscular. No existe un protocolo único y la evidencia sobre su eficacia es limitada.

### Lo que se busca
El objetivo es mejorar la apariencia sin comprometer la salud ni el rendimiento. En la práctica, muchos atletas solo reducen la fibra y el volumen de entrenamiento, mantienen la proteína y practican poses. Eso ya puede ser suficiente.

### Manipulación de agua y sodio
Cortar el agua o cargar sodio de forma extrema puede causar deshidratación, calambres, mareos, alteraciones del ritmo cardíaco y pérdida de rendimiento. En personas con condiciones cardíacas o renales, el riesgo es mayor. No es una práctica que un entrenador deba indicar sin supervisión médica.

### Manipulación de carbohidratos
La carga de carbohidratos puede aumentar el glucógeno y el volumen muscular, pero también el peso y la sensación de hinchazón. La respuesta es individual. Probar algo nuevo la semana de la competencia es una mala idea: lo que no se ensayó antes no se estrena en tarima.

### Regla de seguridad
Nada nuevo en la última semana. Si el atleta decide manipular agua o sodio, debe hacerlo con seguimiento médico y con un plan de emergencia. El entrenador no improvisa protocolos de riesgo.

### Señales para detener
Mareo, palpitaciones, calambres intensos, confusión, debilidad marcada o incapacidad para mantener la pose requieren atención inmediata y suspender la práctica.

## Ejemplo práctico
Un atleta planea cortar el agua tres días antes porque lo vio en un video. No lo ha probado nunca. Se le explica el riesgo y se propone una alternativa: mantener la hidratación normal, reducir la fibra y practicar la rutina. Llega a la competencia estable, sin calambres y con energía para posar. No tuvo una peak week "perfecta": tuvo una peak week segura.

## Cierre
- La peak week no tiene un protocolo universal.
- La evidencia sobre su eficacia es limitada.
- Manipular agua y sodio puede ser peligroso.
- Nada nuevo se estrena la semana de la competencia.
- Ante síntomas, se detiene y se consulta.$txt$,
        'objetivos', $obj$["Explicar qué se hace en una peak week y por qué es controvertido","Identificar los riesgos de la manipulación de agua y sodio","Delimitar cuándo se requiere supervisión médica"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 11
    AND t.orden = 4
    AND l.orden = 2;

  -- Módulo 12, tema 1, lección 1: Comunicación efectiva con el atleta
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás conducir una conversación de entrenamiento con escucha activa, dar retroalimentación útil y reconocer los límites de tu rol.

## Desarrollo
### Escucha activa
Escuchar no es esperar el turno para hablar. Es parafrasear lo que el alumno dijo, hacer preguntas abiertas y verificar que entendiste. "Entonces, lo que más te frustra es no poder entrenar los viernes, ¿es así?" evita muchos malentendidos.

### Preguntas abiertas
Las preguntas cerradas sirven para confirmar. Las abiertas sirven para explorar. "¿Cómo te sentiste esta semana?" produce más información que "¿todo bien?". "¿Qué te impidió completar la sesión?" produce más que "¿fallaste?".

### Retroalimentación específica
Una devolución útil describe lo observado, el efecto y la corrección. "Cuando bajas la barra, los codos se abren y el hombro se adelanta; prueba acercar el agarre dos centímetros" es más útil que "hazlo mejor".

La retroalimentación debe llegar en el momento y en cantidad manejable. Tres correcciones a la vez abruman.

### Comunicación de resultados
Los resultados se explican con datos y sin promesas. "En cuatro semanas subiste 5 kg en sentadilla y mantuviste el peso" es verificable. "Vas a transformar tu cuerpo" no lo es.

### Cuándo derivar
Si el alumno habla de angustia intensa, atracones, obsesión con el peso o síntomas depresivos, el entrenador escucha y deriva. No diagnostica ni trata.

## Ejemplo práctico
Una alumna dice que "no puede" con el plan. En lugar de insistir, el entrenador pregunta qué parte le cuesta. Descubre que las sesiones de 90 minutos chocan con el cuidado de un familiar. Se rediseña el plan en sesiones de 45 minutos y mejora la adherencia. El problema no era falta de disciplina: era un plan que no escuchaba su contexto.

## Cierre
- Escucha activa es parafrasear y verificar.
- Las preguntas abiertas producen información útil.
- La retroalimentación describe, explica y corrige.
- Los resultados se comunican con datos, sin promesas.
- Ante señales de riesgo, se deriva.$txt$,
        'objetivos', $obj$["Aplicar escucha activa en una entrevista de entrenamiento","Dar retroalimentación clara y específica","Detectar cuándo la comunicación requiere derivación"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 12
    AND t.orden = 1
    AND l.orden = 1;

  -- Módulo 12, tema 2, lección 1: Ética y límites profesionales
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás aplicar los principios éticos básicos del entrenador y responder a solicitudes que superan su formación.

## Desarrollo
### Consentimiento informado
Antes de evaluar o entrenar, el alumno debe saber qué se hará, para qué, qué riesgos existen y que puede retirarse. El consentimiento no es un formulario firmado y olvidado: es una conversación documentada.

### Confidencialidad
La información de salud, composición corporal y hábitos es privada. No se comparte en redes, grupos o conversaciones con otros clientes. Si se usa un caso con fines educativos, se anonimiza y se pide autorización.

### Competencia y límites
El entrenador actúa dentro de su formación. No diagnostica, no prescribe medicamentos ni dietas clínicas, no interpreta estudios médicos y no trata trastornos alimentarios. Cuando el caso lo supera, deriva.

### Conflictos de interés
Un patrocinador, una comisión por venta o un vínculo personal pueden influir en una recomendación. El conflicto se declara y, si impide actuar con objetividad, se aparta.

### Solicitudes fuera del alcance
Si un alumno pide un plan para una lesión diagnosticada, un protocolo de sustancias o una dieta para una enfermedad, la respuesta es la misma: no corresponde y se deriva. Explicar el motivo mantiene la confianza.

### Documentación
Registrar el consentimiento, las derivaciones y los cambios de plan protege al alumno y al profesional.

## Ejemplo práctico
Un cliente pide un plan para "curar" una tendinopatía diagnosticada. El entrenador explica que puede adaptar el entrenamiento dentro de lo que el médico autorice, pero no tratar la lesión. Le pide el alta o las indicaciones del profesional y coordina el plan con ellas. El cliente entiende el límite y la relación se fortalece.

## Cierre
- El consentimiento informado es una conversación documentada.
- La confidencialidad protege datos y confianza.
- Cada profesional actúa dentro de su formación.
- Los conflictos de interés se declaran.
- Derivar es una respuesta ética, no una derrota.$txt$,
        'objetivos', $obj$["Aplicar los principios de consentimiento, confidencialidad y competencia","Identificar conflictos de interés","Actuar frente a una solicitud fuera del alcance profesional"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 12
    AND t.orden = 2
    AND l.orden = 1;

  -- Módulo 12, tema 3, lección 1: Registro y gestión profesional del servicio
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás llevar un registro profesional, proteger los datos del alumno y ordenar la parte administrativa del servicio.

## Desarrollo
### Qué registrar
- Datos de contacto y consentimiento.
- Objetivo y plan acordado.
- Sesiones realizadas y ejercicios principales.
- Cargas, repeticiones y molestias.
- Derivaciones y cambios de plan.

Un registro simple en una hoja de cálculo o en una libreta con columnas claras es suficiente para empezar. Lo importante es que sea consistente y privado.

### Protección de datos
La Ley Orgánica de Protección de Datos Personales de Ecuador establece obligaciones sobre el tratamiento de datos personales. En la práctica: recoger solo lo necesario, informar para qué se usa, guardar con acceso limitado y no compartir sin autorización.

Los datos de salud son especialmente sensibles. No se envían por canales abiertos ni se publican.

### Presupuesto y contrato
El presupuesto debe incluir qué se ofrece, cuántas sesiones, duración, precio, forma de pago y política de cancelación. Un contrato simple evita malentendidos. No se prometen resultados que no dependen del entrenador.

### Cobro y formalidad
Definir fecha de pago, comprobante y consecuencias del retraso. La informalidad excesiva complica la relación y la contabilidad. Si el volumen crece, conviene asesorarse en materia tributaria.

### Límites del servicio
El contrato también aclara lo que no se incluye: dietas clínicas, diagnóstico, fisioterapia. Esa claridad protege a ambas partes.

## Ejemplo práctico
Un entrenador atiende a diez alumnos con notas en el móvil. Pierde el historial de dos y no recuerda qué les recomendó. Se pasa a una hoja con una pestaña por alumno, acceso con contraseña y copia de seguridad. En un mes puede comparar cargas y justificar decisiones. El cambio no fue tecnológico: fue profesional.

## Cierre
- Registra objetivo, sesiones, cargas y derivaciones.
- Recoge solo los datos necesarios y protégelos.
- El presupuesto y el contrato evitan malentendidos.
- Aclara lo que no incluye el servicio.
- La formalidad sostiene la confianza.$txt$,
        'objetivos', $obj$["Diseñar un registro simple de sesiones y resultados","Explicar las obligaciones básicas de protección de datos","Organizar presupuesto, contrato y cobro"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 12
    AND t.orden = 3
    AND l.orden = 1;

  -- Módulo 12, tema 4, lección 1: Formación continua y código de conducta personal
  UPDATE lecciones l
  SET contenido_json = jsonb_build_object(
        'contenido', $txt$## Objetivo
Al terminar esta lección podrás planificar tu actualización profesional y escribir un código de conducta que guíe tus decisiones cuando nadie está mirando.

## Desarrollo
### Por qué actualizarse
La evidencia cambia. Lo que se enseñaba hace diez años puede haberse matizado. Un entrenador que no se actualiza repite errores con más confianza. La formación continua no es acumular certificados: es revisar prácticas.

### Cómo elegir formación
- ¿Tiene una base verificable o solo carisma?
- ¿Cita fuentes y reconoce límites?
- ¿Enseña a evaluar, no solo a copiar rutinas?
- ¿Actualiza su contenido?
- ¿Declara conflictos de interés?

### Un plan realista
Dos o tres fuentes por trimestre, una revisión de un tema por mes y un registro de lo aprendido. Menos cursos y más aplicación. La formación que no cambia una decisión no sirvió.

### Código de conducta personal
Un código breve con cinco o seis compromisos:
- No recomendar sustancias prohibidas.
- No prometer resultados que no controlo.
- Derivar cuando el caso me supera.
- Proteger los datos del alumno.
- Declarar conflictos de interés.
- Revisar mi práctica con datos.

### Evaluación de la propia práctica
Cada trimestre se revisan tres preguntas: ¿qué decisiones cambié por lo que aprendí?, ¿qué alumnos no progresaron y por qué?, ¿qué derivé y qué evité? Las respuestas valen más que un diploma en la pared.

## Ejemplo práctico
Un entrenador lleva cinco años con el mismo curso y la misma rutina. Se propone revisar un tema por mes y cambiar una decisión concreta. En el primer mes revisa el volumen semanal y ajusta dos planes. En el segundo revisa el sueño y añade un registro. Al final del trimestre tiene tres cambios verificables y dos alumnos que vuelven a progresar. La formación se midió por decisiones, no por horas.

## Cierre
- La evidencia cambia y la práctica debe revisarse.
- Elige formación que enseñe a evaluar, no solo a copiar.
- Un plan de dos o tres fuentes por trimestre es suficiente.
- El código de conducta se escribe antes del conflicto.
- Evalúa tu práctica por decisiones cambiadas, no por certificados.$txt$,
        'objetivos', $obj$["Diseñar un plan de formación continua realista","Redactar un código de conducta personal","Evaluar la propia práctica con criterios verificables"]$obj$::jsonb
      ),
      duracion_minutos = 60
  FROM temas t, modulos m
  WHERE l.tema_id = t.id
    AND t.modulo_id = m.id
    AND m.curso_id = v_curso_id
    AND m.orden = 12
    AND t.orden = 4
    AND l.orden = 1;
END $$;

-- ============================================================
-- 020 - BANCO EQUILIBRADO DE 240 PREGUNTAS
-- ============================================================
-- 12 preguntas de opción múltiple y 8 de verdadero/falso por módulo.
-- Cada pregunta vale 1 punto y tiene una sola respuesta correcta.
-- La opción correcta rota de posición: 3 por letra en cada módulo.
-- Verdadero/falso: 4 verdaderas y 4 falsas por módulo.
-- La explicación de cada respuesta indica el módulo a repasar.
--
-- Es idempotente: si la evaluación ya tiene este banco (20 preguntas,
-- 12 de opción múltiple y 8 de verdadero/falso, con la descripción nueva),
-- no se modifica ni se borran respuestas de intentos existentes.
--
-- Al reemplazar preguntas se eliminan las respuestas vinculadas a las
-- preguntas anteriores (ON DELETE CASCADE). Aplicar solo cuando no haya
-- intentos calificados en curso sobre el banco viejo.
-- ============================================================

-- Módulo 1: Fundamentos
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 1
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 1';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué define la condición de atleta natural en el culturismo natural?', 'opcion_multiple', 1, 1, 'La condición natural es reglamentaria: se acredita con reglas y controles, no con la apariencia. Repasa el Módulo 1: Fundamentos.', 'facil', v_modulo_id),
  (v_eval_id, '¿Cuál de estos es un criterio de juzgamiento en tarima?', 'opcion_multiple', 1, 2, 'Los criterios incluyen muscularidad, proporción, simetría, condición y presentación. La estatura o la popularidad no son criterios. Repasa el Módulo 1: Fundamentos.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué busca la sobrecarga progresiva?', 'opcion_multiple', 1, 3, 'La sobrecarga progresiva aumenta el estímulo de forma controlada mediante carga, repeticiones, técnica o volumen. Repasa el Módulo 1: Fundamentos.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno quiere mejorar el press de banca, pero solo entrena curl de bíceps. ¿Qué principio está incumpliendo?', 'opcion_multiple', 1, 4, 'La especificidad indica que el entrenamiento debe parecerse al objetivo. El curl no entrena el press de banca. Repasa el Módulo 1: Fundamentos.', 'medio', v_modulo_id),
  (v_eval_id, 'Dos alumnos de la misma edad reciben planes distintos porque tienen experiencia y recuperación diferentes. ¿Qué principio se aplica?', 'opcion_multiple', 1, 5, 'La individualización adapta el plan a la experiencia, la técnica, la edad y la recuperación de cada persona. Repasa el Módulo 1: Fundamentos.', 'medio', v_modulo_id),
  (v_eval_id, 'Un atleta suspende el entrenamiento durante varias semanas. ¿Qué es lo más probable que ocurra?', 'opcion_multiple', 1, 6, 'La reversibilidad significa que las adaptaciones se reducen cuando desaparece el estímulo. Repasa el Módulo 1: Fundamentos.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Cuál es la función central del entrenador?', 'opcion_multiple', 1, 7, 'El entrenador evalúa, planifica, enseña y ajusta. El diagnóstico y la prescripción corresponden a otros profesionales. Repasa el Módulo 1: Fundamentos.', 'facil', v_modulo_id),
  (v_eval_id, 'Durante una sesión, un alumno presenta dolor torácico. ¿Qué corresponde hacer?', 'opcion_multiple', 1, 8, 'El dolor torácico es una bandera roja: se detiene la actividad y se deriva. No se resuelve con un ajuste del entrenamiento. Repasa el Módulo 1: Fundamentos.', 'medio', v_modulo_id),
  (v_eval_id, '¿Para qué sirve registrar cargas y resultados?', 'opcion_multiple', 1, 9, 'El registro permite tomar decisiones, detectar estancamientos y dar continuidad al proceso. Repasa el Módulo 1: Fundamentos.', 'facil', v_modulo_id),
  (v_eval_id, 'Un plan es muy completo, pero el alumno no puede cumplirlo por su horario. ¿Qué decisión es más razonable?', 'opcion_multiple', 1, 10, 'Un plan sostenible supera a uno perfecto que no se cumple. La adherencia es parte del resultado. Repasa el Módulo 1: Fundamentos.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué relación hay entre consistencia y resultados?', 'opcion_multiple', 1, 11, 'La consistencia y la recuperación permiten que las adaptaciones se acumulen. Repasa el Módulo 1: Fundamentos.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Cuál de estas afirmaciones sobre la apariencia física es correcta?', 'opcion_multiple', 1, 12, 'La apariencia no acredita la condición natural; eso corresponde a reglas y controles. Repasa el Módulo 1: Fundamentos.', 'dificil', v_modulo_id),
  (v_eval_id, 'La condición natural se verifica con reglas y controles, no con la apariencia.', 'verdadero_falso', 1, 13, 'Verdadero. La naturalidad es una condición reglamentaria. Repasa el Módulo 1: Fundamentos.', 'facil', v_modulo_id),
  (v_eval_id, 'La sobrecarga progresiva puede lograrse aumentando la carga, las repeticiones o mejorando la técnica.', 'verdadero_falso', 1, 14, 'Verdadero. Hay varias formas de aumentar el estímulo de forma gradual. Repasa el Módulo 1: Fundamentos.', 'medio', v_modulo_id),
  (v_eval_id, 'Todos los atletas deben seguir exactamente la misma rutina.', 'verdadero_falso', 1, 15, 'Falso. El plan se individualiza según la experiencia, la recuperación y el contexto. Repasa el Módulo 1: Fundamentos.', 'facil', v_modulo_id),
  (v_eval_id, 'El principio de especificidad indica que el entrenamiento debe parecerse al objetivo del atleta.', 'verdadero_falso', 1, 16, 'Verdadero. Las adaptaciones dependen del tipo de estímulo. Repasa el Módulo 1: Fundamentos.', 'medio', v_modulo_id),
  (v_eval_id, 'El entrenador puede diagnosticar lesiones y recetar medicamentos.', 'verdadero_falso', 1, 17, 'Falso. Eso excede su formación; debe derivar. Repasa el Módulo 1: Fundamentos.', 'facil', v_modulo_id),
  (v_eval_id, 'El descanso y el sueño no forman parte del proceso de adaptación.', 'verdadero_falso', 1, 18, 'Falso. La recuperación es parte del proceso: el estímulo se convierte en adaptación con descanso. Repasa el Módulo 1: Fundamentos.', 'medio', v_modulo_id),
  (v_eval_id, 'Si un alumno no progresa durante varias semanas, lo primero es duplicar el volumen.', 'verdadero_falso', 1, 19, 'Falso. Primero se revisan datos, recuperación, técnica y contexto antes de cambiar una variable. Repasa el Módulo 1: Fundamentos.', 'dificil', v_modulo_id),
  (v_eval_id, 'Un plan sostenible suele superar a uno más exigente que el alumno no puede cumplir.', 'verdadero_falso', 1, 20, 'Verdadero. La adherencia sostiene los resultados a largo plazo. Repasa el Módulo 1: Fundamentos.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'El cumplimiento de las reglas y los controles de la organización'::text, TRUE::boolean, 1::smallint),
    (1::smallint, 'La apariencia física y la definición muscular que se observa en tarima'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'El peso corporal en competencia'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'La cantidad de años entrenando'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'La estatura del atleta'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'La simetría entre el lado derecho y el izquierdo'::text, TRUE::boolean, 2::smallint),
    (2::smallint, 'El color de piel'::text, FALSE::boolean, 3::smallint),
    (2::smallint, 'La cantidad de seguidores que el atleta tiene en redes sociales'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'Entrenar siempre al fallo'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'Cambiar de rutina completa cada semana sin registrar nada'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'Aumentar el estímulo de forma gradual y registrada'::text, TRUE::boolean, 3::smallint),
    (3::smallint, 'Reducir el descanso al mínimo'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'El principio de reversibilidad'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'El principio de individualización'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'El principio de sobrecarga'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'El principio de especificidad'::text, TRUE::boolean, 4::smallint),
    (5::smallint, 'La individualización'::text, TRUE::boolean, 1::smallint),
    (5::smallint, 'La especificidad'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'El principio de reversibilidad'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'La sobrecarga'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'La fuerza se mantiene igual para siempre, sin ninguna pérdida'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'Parte de las adaptaciones se pierde por reversibilidad'::text, TRUE::boolean, 2::smallint),
    (6::smallint, 'El cuerpo se adapta más rápido al volver'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'La técnica mejora sin entrenar'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'Diagnosticar lesiones y recetar medicamentos'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'Certificar la naturalidad de los atletas'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'Evaluar, planificar, enseñar y ajustar'::text, TRUE::boolean, 3::smallint),
    (7::smallint, 'Prescribir dietas clínicas'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'Aumentar el descanso entre series y continuar la sesión'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'Cambiar el ejercicio y seguir'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'Darle un suplemento estimulante'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'Detener la sesión y derivarlo a un profesional de salud'::text, TRUE::boolean, 4::smallint),
    (9::smallint, 'Para ajustar el plan con datos y dar continuidad'::text, TRUE::boolean, 1::smallint),
    (9::smallint, 'Para comparar alumnos entre sí'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'Para sustituir la evaluación médica y el diagnóstico profesional'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'Para llenar una ficha sin usarla'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'Aumentar el volumen para compensar'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'Simplificarlo para sostener la adherencia'::text, TRUE::boolean, 2::smallint),
    (10::smallint, 'Cambiar de objetivo cada semana'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'Exigir más disciplina sin ajustar el plan'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'Entrenar solo cuando hay motivación es suficiente para progresar'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'Entrenar todos los días sin descanso acelera todo'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'Sostener el plan en el tiempo permite acumular adaptaciones'::text, TRUE::boolean, 3::smallint),
    (11::smallint, 'Cambiar de plan cada mes mejora la adaptación'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'Demuestra que no se usaron sustancias prohibidas'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'Es el único criterio de juzgamiento'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'Sustituye los controles antidopaje'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'No acredita por sí sola la condición natural'::text, TRUE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, FALSE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 2: Anatomía aplicada
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 2
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 2';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué estructura transmite la fuerza del músculo al hueso?', 'opcion_multiple', 1, 1, 'El tendón une músculo con hueso y transmite la fuerza. El ligamento une hueso con hueso. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué tipo de contracción ocurre cuando el músculo se alarga bajo tensión?', 'opcion_multiple', 1, 2, 'En la contracción excéntrica el músculo se alarga bajo tensión y frena el movimiento. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, '¿En qué plano ocurren la flexión y la extensión?', 'opcion_multiple', 1, 3, 'La flexión y la extensión se producen en el plano sagital. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué movimiento acerca la escápula hacia la columna?', 'opcion_multiple', 1, 4, 'La retracción acerca la escápula a la columna; la protracción la aleja. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, '¿Cuál es el agonista principal del press de banca?', 'opcion_multiple', 1, 5, 'El pectoral mayor es el motor principal del press de banca; el dorsal y el bíceps participan de forma secundaria. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno solo hace press de banca y remo, pero no trabaja rotación externa del hombro. ¿Qué falta cubrir?', 'opcion_multiple', 1, 6, 'El manguito rotador estabiliza el hombro; sin trabajo de rotación externa, el equilibrio se incompleta. Repasa el Módulo 2: Anatomía aplicada.', 'medio', v_modulo_id),
  (v_eval_id, 'En un curl de bíceps, ¿qué músculo es el antagonista del movimiento?', 'opcion_multiple', 1, 7, 'El tríceps extiende el codo y se opone a la flexión del bíceps. Repasa el Módulo 2: Anatomía aplicada.', 'medio', v_modulo_id),
  (v_eval_id, '¿Qué grupo muscular extiende la cadera y flexiona la rodilla?', 'opcion_multiple', 1, 8, 'Los isquiosurales flexionan la rodilla y extienden la cadera. El cuádriceps extiende la rodilla. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, 'Si la escápula no rota hacia arriba, ¿qué movimiento se limita?', 'opcion_multiple', 1, 9, 'La rotación escapular hacia arriba es necesaria para levantar el brazo con rango completo. Repasa el Módulo 2: Anatomía aplicada.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué ejercicio cubre principalmente el plano frontal del hombro?', 'opcion_multiple', 1, 10, 'Las elevaciones laterales llevan el brazo en abducción, movimiento del plano frontal. Repasa el Módulo 2: Anatomía aplicada.', 'medio', v_modulo_id),
  (v_eval_id, 'Un alumno tiene dolor al lanzar una pelota y solo entrena press y curl. ¿Qué dirección del movimiento falta?', 'opcion_multiple', 1, 11, 'Lanzar exige rotación y control en el plano transversal; press y curl no cubren esa dirección. Repasa el Módulo 2: Anatomía aplicada.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué músculo estabiliza la pelvis durante la marcha?', 'opcion_multiple', 1, 12, 'El glúteo medio estabiliza la pelvis en el plano frontal durante la marcha. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, 'El tendón une hueso con hueso.', 'verdadero_falso', 1, 13, 'Falso. El tendón une músculo con hueso; el ligamento une hueso con hueso. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, 'El deltoides abduce el hombro.', 'verdadero_falso', 1, 14, 'Verdadero. El deltoides es un abductor del hombro. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, 'La escápula solo se mueve en un plano.', 'verdadero_falso', 1, 15, 'Falso. La escápula se eleva, deprime, protrae, retrae y rota. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, 'El bíceps braquial flexiona el codo y supina el antebrazo.', 'verdadero_falso', 1, 16, 'Verdadero. Cumple ambas funciones. Repasa el Módulo 2: Anatomía aplicada.', 'medio', v_modulo_id),
  (v_eval_id, 'Los isquiosurales flexionan la rodilla y extienden la cadera.', 'verdadero_falso', 1, 17, 'Verdadero. Son flexores de rodilla y extensores de cadera. Repasa el Módulo 2: Anatomía aplicada.', 'facil', v_modulo_id),
  (v_eval_id, 'Un plan que solo entrena el plano sagital cubre todas las direcciones del movimiento.', 'verdadero_falso', 1, 18, 'Falso. Quedan fuera el plano frontal y el transversal. Repasa el Módulo 2: Anatomía aplicada.', 'medio', v_modulo_id),
  (v_eval_id, 'El serrato anterior participa en la protracción escapular.', 'verdadero_falso', 1, 19, 'Verdadero. El serrato anterior protrae la escápula y ayuda a la rotación hacia arriba. Repasa el Módulo 2: Anatomía aplicada.', 'dificil', v_modulo_id),
  (v_eval_id, 'Si aparece dolor articular que aumenta durante el ejercicio, se debe estirar más y continuar.', 'verdadero_falso', 1, 20, 'Falso. El dolor que aumenta es una señal para detener y evaluar; si persiste, se deriva. Repasa el Módulo 2: Anatomía aplicada.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'El ligamento'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'El tendón'::text, TRUE::boolean, 2::smallint),
    (1::smallint, 'La fascia'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'El cartílago'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'Concéntrica'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'Isométrica'::text, FALSE::boolean, 2::smallint),
    (2::smallint, 'Excéntrica'::text, TRUE::boolean, 3::smallint),
    (2::smallint, 'Isocinética'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'Plano frontal'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'Plano transversal'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'Plano oblicuo'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'Plano sagital'::text, TRUE::boolean, 4::smallint),
    (4::smallint, 'Retracción'::text, TRUE::boolean, 1::smallint),
    (4::smallint, 'Protracción'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'Elevación'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'Depresión'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'El dorsal ancho'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'El pectoral mayor'::text, TRUE::boolean, 2::smallint),
    (5::smallint, 'El bíceps braquial'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'El gastrocnemio'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'La flexión y la extensión del codo con carga'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'La extensión de la rodilla'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'La estabilidad del manguito rotador'::text, TRUE::boolean, 3::smallint),
    (6::smallint, 'La flexión plantar del tobillo'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'El braquial'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'El deltoides anterior'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'El romboides'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'El tríceps braquial'::text, TRUE::boolean, 4::smallint),
    (8::smallint, 'Los isquiosurales'::text, TRUE::boolean, 1::smallint),
    (8::smallint, 'El cuádriceps'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'El glúteo medio'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'El tibial anterior'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'La flexión del codo'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'La elevación del brazo por encima de la cabeza'::text, TRUE::boolean, 2::smallint),
    (9::smallint, 'La flexión plantar del tobillo durante la marcha'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'La extensión de la rodilla'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'El curl de bíceps con mancuernas'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'La sentadilla'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Las elevaciones laterales'::text, TRUE::boolean, 3::smallint),
    (10::smallint, 'El press francés'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'La flexión en el plano sagital con press y curl'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'La extensión de rodilla'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'La flexión plantar'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'La rotación en el plano transversal'::text, TRUE::boolean, 4::smallint),
    (12::smallint, 'El glúteo medio'::text, TRUE::boolean, 1::smallint),
    (12::smallint, 'El glúteo mayor'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'El recto femoral'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'El bíceps femoral'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, TRUE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 3: Fisiología del ejercicio
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 3
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 3';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué neurotransmisor se libera en la unión neuromuscular?', 'opcion_multiple', 1, 1, 'La acetilcolina transmite la señal del nervio al músculo. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué ion permite la unión de actina y miosina?', 'opcion_multiple', 1, 2, 'El calcio liberado desde el retículo sarcoplásmico permite que actina y miosina formen puentes cruzados. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué sistema energético predomina en un esfuerzo máximo de 5 a 10 segundos?', 'opcion_multiple', 1, 3, 'Los fosfágenos aportan energía rápida para esfuerzos muy breves y potentes. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué sistema predomina en un esfuerzo intenso de uno a dos minutos?', 'opcion_multiple', 1, 4, 'La glucólisis predomina en esfuerzos intensos de decenas de segundos a unos dos minutos. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, '¿Cuál es el estímulo principal de la hipertrofia?', 'opcion_multiple', 1, 5, 'La tensión mecánica es el estímulo principal; el estrés metabólico colabora, pero el daño no es la meta. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno hace 30 repeticiones lentas, siente mucho ardor y usa una carga muy baja. ¿Qué debe revisar primero?', 'opcion_multiple', 1, 6, 'El ardor no sustituye la tensión mecánica. Si la carga es muy baja, el estímulo para fuerza e hipertrofia puede ser insuficiente. Repasa el Módulo 3: Fisiología del ejercicio.', 'medio', v_modulo_id),
  (v_eval_id, '¿Qué papel cumple el daño muscular en la hipertrofia?', 'opcion_multiple', 1, 7, 'El daño no es el objetivo del entrenamiento; puede interferir con la recuperación. Repasa el Módulo 3: Fisiología del ejercicio.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué fibras se reclutan primero al aumentar la fuerza?', 'opcion_multiple', 1, 8, 'El reclutamiento sigue el principio de tamaño: primero las unidades motoras de menor umbral. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, 'Un corredor de 10 km quiere mejorar su resistencia y hace solo series de tres repeticiones pesadas. ¿Qué análisis es correcto?', 'opcion_multiple', 1, 9, 'La especificidad importa: las series pesadas desarrollan fuerza, pero no sustituyen el trabajo aeróbico específico. Repasa el Módulo 3: Fisiología del ejercicio.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué estrategia ayuda a manejar la fatiga acumulada?', 'opcion_multiple', 1, 10, 'La descarga y el sueño permiten recuperar rendimiento; más volumen no siempre es la respuesta. Repasa el Módulo 3: Fisiología del ejercicio.', 'medio', v_modulo_id),
  (v_eval_id, '¿Qué es la fatiga central?', 'opcion_multiple', 1, 11, 'La fatiga central reduce la capacidad del sistema nervioso para activar el músculo. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, 'Si el rendimiento cae durante dos sesiones seguidas, ¿qué corresponde?', 'opcion_multiple', 1, 12, 'Una caída sostenida es una señal para ajustar la carga, el volumen o la recuperación. Repasa el Módulo 3: Fisiología del ejercicio.', 'medio', v_modulo_id),
  (v_eval_id, 'El ATP es necesario para la contracción y también para la relajación muscular.', 'verdadero_falso', 1, 13, 'Verdadero. El ATP sostiene el ciclo de puentes cruzados y la relajación. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, 'Los tres sistemas energéticos funcionan de forma simultánea, aunque uno predomine.', 'verdadero_falso', 1, 14, 'Verdadero. Los sistemas se solapan y uno predomina según la intensidad y la duración. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, 'La hipertrofia es solo un aumento del tamaño visible del músculo.', 'verdadero_falso', 1, 15, 'Falso. La hipertrofia es crecimiento de la fibra muscular, no solo un cambio visible. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, 'El estrés metabólico es obligatorio para que haya hipertrofia.', 'verdadero_falso', 1, 16, 'Falso. Colabora, pero la tensión mecánica es el estímulo principal. Repasa el Módulo 3: Fisiología del ejercicio.', 'medio', v_modulo_id),
  (v_eval_id, 'Un daño muscular intenso es señal de un entrenamiento bien programado.', 'verdadero_falso', 1, 17, 'Falso. El daño excesivo aumenta la fatiga y no es la meta. Repasa el Módulo 3: Fisiología del ejercicio.', 'dificil', v_modulo_id),
  (v_eval_id, 'Dormir entre 7 y 9 horas favorece la recuperación.', 'verdadero_falso', 1, 18, 'Verdadero. El sueño es parte de la recuperación y de la adaptación. Repasa el Módulo 3: Fisiología del ejercicio.', 'facil', v_modulo_id),
  (v_eval_id, 'Ante señales de alarma, se debe seguir entrenando para no perder adaptaciones.', 'verdadero_falso', 1, 19, 'Falso. Las señales de alarma obligan a detener y derivar. Repasa el Módulo 3: Fisiología del ejercicio.', 'medio', v_modulo_id),
  (v_eval_id, 'La fatiga acumulada se detecta mejor por tendencias que por una sola sesión.', 'verdadero_falso', 1, 20, 'Verdadero. Una sesión aislada no define la fatiga acumulada; importa la tendencia. Repasa el Módulo 3: Fisiología del ejercicio.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'La dopamina'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'La serotonina del sistema nervioso'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'La acetilcolina'::text, TRUE::boolean, 3::smallint),
    (1::smallint, 'La adrenalina'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'El sodio'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'El potasio'::text, FALSE::boolean, 2::smallint),
    (2::smallint, 'El cloro'::text, FALSE::boolean, 3::smallint),
    (2::smallint, 'El calcio'::text, TRUE::boolean, 4::smallint),
    (3::smallint, 'El sistema de fosfágenos'::text, TRUE::boolean, 1::smallint),
    (3::smallint, 'La glucólisis'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'El sistema oxidativo de larga duración'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'La beta-oxidación'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'El sistema de fosfágenos'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'La glucólisis'::text, TRUE::boolean, 2::smallint),
    (4::smallint, 'El sistema oxidativo'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'El sistema de creatina-fosfato'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'El daño muscular intenso'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'El dolor durante la serie'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'La tensión mecánica'::text, TRUE::boolean, 3::smallint),
    (5::smallint, 'El número de ejercicios por sesión'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'El color de la banda elástica'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'La cantidad de suplementos'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'El número de estiramientos al final'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'La carga y la tensión mecánica'::text, TRUE::boolean, 4::smallint),
    (7::smallint, 'No es la meta y puede aumentar la fatiga'::text, TRUE::boolean, 1::smallint),
    (7::smallint, 'Es obligatorio para que haya crecimiento'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'Cuanto más daño, mejor el resultado'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'Solo ocurre en principiantes'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'Solo las tipo IIx'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'Las de menor umbral, tipo I'::text, TRUE::boolean, 2::smallint),
    (8::smallint, 'Las fibras cardiacas del corazón'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'Las fibras lisas'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'El entrenamiento cubre perfectamente el sistema oxidativo y la resistencia aeróbica'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'Las series pesadas son el único estímulo para correr más'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'El estímulo prioriza fuerza y fosfágenos, no la resistencia específica'::text, TRUE::boolean, 3::smallint),
    (9::smallint, 'El sistema oxidativo deja de participar'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'Aumentar el volumen cada semana'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'Eliminar los días de descanso'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Entrenar al fallo en todas las series de cada sesión'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'Programar una descarga y cuidar el sueño'::text, TRUE::boolean, 4::smallint),
    (11::smallint, 'Una reducción de la activación del sistema nervioso'::text, TRUE::boolean, 1::smallint),
    (11::smallint, 'Una lesión del tendón'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'Una falta de glucógeno en el hígado y en el músculo'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'Un aumento del volumen plasmático'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'Duplicar el entrenamiento para romper el estancamiento'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'Revisar y ajustar la carga o el volumen'::text, TRUE::boolean, 2::smallint),
    (12::smallint, 'Ignorar la caída y seguir igual'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'Cambiar todos los ejercicios de inmediato'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, FALSE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 4: Biomecánica y técnica
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 4
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 4';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Cómo se calcula el torque?', 'opcion_multiple', 1, 1, 'El torque es fuerza por brazo de momento, es decir, la distancia perpendicular entre la línea de acción y el eje. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué tipo de palanca es la mayoría de las articulaciones del cuerpo?', 'opcion_multiple', 1, 2, 'La mayoría de articulaciones funcionan como palancas de tercera clase, con la fuerza entre el eje y la resistencia. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, 'En la sentadilla, ¿qué deben seguir las rodillas durante el descenso?', 'opcion_multiple', 1, 3, 'Las rodillas pueden avanzar, pero deben seguir la línea de los pies para evitar colapsos. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué característica define al peso muerto rumano?', 'opcion_multiple', 1, 4, 'El peso muerto rumano es una bisagra: la cadera va atrás y la rodilla se flexiona poco. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, 'En el press de banca, ¿qué debe mantenerse estable durante la ejecución?', 'opcion_multiple', 1, 5, 'La retracción escapular y una base estable protegen el hombro y permiten transmitir fuerza. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno levanta los talones al bajar en sentadilla. ¿Qué conviene revisar primero?', 'opcion_multiple', 1, 6, 'Los talones que se levantan suelen indicar una limitación de dorsiflexión o una base inestable. Repasa el Módulo 4: Biomecánica y técnica.', 'medio', v_modulo_id),
  (v_eval_id, 'Las rodillas de un alumno colapsan hacia adentro en la sentadilla. ¿Qué hacer?', 'opcion_multiple', 1, 7, 'El colapso de rodillas se corrige reduciendo carga y mejorando el control de la cadera. Repasa el Módulo 4: Biomecánica y técnica.', 'medio', v_modulo_id),
  (v_eval_id, 'En el peso muerto rumano, la barra se aleja del cuerpo. ¿Qué consecuencia tiene?', 'opcion_multiple', 1, 8, 'Mantener la barra cerca reduce el brazo de momento y el torque sobre la columna. Repasa el Módulo 4: Biomecánica y técnica.', 'dificil', v_modulo_id),
  (v_eval_id, 'En press de banca, un alumno abre los codos casi 90 grados y pierde la retracción escapular. ¿Qué riesgo aumenta?', 'opcion_multiple', 1, 9, 'Los codos muy abiertos y la escápula suelta aumentan la carga sobre el hombro. Repasa el Módulo 4: Biomecánica y técnica.', 'medio', v_modulo_id),
  (v_eval_id, 'En un remo, ¿cuál es la secuencia correcta?', 'opcion_multiple', 1, 10, 'Primero se retrae la escápula, luego se mueve el brazo y al final se flexiona el codo. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué dice la evidencia sobre el rango de movimiento?', 'opcion_multiple', 1, 11, 'La evidencia favorece rangos amplios con control; los parciales son una herramienta puntual. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno usa solo rangos parciales porque así puede mover más carga. ¿Qué análisis es correcto?', 'opcion_multiple', 1, 12, 'Los parciales pueden usarse con un objetivo, pero no sustituyen el trabajo de rango completo. Repasa el Módulo 4: Biomecánica y técnica.', 'dificil', v_modulo_id),
  (v_eval_id, 'El torque depende solo de la carga y no de la distancia al eje.', 'verdadero_falso', 1, 13, 'Falso. El torque también depende del brazo de momento. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, 'La profundidad de la sentadilla debe adaptarse a la movilidad y al control del alumno.', 'verdadero_falso', 1, 14, 'Verdadero. Forzar profundidad sin control no es una buena decisión. Repasa el Módulo 4: Biomecánica y técnica.', 'medio', v_modulo_id),
  (v_eval_id, 'En el peso muerto rumano se debe terminar en posición neutra, sin hiperextender la espalda.', 'verdadero_falso', 1, 15, 'Verdadero. Se termina en posición neutra; hiperextender aumenta la carga en la zona lumbar. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, 'En el press de banca, los glúteos deben permanecer apoyados en el banco.', 'verdadero_falso', 1, 16, 'Verdadero. Levantar los glúteos desestabiliza la base y cambia la técnica. Repasa el Módulo 4: Biomecánica y técnica.', 'facil', v_modulo_id),
  (v_eval_id, 'En el jalón, la barra debe ir detrás del cuello para lograr más rango.', 'verdadero_falso', 1, 17, 'Falso. La barra va al pecho; detrás del cuello aumenta el riesgo para el hombro. Repasa el Módulo 4: Biomecánica y técnica.', 'medio', v_modulo_id),
  (v_eval_id, 'Un rango completo siempre es mejor, aunque el alumno sienta dolor.', 'verdadero_falso', 1, 18, 'Falso. El rango se adapta a la persona y el dolor es una señal para ajustar. Repasa el Módulo 4: Biomecánica y técnica.', 'dificil', v_modulo_id),
  (v_eval_id, 'Mantener la barra cerca del cuerpo reduce el torque sobre la columna en el peso muerto.', 'verdadero_falso', 1, 19, 'Verdadero. La barra cerca disminuye el brazo de momento. Repasa el Módulo 4: Biomecánica y técnica.', 'dificil', v_modulo_id),
  (v_eval_id, 'Si aparece dolor lumbar en el peso muerto rumano, se debe aumentar la carga para fortalecer la zona.', 'verdadero_falso', 1, 20, 'Falso. El dolor obliga a revisar la técnica, reducir carga y derivar si persiste. Repasa el Módulo 4: Biomecánica y técnica.', 'medio', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'Fuerza dividida entre la masa corporal total del atleta'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'Peso por número de repeticiones'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'Velocidad por tiempo de ejecución'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'Fuerza por distancia perpendicular al eje'::text, TRUE::boolean, 4::smallint),
    (2::smallint, 'Palanca de tercera clase'::text, TRUE::boolean, 1::smallint),
    (2::smallint, 'Palanca de primera clase'::text, FALSE::boolean, 2::smallint),
    (2::smallint, 'Palanca de segunda clase'::text, FALSE::boolean, 3::smallint),
    (2::smallint, 'Palanca de cuarta clase'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'La línea de la cadera'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'La línea de los pies'::text, TRUE::boolean, 2::smallint),
    (3::smallint, 'La línea del pecho'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'La línea de las manos'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'Una sentadilla profunda con mucha flexión de rodilla'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'Un press vertical por encima de la cabeza'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'Una bisagra de cadera con poca flexión de rodilla'::text, TRUE::boolean, 3::smallint),
    (4::smallint, 'Un curl de bíceps con impulso de cadera'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'La escápula suelta y los pies en el aire'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'La columna en flexión y el cuello girado'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'Los codos completamente abiertos y la barra en el cuello'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'La escápula retraída y los pies apoyados'::text, TRUE::boolean, 4::smallint),
    (6::smallint, 'La movilidad de tobillo'::text, TRUE::boolean, 1::smallint),
    (6::smallint, 'El color de las zapatillas'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'La cantidad de series'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'El número de suplementos'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'Aumentar la carga para estabilizar'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'Reducir la carga y trabajar abducción de cadera'::text, TRUE::boolean, 2::smallint),
    (7::smallint, 'Bloquear las rodillas y bajar más rápido'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'Cambiar a peso muerto rumano sin revisar la técnica'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'Disminuye la tensión en los isquiosurales'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'Mejora la técnica automáticamente'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'Aumenta el torque en la columna'::text, TRUE::boolean, 3::smallint),
    (8::smallint, 'Reduce el riesgo de lesión'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'Dolor en el tobillo'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'Lesión de isquiosurales'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'Fascitis plantar'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'Molestia en el hombro'::text, TRUE::boolean, 4::smallint),
    (10::smallint, 'Escápula, brazo y codo'::text, TRUE::boolean, 1::smallint),
    (10::smallint, 'Codo, brazo y escápula'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Cadera, cuello y mano'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'Rodilla, tobillo y cadera'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'Solo sirven los rangos parciales'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'Favorece rangos amplios con control'::text, TRUE::boolean, 2::smallint),
    (11::smallint, 'El rango completo siempre lesiona'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'El rango no influye en la adaptación'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'Los parciales siempre son superiores al rango completo en todo'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'La carga alta elimina la necesidad de rango'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'Los parciales son una herramienta, no la base del programa'::text, TRUE::boolean, 3::smallint),
    (12::smallint, 'El rango completo no aporta nada'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, TRUE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 5: Hipertrofia y variables
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 5
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 5';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué es el 1RM?', 'opcion_multiple', 1, 1, 'El 1RM es la repetición máxima con técnica aceptable; el porcentaje de 1RM expresa cargas relativas. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué significa entrenar con RIR 2?', 'opcion_multiple', 1, 2, 'RIR son las repeticiones en reserva: RIR 2 indica que quedaban dos repeticiones posibles. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué rango de repeticiones se asocia con hipertrofia cuando el esfuerzo es suficiente?', 'opcion_multiple', 1, 3, 'La hipertrofia ocurre en un rango amplio si hay esfuerzo suficiente; 6 a 20 es una referencia práctica. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, '¿Cómo se cuenta el volumen de entrenamiento?', 'opcion_multiple', 1, 4, 'El volumen se mide en series efectivas por grupo y semana; los minutos o los ejercicios no reflejan la dosis real. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué muestra la evidencia sobre el volumen y la hipertrofia?', 'opcion_multiple', 1, 5, 'La relación dosis-respuesta tiene retornos decrecientes y está limitada por la recuperación. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno hace 20 series de pecho por semana, no progresa y duerme cinco horas. ¿Qué conviene revisar primero?', 'opcion_multiple', 1, 6, 'Antes de añadir volumen se revisa la recuperación; el sueño limita la adaptación. Repasa el Módulo 5: Hipertrofia y variables.', 'medio', v_modulo_id),
  (v_eval_id, '¿Qué zona de RIR suele ser práctica para la mayoría de las series?', 'opcion_multiple', 1, 7, 'RIR 1 a 3 permite entrenar cerca del fallo con menos fatiga y buena calidad de serie. Repasa el Módulo 5: Hipertrofia y variables.', 'medio', v_modulo_id),
  (v_eval_id, '¿Cuándo puede ser útil llegar al fallo?', 'opcion_multiple', 1, 8, 'El fallo se usa con intención, por ejemplo en la última serie de un ejercicio seguro, no como norma diaria. Repasa el Módulo 5: Hipertrofia y variables.', 'medio', v_modulo_id),
  (v_eval_id, '¿Qué es la doble progresión?', 'opcion_multiple', 1, 9, 'La doble progresión avanza primero las repeticiones y después la carga, de forma medible. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno se estanca en sentadilla, duerme bien y come suficiente. ¿Qué revisar antes de cambiar todo el plan?', 'opcion_multiple', 1, 10, 'Antes de cambiar el programa se revisan volumen, técnica, recuperación y contexto. Repasa el Módulo 5: Hipertrofia y variables.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué modelo de periodización ajusta la carga del día según RIR o RPE?', 'opcion_multiple', 1, 11, 'La periodización autorregulada usa RIR, RPE o rendimiento para ajustar la carga del día. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, '¿Para qué sirve una descarga?', 'opcion_multiple', 1, 12, 'La descarga reduce la fatiga acumulada y forma parte de la planificación. Repasa el Módulo 5: Hipertrofia y variables.', 'dificil', v_modulo_id),
  (v_eval_id, 'La hipertrofia solo ocurre con 8 a 12 repeticiones.', 'verdadero_falso', 1, 13, 'Falso. La hipertrofia ocurre en un rango amplio si el esfuerzo es suficiente. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, 'El fallo muscular y el fallo técnico son lo mismo.', 'verdadero_falso', 1, 14, 'Falso. El fallo técnico aparece cuando la técnica se deteriora; el muscular, cuando no se puede mover la carga. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, 'Los descansos largos suelen ser útiles en ejercicios multiarticulares pesados.', 'verdadero_falso', 1, 15, 'Verdadero. Permiten recuperar fuerza y mantener la calidad de las series. Repasa el Módulo 5: Hipertrofia y variables.', 'medio', v_modulo_id),
  (v_eval_id, 'Dos sesiones por grupo muscular pueden distribuir mejor el volumen semanal.', 'verdadero_falso', 1, 16, 'Verdadero. Repartir el volumen suele mejorar la calidad de las series. Repasa el Módulo 5: Hipertrofia y variables.', 'medio', v_modulo_id),
  (v_eval_id, 'Progresar varias variables a la vez facilita saber qué fue lo que funcionó.', 'verdadero_falso', 1, 17, 'Falso. Cambiar una variable a la vez permite identificar la causa del progreso. Repasa el Módulo 5: Hipertrofia y variables.', 'dificil', v_modulo_id),
  (v_eval_id, 'La descarga forma parte del plan y no es una pérdida de tiempo.', 'verdadero_falso', 1, 18, 'Verdadero. La descarga gestiona la fatiga y sostiene la adaptación. Repasa el Módulo 5: Hipertrofia y variables.', 'facil', v_modulo_id),
  (v_eval_id, 'Si el rendimiento sube y la recuperación es buena, conviene mantener o progresar.', 'verdadero_falso', 1, 19, 'Verdadero. Es una señal para continuar con el estímulo. Repasa el Módulo 5: Hipertrofia y variables.', 'medio', v_modulo_id),
  (v_eval_id, 'Ante un estancamiento, lo primero es cambiar todo el programa.', 'verdadero_falso', 1, 20, 'Falso. Primero se revisan sueño, volumen, técnica y contexto; luego se ajusta una variable. Repasa el Módulo 5: Hipertrofia y variables.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'La carga máxima que se puede levantar una vez con técnica aceptable'::text, TRUE::boolean, 1::smallint),
    (1::smallint, 'La carga que se puede levantar diez veces seguidas con técnica aceptable'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'El peso corporal total del atleta'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'El número de series por sesión'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'Se hicieron dos series menos'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'Quedaban dos repeticiones antes del fallo técnico'::text, TRUE::boolean, 2::smallint),
    (2::smallint, 'Se levantó el doble del peso'::text, FALSE::boolean, 3::smallint),
    (2::smallint, 'Se descansó dos minutos entre series y ejercicios'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'Solo de 1 a 3 repeticiones'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'Solo más de 40 repeticiones'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'Un rango amplio, aproximadamente de 6 a 20 repeticiones'::text, TRUE::boolean, 3::smallint),
    (3::smallint, 'Únicamente diez repeticiones exactas en cada una de las series'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'En minutos totales de gimnasio'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'En número de ejercicios por sesión'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'En kilos levantados solo el primer día de la semana'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'En series efectivas por grupo muscular y semana'::text, TRUE::boolean, 4::smallint),
    (5::smallint, 'Más volumen ayuda, con rendimientos decrecientes'::text, TRUE::boolean, 1::smallint),
    (5::smallint, 'Más volumen siempre duplica el resultado sin excepción'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'El volumen no influye en la hipertrofia'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'Solo funciona el volumen máximo posible'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'Añadir más series de pecho'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'La recuperación y el sueño'::text, TRUE::boolean, 2::smallint),
    (6::smallint, 'Cambiar todos los ejercicios'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'Aumentar el peso sin revisar nada'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'RIR 8 a 10'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'RIR 0 en todas las series'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'RIR 1 a 3'::text, TRUE::boolean, 3::smallint),
    (7::smallint, 'RIR 5 a 7 en todos los ejercicios'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'En todas las series de sentadilla'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'En cada calentamiento'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'Cuando se quiere reducir la fatiga de la sesión'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'En la última serie de un ejercicio seguro'::text, TRUE::boolean, 4::smallint),
    (9::smallint, 'Subir repeticiones dentro de un rango y luego aumentar la carga'::text, TRUE::boolean, 1::smallint),
    (9::smallint, 'Cambiar de ejercicio cada dos semanas sin registrar ninguna carga'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'Hacer dos sesiones el mismo día'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'Duplicar el volumen cada semana'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'Solo el color de la ropa del alumno'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'Volumen, técnica y contexto'::text, TRUE::boolean, 2::smallint),
    (10::smallint, 'El número de seguidores'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'La marca de las zapatillas'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'La lineal estricta'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'La de bloques fijos'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'La autorregulada'::text, TRUE::boolean, 3::smallint),
    (11::smallint, 'La de carga constante'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'Para perder masa muscular rápido y sin ningún control'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'Para duplicar el volumen'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'Para eliminar la técnica'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'Para reducir la fatiga y consolidar adaptaciones'::text, TRUE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, TRUE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 6: Programación y periodización
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 6
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 6';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué datos debe recoger la entrevista inicial?', 'opcion_multiple', 1, 1, 'La entrevista recoge objetivo, historial, salud, disponibilidad, equipamiento y hábitos. Repasa el Módulo 6: Programación y periodización.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué debe ir primero en una sesión de entrenamiento?', 'opcion_multiple', 1, 2, 'Lo prioritario va primero, cuando hay más energía y atención. Repasa el Módulo 6: Programación y periodización.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué es un microciclo?', 'opcion_multiple', 1, 3, 'El microciclo organiza el entrenamiento de una semana. Repasa el Módulo 6: Programación y periodización.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué permite la doble progresión?', 'opcion_multiple', 1, 4, 'La doble progresión avanza repeticiones dentro de un rango y luego la carga. Repasa el Módulo 6: Programación y periodización.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué RIR es práctico para la mayoría de las series?', 'opcion_multiple', 1, 5, 'RIR 1 a 3 permite entrenar con calidad y controlar la fatiga. Repasa el Módulo 6: Programación y periodización.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno solo puede entrenar tres días de 45 minutos. ¿Qué plan es adecuado?', 'opcion_multiple', 1, 6, 'El plan debe caber en la vida real; se ajusta la frecuencia y la duración. Repasa el Módulo 6: Programación y periodización.', 'medio', v_modulo_id),
  (v_eval_id, 'Un alumno siente dolor lumbar en el peso muerto. ¿Qué corresponde?', 'opcion_multiple', 1, 7, 'El dolor exige ajustar la variante y derivar si no mejora. Repasa el Módulo 6: Programación y periodización.', 'medio', v_modulo_id),
  (v_eval_id, 'Si el rendimiento se estanca y la fatiga es alta, ¿qué respuesta es razonable?', 'opcion_multiple', 1, 8, 'Con fatiga alta, la descarga permite recuperar y volver a progresar. Repasa el Módulo 6: Programación y periodización.', 'medio', v_modulo_id),
  (v_eval_id, 'Si el rendimiento se estanca y la fatiga es baja, ¿qué respuesta es razonable?', 'opcion_multiple', 1, 9, 'Con fatiga baja, el estancamiento puede indicar que falta estímulo. Repasa el Módulo 6: Programación y periodización.', 'medio', v_modulo_id),
  (v_eval_id, 'Si la adherencia al plan cae, ¿qué conviene hacer?', 'opcion_multiple', 1, 10, 'Un plan que no se cumple debe simplificarse para recuperar adherencia. Repasa el Módulo 6: Programación y periodización.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Por qué conviene documentar los cambios del plan?', 'opcion_multiple', 1, 11, 'El registro de cambios permite evaluar su efecto y ajustar con criterio. Repasa el Módulo 6: Programación y periodización.', 'dificil', v_modulo_id),
  (v_eval_id, 'Cerca de una competencia, ¿qué cambios conviene evitar?', 'opcion_multiple', 1, 12, 'Cerca de la competencia se evitan sorpresas; se mantiene lo que ya está probado. Repasa el Módulo 6: Programación y periodización.', 'dificil', v_modulo_id),
  (v_eval_id, 'La entrevista inicial solo sirve para llenar una ficha.', 'verdadero_falso', 1, 13, 'Falso. La entrevista debe cambiar las decisiones del plan. Repasa el Módulo 6: Programación y periodización.', 'facil', v_modulo_id),
  (v_eval_id, 'El calentamiento, la parte principal y el cierre tienen funciones distintas.', 'verdadero_falso', 1, 14, 'Verdadero. Cada bloque cumple un objetivo dentro de la sesión. Repasa el Módulo 6: Programación y periodización.', 'facil', v_modulo_id),
  (v_eval_id, 'Entrenar al fallo todos los días es la mejor forma de progresar.', 'verdadero_falso', 1, 15, 'Falso. El fallo diario acumula fatiga innecesaria. Repasa el Módulo 6: Programación y periodización.', 'facil', v_modulo_id),
  (v_eval_id, 'RIR 1 a 3 permite entrenar con calidad y menos fatiga.', 'verdadero_falso', 1, 16, 'Verdadero. Es una zona práctica para la mayoría de las series. Repasa el Módulo 6: Programación y periodización.', 'medio', v_modulo_id),
  (v_eval_id, 'Añadir series es la única forma de progresar.', 'verdadero_falso', 1, 17, 'Falso. El volumen es una variable, pero no la única: también se progresa con carga, repeticiones o técnica. Repasa el Módulo 6: Programación y periodización.', 'medio', v_modulo_id),
  (v_eval_id, 'Si el rendimiento sube y la recuperación es buena, se puede mantener o progresar.', 'verdadero_falso', 1, 18, 'Verdadero. Es una señal para continuar con el estímulo. Repasa el Módulo 6: Programación y periodización.', 'medio', v_modulo_id),
  (v_eval_id, 'Si aparece dolor, se debe ignorar hasta terminar el ciclo.', 'verdadero_falso', 1, 19, 'Falso. El dolor exige ajustar la variante y derivar si persiste. Repasa el Módulo 6: Programación y periodización.', 'dificil', v_modulo_id),
  (v_eval_id, 'Un plan que no cabe en la vida real debe simplificarse.', 'verdadero_falso', 1, 20, 'Verdadero. La adherencia es parte del resultado. Repasa el Módulo 6: Programación y periodización.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'Solo el peso corporal y la estatura'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'Objetivo, historial, salud, tiempo, equipo y hábitos'::text, TRUE::boolean, 2::smallint),
    (1::smallint, 'Solo el número de seguidores que tiene en redes sociales'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'Únicamente el ejercicio favorito'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'El ejercicio más fácil'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'El que menos le gusta al alumno'::text, FALSE::boolean, 2::smallint),
    (2::smallint, 'Lo prioritario para el objetivo'::text, TRUE::boolean, 3::smallint),
    (2::smallint, 'El de mayor número de repeticiones'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'Un año completo de preparación y competencia'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'Una sola repetición'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'El descanso entre dos series'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'La estructura de una semana de entrenamiento'::text, TRUE::boolean, 4::smallint),
    (4::smallint, 'Subir repeticiones antes de aumentar la carga'::text, TRUE::boolean, 1::smallint),
    (4::smallint, 'Cambiar de ejercicio cada sesión'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'Entrenar sin registrar nada'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'Aumentar todas las variables a la vez sin registrar nada'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'RIR 8 a 10'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'RIR 1 a 3'::text, TRUE::boolean, 2::smallint),
    (5::smallint, 'RIR 0 siempre'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'RIR 5 a 7 en todos los ejercicios'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'Asignarle cinco sesiones de 90 minutos'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'Indicarle que entrene todos los días'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'Adaptar la frecuencia y la duración a su disponibilidad'::text, TRUE::boolean, 3::smallint),
    (6::smallint, 'Copiar el plan de un atleta profesional sin adaptarlo a su vida'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'Aumentar la carga para fortalecer'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'Ignorar el dolor y continuar'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'Suspender toda actividad física para siempre sin evaluar'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'Ajustar la variante y derivar si el dolor persiste'::text, TRUE::boolean, 4::smallint),
    (8::smallint, 'Descargar'::text, TRUE::boolean, 1::smallint),
    (8::smallint, 'Aumentar el volumen'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'Añadir más ejercicios'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'Entrenar al fallo todos los días'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'Descargar sin revisar nada'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'Aumentar el estímulo de forma controlada'::text, TRUE::boolean, 2::smallint),
    (9::smallint, 'Eliminar la progresión'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'Cambiar de objetivo cada semana sin revisar el plan'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'Aumentar el número de ejercicios'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'Exigir más disciplina sin cambios'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Simplificar el plan'::text, TRUE::boolean, 3::smallint),
    (10::smallint, 'Duplicar la duración de las sesiones'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'Para llenar más hojas'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'Para comparar al alumno con otros del gimnasio'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'Para evitar hablar con el alumno'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'Para saber qué funcionó y dar continuidad'::text, TRUE::boolean, 4::smallint),
    (12::smallint, 'Los cambios grandes y no probados'::text, TRUE::boolean, 1::smallint),
    (12::smallint, 'Mantener la técnica'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'Practicar las poses y las transiciones'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'Cuidar el sueño'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, FALSE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 7: Evaluación y seguimiento
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 7
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 7';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué cubre la evaluación inicial?', 'opcion_multiple', 1, 1, 'La evaluación inicial integra salud, composición, fuerza, movilidad y hábitos. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué método se usa como referencia para la composición corporal?', 'opcion_multiple', 1, 2, 'DEXA es una referencia, aunque no es una verdad absoluta. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué caracteriza a un buen test?', 'opcion_multiple', 1, 3, 'Un buen test es seguro, reproducible y relevante para el objetivo. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué evalúa la dorsiflexión de tobillo contra la pared?', 'opcion_multiple', 1, 4, 'La dorsiflexión de tobillo es un cribado del rango necesario para la sentadilla. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, '¿Cuál es una medida de proceso?', 'opcion_multiple', 1, 5, 'Las medidas de proceso describen lo que se hace; el peso o la grasa son medidas de resultado. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno sube un kilo en un día. ¿Qué interpretación es correcta?', 'opcion_multiple', 1, 6, 'El peso diario varía por hidratación y contenido intestinal; importa la tendencia. Repasa el Módulo 7: Evaluación y seguimiento.', 'medio', v_modulo_id),
  (v_eval_id, 'La bioimpedancia puede variar según la hidratación. ¿Qué conviene hacer?', 'opcion_multiple', 1, 7, 'Para comparar, se estandarizan horario, hidratación y condiciones previas. Repasa el Módulo 7: Evaluación y seguimiento.', 'medio', v_modulo_id),
  (v_eval_id, 'Durante un test de movilidad, el alumno siente dolor. ¿Qué corresponde?', 'opcion_multiple', 1, 8, 'El dolor es una señal para detener; si persiste, se deriva. Repasa el Módulo 7: Evaluación y seguimiento.', 'medio', v_modulo_id),
  (v_eval_id, '¿Cuál es una bandera roja que requiere derivación?', 'opcion_multiple', 1, 9, 'El dolor torácico o el desmayo son señales de alarma que requieren atención profesional. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, '¿Con qué se compara la fuerza de un alumno?', 'opcion_multiple', 1, 10, 'La fuerza se compara con uno mismo para valorar la progresión. Repasa el Módulo 7: Evaluación y seguimiento.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué cuatro datos semanales son suficientes para empezar?', 'opcion_multiple', 1, 11, 'Con peso, adherencia, sueño y rendimiento se puede empezar a ajustar el plan. Repasa el Módulo 7: Evaluación y seguimiento.', 'medio', v_modulo_id),
  (v_eval_id, 'Un alumno pierde peso sin intención. ¿Qué corresponde?', 'opcion_multiple', 1, 12, 'La pérdida de peso no intencional es una bandera roja que requiere derivación. Repasa el Módulo 7: Evaluación y seguimiento.', 'dificil', v_modulo_id),
  (v_eval_id, 'DEXA es una verdad absoluta sobre la composición corporal.', 'verdadero_falso', 1, 13, 'Falso. DEXA es una referencia con supuestos y error. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, 'La tendencia vale más que una medición aislada.', 'verdadero_falso', 1, 14, 'Verdadero. Una sola medición puede variar por muchos factores. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, 'Los tests de movilidad son cribados y no diagnósticos médicos.', 'verdadero_falso', 1, 15, 'Verdadero. Son cribados; no diagnostican. Repasa el Módulo 7: Evaluación y seguimiento.', 'facil', v_modulo_id),
  (v_eval_id, 'La bioimpedancia estima la composición corporal a partir de la resistencia eléctrica.', 'verdadero_falso', 1, 16, 'Verdadero. La bioimpedancia estima la composición a partir de la resistencia al paso de una corriente débil. Repasa el Módulo 7: Evaluación y seguimiento.', 'medio', v_modulo_id),
  (v_eval_id, 'Si el dolor articular aumenta durante un test, se debe continuar para obtener el dato.', 'verdadero_falso', 1, 17, 'Falso. El dolor es una señal para detener y evaluar. Repasa el Módulo 7: Evaluación y seguimiento.', 'medio', v_modulo_id),
  (v_eval_id, 'Las banderas rojas se entrenan con más carga.', 'verdadero_falso', 1, 18, 'Falso. Las banderas rojas se derivan; no se entrenan. Repasa el Módulo 7: Evaluación y seguimiento.', 'dificil', v_modulo_id),
  (v_eval_id, 'El registro semanal debe incluir medidas de proceso y de resultado.', 'verdadero_falso', 1, 19, 'Verdadero. Proceso y resultado se interpretan juntos. Repasa el Módulo 7: Evaluación y seguimiento.', 'medio', v_modulo_id),
  (v_eval_id, 'Un cambio de peso de un día justifica cambiar todo el plan.', 'verdadero_falso', 1, 20, 'Falso. Se decide con tendencias, no con un dato aislado. Repasa el Módulo 7: Evaluación y seguimiento.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'Solo el peso y la estatura'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'Solo las fotos para redes'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'Salud, composición corporal, fuerza, movilidad y hábitos'::text, TRUE::boolean, 3::smallint),
    (1::smallint, 'Únicamente la fuerza máxima en los ejercicios básicos y pesados'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'La báscula de baño'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'La cinta métrica'::text, FALSE::boolean, 2::smallint),
    (2::smallint, 'El número de repeticiones que se hacen en la primera serie'::text, FALSE::boolean, 3::smallint),
    (2::smallint, 'La absorciometría de rayos X de doble energía (DEXA)'::text, TRUE::boolean, 4::smallint),
    (3::smallint, 'Ser seguro, reproducible y relevante'::text, TRUE::boolean, 1::smallint),
    (3::smallint, 'Ser el más difícil posible'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'Durar más de una hora'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'Requerir el máximo peso en todas las series'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'La fuerza del bíceps'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'El rango necesario para la sentadilla'::text, TRUE::boolean, 2::smallint),
    (4::smallint, 'La movilidad del hombro'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'La flexibilidad de la muñeca y del antebrazo'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'El peso corporal'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'La nota de la evaluación final del módulo'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'La adherencia y las horas de sueño'::text, TRUE::boolean, 3::smallint),
    (5::smallint, 'El porcentaje de grasa'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'Debe iniciar un déficit agresivo de inmediato sin esperar'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'Debe suspender el entrenamiento'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'Debe duplicar el cardio'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'Se debe mirar la tendencia, no un dato aislado'::text, TRUE::boolean, 4::smallint),
    (7::smallint, 'Estandarizar las condiciones de la medición'::text, TRUE::boolean, 1::smallint),
    (7::smallint, 'Medir en cualquier momento del día sin control'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'Comparar mediciones de distintas balanzas'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'Ignorar la hidratación por completo'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'Forzar el rango para medir mejor'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'Detener el test y derivar si persiste'::text, TRUE::boolean, 2::smallint),
    (8::smallint, 'Continuar porque el test es obligatorio'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'Aumentar la carga del test'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'Agujetas leves después de entrenar por primera vez'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'Hambre antes del almuerzo'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'Dolor torácico o desmayo durante el esfuerzo'::text, TRUE::boolean, 3::smallint),
    (9::smallint, 'Cansancio después de una serie'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'Con la de un atleta profesional'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'Con la de cualquier persona del gimnasio'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Con el peso corporal de otra persona'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'Con su propia marca anterior'::text, TRUE::boolean, 4::smallint),
    (11::smallint, 'Peso, adherencia, sueño y rendimiento'::text, TRUE::boolean, 1::smallint),
    (11::smallint, 'Color de piel, altura, edad y sexo'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'Número de seguidores, likes, fotos y comentarios'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'Solo el peso'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'Celebrar la pérdida y bajar más la comida'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'Derivar para evaluar la causa'::text, TRUE::boolean, 2::smallint),
    (12::smallint, 'Aumentar el cardio'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'Ignorarlo porque es normal'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, TRUE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 8: Nutrición deportiva
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 8
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 8';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué explica la dirección del cambio de peso?', 'opcion_multiple', 1, 1, 'El balance energético explica si el peso sube, baja o se mantiene. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, '¿Alrededor de qué valor se estabiliza el beneficio de la proteína?', 'opcion_multiple', 1, 2, 'El beneficio de la proteína se estabiliza alrededor de 1,6 g/kg/día, con distribución en varias comidas. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué macronutriente sostiene principalmente el entrenamiento intenso?', 'opcion_multiple', 1, 3, 'Los carbohidratos son el combustible principal del entrenamiento intenso. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, '¿Para qué tiene evidencia sólida la creatina monohidrato?', 'opcion_multiple', 1, 4, 'La creatina monohidrato tiene evidencia para fuerza y masa muscular cuando se combina con entrenamiento. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué dosis habitual de creatina monohidrato se recomienda?', 'opcion_multiple', 1, 5, 'La dosis habitual es de 3 a 5 g al día; no requiere fase de carga obligatoria. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno de 80 kg consume unos 90 g de proteína al día. ¿Qué orientación es razonable?', 'opcion_multiple', 1, 6, 'Para 80 kg, 1,6 g/kg son unos 128 g; un rango de 130 a 160 g es una orientación práctica. Repasa el Módulo 8: Nutrición deportiva.', 'medio', v_modulo_id),
  (v_eval_id, 'Un alumno quiere bajar grasa muy rápido con un déficit agresivo. ¿Qué riesgo principal existe?', 'opcion_multiple', 1, 7, 'Los déficits agresivos aumentan la pérdida de músculo y el riesgo de baja disponibilidad energética. Repasa el Módulo 8: Nutrición deportiva.', 'dificil', v_modulo_id),
  (v_eval_id, 'Si el alumno no cubre la proteína con comida, ¿qué apoyo puede ser útil?', 'opcion_multiple', 1, 8, 'La proteína en polvo es un apoyo práctico cuando la dieta no cubre el total. Repasa el Módulo 8: Nutrición deportiva.', 'medio', v_modulo_id),
  (v_eval_id, '¿Para qué tipo de esfuerzo tiene evidencia la beta-alanina?', 'opcion_multiple', 1, 9, 'La beta-alanina tiene evidencia en esfuerzos intensos de uno a cuatro minutos. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, 'Un producto declara una mezcla propietaria sin dosis por ingrediente. ¿Qué problema presenta?', 'opcion_multiple', 1, 10, 'Sin dosis declaradas no se puede comparar con la evidencia ni evaluar el riesgo. Repasa el Módulo 8: Nutrición deportiva.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Quién debe prescribir una dieta clínica?', 'opcion_multiple', 1, 11, 'La dieta clínica corresponde a nutricionistas o médicos; el entrenador orienta y deriva. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, 'Durante una preparación aparecen mareos y palpitaciones. ¿Qué corresponde?', 'opcion_multiple', 1, 12, 'Los mareos y las palpitaciones son señales de alarma: se detiene y se deriva. Repasa el Módulo 8: Nutrición deportiva.', 'medio', v_modulo_id),
  (v_eval_id, 'Un suplemento puede compensar una dieta insuficiente.', 'verdadero_falso', 1, 13, 'Falso. Un suplemento complementa la dieta, no la reemplaza. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, 'La cafeína tiene evidencia para mejorar el rendimiento en contextos concretos.', 'verdadero_falso', 1, 14, 'Verdadero. La cafeína puede mejorar rendimiento y percepción del esfuerzo. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, 'La proteína solo importa en la comida posterior al entrenamiento.', 'verdadero_falso', 1, 15, 'Falso. Importa el total diario y su reparto, no solo la comida posterior. Repasa el Módulo 8: Nutrición deportiva.', 'facil', v_modulo_id),
  (v_eval_id, 'Un déficit moderado con proteína suficiente ayuda a conservar masa muscular.', 'verdadero_falso', 1, 16, 'Verdadero. El ritmo moderado y la proteína protegen la masa muscular. Repasa el Módulo 8: Nutrición deportiva.', 'medio', v_modulo_id),
  (v_eval_id, 'Las grasas deben bajar a cero para definir el físico.', 'verdadero_falso', 1, 17, 'Falso. Las grasas cumplen funciones y no deben eliminarse de forma sostenida. Repasa el Módulo 8: Nutrición deportiva.', 'dificil', v_modulo_id),
  (v_eval_id, 'La hidratación se evalúa con sed, color de orina y cambios de peso.', 'verdadero_falso', 1, 18, 'Verdadero. Son señales prácticas para orientar la hidratación. Repasa el Módulo 8: Nutrición deportiva.', 'medio', v_modulo_id),
  (v_eval_id, 'Un producto natural siempre es seguro y no interactúa con medicamentos.', 'verdadero_falso', 1, 19, 'Falso. Natural no significa seguro; puede interactuar con medicamentos. Repasa el Módulo 8: Nutrición deportiva.', 'dificil', v_modulo_id),
  (v_eval_id, 'El entrenador no debe prescribir dietas para enfermedades renales.', 'verdadero_falso', 1, 20, 'Verdadero. Eso corresponde a nutricionistas o médicos; el entrenador orienta y deriva. Repasa el Módulo 8: Nutrición deportiva.', 'medio', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'El número de comidas al día'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'El tipo de suplemento'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'La marca de la báscula'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'El balance energético'::text, TRUE::boolean, 4::smallint),
    (2::smallint, '1,6 g por kilogramo al día'::text, TRUE::boolean, 1::smallint),
    (2::smallint, '0,4 g por kilogramo al día'::text, FALSE::boolean, 2::smallint),
    (2::smallint, '5 g por kilogramo al día'::text, FALSE::boolean, 3::smallint),
    (2::smallint, '10 g por kilogramo al día'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'Las grasas saturadas'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'Los carbohidratos'::text, TRUE::boolean, 2::smallint),
    (3::smallint, 'La fibra'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'El alcohol'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'Para curar lesiones'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'Para sustituir el sueño'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'Para fuerza y masa muscular'::text, TRUE::boolean, 3::smallint),
    (4::smallint, 'Para perder grasa sin déficit'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'De 30 a 50 g al día'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'Menos de 0,5 g al día'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'Solo una vez al mes'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'De 3 a 5 g al día'::text, TRUE::boolean, 4::smallint),
    (6::smallint, 'Aumentar hacia 130 a 160 g al día, repartidos en varias comidas'::text, TRUE::boolean, 1::smallint),
    (6::smallint, 'Bajar a 50 g al día'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'Eliminar la proteína de la dieta y usar solo carbohidratos y grasas'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'Tomar 300 g de proteína al día'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'Ganar masa muscular más rápido'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'Perder masa muscular y afectar la disponibilidad energética'::text, TRUE::boolean, 2::smallint),
    (7::smallint, 'Mejorar el sueño automáticamente'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'Eliminar por completo la necesidad de proteína en la dieta diaria'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'Un quemador de grasa'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'Un diurético para bajar de peso rápido antes de competir'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'Proteína en polvo como complemento de la dieta'::text, TRUE::boolean, 3::smallint),
    (8::smallint, 'Solo cafeína'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'Para maratones de varias horas'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'Para fuerza máxima de una repetición y potencia'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'Para mejorar el sueño'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'Para esfuerzos intensos de uno a cuatro minutos'::text, TRUE::boolean, 4::smallint),
    (10::smallint, 'No se puede evaluar la dosis ni la evidencia'::text, TRUE::boolean, 1::smallint),
    (10::smallint, 'Es más seguro por ser secreto'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Siempre contiene más proteína'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'No necesita certificación ni análisis por lote'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'El entrenador personal'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'Un nutricionista o un médico'::text, TRUE::boolean, 2::smallint),
    (11::smallint, 'El vendedor de suplementos'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'Cualquier compañero del gimnasio'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'Aumentar el déficit'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'Cortar el agua por completo durante el día'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'Detener la práctica y derivar'::text, TRUE::boolean, 3::smallint),
    (12::smallint, 'Ignorar los síntomas'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, FALSE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 9: Recuperación y carga
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 9
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 9';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Cuántas horas de sueño se recomiendan para un adulto?', 'opcion_multiple', 1, 1, 'La referencia para adultos es de 7 a 9 horas, con horarios regulares. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué incluye la carga total?', 'opcion_multiple', 1, 2, 'La carga total suma entrenamiento, trabajo, sueño, estrés y vida personal. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué caracteriza a la fatiga normal?', 'opcion_multiple', 1, 3, 'La fatiga normal se recupera en uno o dos días; si persiste, conviene revisar la carga. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué señal sugiere sobrecarga acumulada?', 'opcion_multiple', 1, 4, 'La sobrecarga se detecta por una tendencia de rendimiento, no por una sola sesión. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, 'Ante una caída sostenida del rendimiento, ¿qué ajuste es razonable?', 'opcion_multiple', 1, 5, 'Reducir volumen primero permite recuperar sin perder el estímulo principal. Repasa el Módulo 9: Recuperación y carga.', 'medio', v_modulo_id),
  (v_eval_id, 'Un alumno duerme cinco horas y entrena seis días. ¿Qué priorizar?', 'opcion_multiple', 1, 6, 'Sin sueño suficiente, más entrenamiento aumenta la fatiga. Primero se recupera el descanso. Repasa el Módulo 9: Recuperación y carga.', 'medio', v_modulo_id),
  (v_eval_id, '¿Cuál es una medida de higiene del sueño?', 'opcion_multiple', 1, 7, 'Un horario estable, incluso los fines de semana, mejora la regularidad del sueño. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, '¿Cuál es una bandera roja que obliga a detener el entrenamiento?', 'opcion_multiple', 1, 8, 'El dolor torácico o el desmayo son señales de alarma; se detiene y se deriva. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno aumenta sus viajes y horas de estudio y se siente más cansado. ¿Qué interpretación es correcta?', 'opcion_multiple', 1, 9, 'La carga total incluye la vida personal; un cambio de contexto puede exigir ajustar el entrenamiento. Repasa el Módulo 9: Recuperación y carga.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Cómo se detecta mejor la fatiga acumulada?', 'opcion_multiple', 1, 10, 'La fatiga acumulada se detecta con tendencias, no con una señal aislada. Repasa el Módulo 9: Recuperación y carga.', 'dificil', v_modulo_id),
  (v_eval_id, 'Si las señales de fatiga persisten, ¿qué corresponde?', 'opcion_multiple', 1, 11, 'Cuando las señales persisten, se deriva para evaluar causas que exceden el entrenamiento. Repasa el Módulo 9: Recuperación y carga.', 'medio', v_modulo_id),
  (v_eval_id, '¿Cómo afecta el estrés crónico a la recuperación?', 'opcion_multiple', 1, 12, 'El estrés crónico consume recursos y dificulta la recuperación. Repasa el Módulo 9: Recuperación y carga.', 'dificil', v_modulo_id),
  (v_eval_id, 'La regularidad del sueño importa tanto como la cantidad.', 'verdadero_falso', 1, 13, 'Verdadero. Un horario estable mejora la calidad del descanso. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, 'La cafeína por la tarde no afecta el sueño.', 'verdadero_falso', 1, 14, 'Falso. Su efecto estimulante puede retrasar o fragmentar el sueño. Repasa el Módulo 9: Recuperación y carga.', 'medio', v_modulo_id),
  (v_eval_id, 'La falta de sueño puede afectar el apetito y la composición corporal.', 'verdadero_falso', 1, 15, 'Verdadero. El sueño influye en el apetito, la recuperación y la composición corporal. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, 'La fatiga normal dura semanas sin mejorar.', 'verdadero_falso', 1, 16, 'Falso. La fatiga normal se resuelve en uno o dos días. Repasa el Módulo 9: Recuperación y carga.', 'facil', v_modulo_id),
  (v_eval_id, 'Ante fiebre o una infección activa, se suspende el entrenamiento.', 'verdadero_falso', 1, 17, 'Verdadero. Entrenar con fiebre o infección activa aumenta el riesgo. Repasa el Módulo 9: Recuperación y carga.', 'medio', v_modulo_id),
  (v_eval_id, 'El estrés de la vida personal no cuenta como carga.', 'verdadero_falso', 1, 18, 'Falso. La carga total incluye el trabajo, el sueño y la vida personal. Repasa el Módulo 9: Recuperación y carga.', 'dificil', v_modulo_id),
  (v_eval_id, 'Reducir volumen antes que intensidad es una estrategia razonable ante la fatiga.', 'verdadero_falso', 1, 19, 'Verdadero. Permite recuperar sin eliminar el estímulo principal. Repasa el Módulo 9: Recuperación y carga.', 'medio', v_modulo_id),
  (v_eval_id, 'Si aparece dolor agudo durante el ejercicio, se debe continuar.', 'verdadero_falso', 1, 20, 'Falso. El dolor agudo es una señal para detener y evaluar. Repasa el Módulo 9: Recuperación y carga.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'Entre 7 y 9 horas'::text, TRUE::boolean, 1::smallint),
    (1::smallint, 'Entre 3 y 4 horas'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'Entre 10 y 12 horas'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'Exactamente 6 horas'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'Solo las series y los ejercicios que se hacen en el gimnasio'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'Entrenamiento, trabajo, sueño y vida personal'::text, TRUE::boolean, 2::smallint),
    (2::smallint, 'Solo el peso levantado'::text, FALSE::boolean, 3::smallint),
    (2::smallint, 'Únicamente el cardio'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'Dura semanas sin mejorar'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'Siempre requiere suspender el entrenamiento'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'Se resuelve en uno o dos días'::text, TRUE::boolean, 3::smallint),
    (3::smallint, 'Aparece solo en atletas avanzados'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'Un buen entrenamiento aislado en una sola sesión'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'Un día de hambre'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'Dormir ocho horas'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'Una caída sostenida del rendimiento'::text, TRUE::boolean, 4::smallint),
    (5::smallint, 'Reducir volumen antes que intensidad'::text, TRUE::boolean, 1::smallint),
    (5::smallint, 'Aumentar el volumen al doble'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'Eliminar el sueño para poder entrenar mucho más'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'Cambiar todos los ejercicios'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'Añadir más cardio'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'Mejorar el sueño y programar una descarga'::text, TRUE::boolean, 2::smallint),
    (6::smallint, 'Aumentar el número de series'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'Entrenar al fallo todos los días de la semana'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'Usar pantallas hasta tarde'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'Tomar cafeína antes de dormir'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'Mantener un horario estable'::text, TRUE::boolean, 3::smallint),
    (7::smallint, 'Cambiar la hora de acostarse cada día'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'Agujetas leves'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'Cansancio después de una serie'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'Hambre antes de entrenar'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'Dolor torácico o desmayo'::text, TRUE::boolean, 4::smallint),
    (9::smallint, 'La carga total subió y conviene ajustar el plan'::text, TRUE::boolean, 1::smallint),
    (9::smallint, 'El entrenamiento no tiene relación con el cansancio'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'Debe aumentar el volumen para adaptarse'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'Debe ignorar el contexto'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'Por una sola sesión mala'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'Por tendencias de rendimiento y bienestar'::text, TRUE::boolean, 2::smallint),
    (10::smallint, 'Por el peso de un día'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'Por el número de seguidores que tiene el atleta'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'Aumentar la carga'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'Ignorar las señales y seguir entrenando'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'Derivar a un profesional'::text, TRUE::boolean, 3::smallint),
    (11::smallint, 'Suspender el sueño'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'La mejora siempre'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'No tiene relación con el entrenamiento ni con el descanso'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'Solo afecta a los principiantes'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'La dificulta y puede reducir el rendimiento'::text, TRUE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, TRUE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 10: Suplementación y antidopaje
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 10
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 10';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué es un suplemento dietético?', 'opcion_multiple', 1, 1, 'Un suplemento complementa la dieta; no es un medicamento ni sustituye una alimentación completa. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué suplemento tiene evidencia sólida para fuerza y masa muscular?', 'opcion_multiple', 1, 2, 'La creatina monohidrato es uno de los suplementos con más evidencia. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué significa responsabilidad estricta en antidopaje?', 'opcion_multiple', 1, 3, 'La responsabilidad estricta recae en el atleta, haya intención o no. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, '¿Cada cuánto se actualiza la lista de prohibiciones de la WADA?', 'opcion_multiple', 1, 4, 'La lista se revisa y actualiza cada año. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, 'Un atleta necesita un medicamento prohibido por una condición médica. ¿Qué vía existe?', 'opcion_multiple', 1, 5, 'La autorización de uso terapéutico se gestiona con el médico y la organización. Repasa el Módulo 10: Suplementación y antidopaje.', 'medio', v_modulo_id),
  (v_eval_id, 'Un producto promete resultados en una semana sin cambiar la dieta. ¿Qué actitud es correcta?', 'opcion_multiple', 1, 6, 'Las promesas rápidas sin método son una señal de alerta. Repasa el Módulo 10: Suplementación y antidopaje.', 'medio', v_modulo_id),
  (v_eval_id, 'Una mezcla propietaria no declara la dosis de cada ingrediente. ¿Qué problema genera?', 'opcion_multiple', 1, 7, 'Sin dosis declaradas no se puede comparar el producto con la evidencia. Repasa el Módulo 10: Suplementación y antidopaje.', 'dificil', v_modulo_id),
  (v_eval_id, 'Un patrocinador paga por recomendar un producto sin evidencia. ¿Qué corresponde?', 'opcion_multiple', 1, 8, 'La integridad exige no recomendar sin evidencia y declarar los conflictos. Repasa el Módulo 10: Suplementación y antidopaje.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué certificación reduce el riesgo de contaminación de un suplemento?', 'opcion_multiple', 1, 9, 'La certificación por lote reduce el riesgo, aunque no lo elimina. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno pregunta por sustancias prohibidas para acelerar resultados. ¿Qué hacer?', 'opcion_multiple', 1, 10, 'No se recomiendan sustancias prohibidas; se explica el riesgo y se deriva. Repasa el Módulo 10: Suplementación y antidopaje.', 'medio', v_modulo_id),
  (v_eval_id, '¿La creatina es un esteroide?', 'opcion_multiple', 1, 11, 'La creatina no es un esteroide ni requiere ciclo en personas sanas. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, 'Ante una duda sobre un producto y una competencia próxima, ¿qué es lo prudente?', 'opcion_multiple', 1, 12, 'Ante la duda, se consulta la lista y se evita el producto; la responsabilidad es del atleta. Repasa el Módulo 10: Suplementación y antidopaje.', 'dificil', v_modulo_id),
  (v_eval_id, 'La apariencia física demuestra que no se usaron sustancias prohibidas.', 'verdadero_falso', 1, 13, 'Falso. La apariencia no acredita el cumplimiento antidopaje. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, 'La lista de prohibiciones puede aplicarse también fuera de competición.', 'verdadero_falso', 1, 14, 'Verdadero. Muchas sustancias y métodos están prohibidos en y fuera de competencia. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, 'La creatina requiere ciclos en personas sanas.', 'verdadero_falso', 1, 15, 'Falso. No requiere ciclarse en personas sanas. Repasa el Módulo 10: Suplementación y antidopaje.', 'facil', v_modulo_id),
  (v_eval_id, 'La certificación por lote elimina todo riesgo de contaminación.', 'verdadero_falso', 1, 16, 'Falso. Reduce el riesgo, pero no lo elimina. Repasa el Módulo 10: Suplementación y antidopaje.', 'dificil', v_modulo_id),
  (v_eval_id, 'Los protocolos de agua y sodio requieren supervisión profesional.', 'verdadero_falso', 1, 17, 'Verdadero. Pueden ser peligrosos y requieren supervisión profesional. Repasa el Módulo 10: Suplementación y antidopaje.', 'dificil', v_modulo_id),
  (v_eval_id, 'El atleta debe verificar la lista de prohibiciones antes de usar un suplemento.', 'verdadero_falso', 1, 18, 'Verdadero. La responsabilidad estricta obliga a verificar la lista vigente. Repasa el Módulo 10: Suplementación y antidopaje.', 'medio', v_modulo_id),
  (v_eval_id, 'Si un producto no declara la dosis, no se puede evaluar.', 'verdadero_falso', 1, 19, 'Verdadero. Sin dosis no hay comparación posible con la evidencia. Repasa el Módulo 10: Suplementación y antidopaje.', 'medio', v_modulo_id),
  (v_eval_id, 'Un positivo solo afecta al atleta, no al entrenador ni a la organización.', 'verdadero_falso', 1, 20, 'Falso. Un positivo daña al atleta, al entrenador y a la organización. Repasa el Módulo 10: Suplementación y antidopaje.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'Un medicamento que cura enfermedades'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'Un producto que se consume además de la dieta'::text, TRUE::boolean, 2::smallint),
    (1::smallint, 'Un alimento que sustituye todas las comidas del día'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'Un esteroide de uso libre'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'El quemador de grasa'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'La mezcla propietaria'::text, FALSE::boolean, 2::smallint),
    (2::smallint, 'La creatina monohidrato'::text, TRUE::boolean, 3::smallint),
    (2::smallint, 'El aminoácido aislado sin dosis'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'El entrenador responde por todo'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'La organización decide qué sustancias se permiten'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'El médico asume la sanción'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'El atleta responde por lo que consume'::text, TRUE::boolean, 4::smallint),
    (4::smallint, 'Cada año'::text, TRUE::boolean, 1::smallint),
    (4::smallint, 'Cada diez años'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'Solo cuando hay Juegos Olímpicos'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'Nunca'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'Usarlo sin avisar'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'Solicitar una autorización de uso terapéutico'::text, TRUE::boolean, 2::smallint),
    (5::smallint, 'Cambiar de federación'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'Ocultarlo durante el control antidopaje de la competencia'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'Comprarlo y probarlo durante una semana'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'Recomendarlo a todos'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'Descartarlo por promesa sin respaldo'::text, TRUE::boolean, 3::smallint),
    (6::smallint, 'Aumentar la dosis'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'Es más segura por ser una fórmula secreta de la marca'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'Siempre tiene más proteína'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'No necesita certificación'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'No se puede evaluar la dosis ni la evidencia'::text, TRUE::boolean, 4::smallint),
    (8::smallint, 'Declinar y declarar el conflicto de interés'::text, TRUE::boolean, 1::smallint),
    (8::smallint, 'Recomendarlo por el pago'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'Ocultar el patrocinio'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'Recomendarlo solo a los principiantes del gimnasio'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'El color del envase'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'Un análisis por lote de una entidad reconocida'::text, TRUE::boolean, 2::smallint),
    (9::smallint, 'El precio más alto'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'La cantidad de seguidores que tiene la marca en redes'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'Indicarle una dosis'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'Conseguirle el producto por su cuenta'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Explicar el riesgo y derivar'::text, TRUE::boolean, 3::smallint),
    (10::smallint, 'Ignorar la pregunta'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'Sí, es un esteroide anabólico'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'Sí, pero solo en dosis altas'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'No, pero requiere un ciclo obligatorio de carga y descarga'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'No, es un compuesto presente en la dieta y en el músculo'::text, TRUE::boolean, 4::smallint),
    (12::smallint, 'Consultar la lista vigente y no usarlo si hay duda'::text, TRUE::boolean, 1::smallint),
    (12::smallint, 'Usarlo y luego revisar la lista de prohibiciones vigente'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'Confiar en el vendedor'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'Duplicar la dosis'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, TRUE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 11: Posing y competencia
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 11
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 11';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿De qué depende la lista de poses obligatorias?', 'opcion_multiple', 1, 1, 'La lista y el orden de las poses dependen de la categoría y del reglamento. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué se debe revisar antes de inscribirse en una competencia?', 'opcion_multiple', 1, 2, 'La convocatoria define categoría, requisitos, elegibilidad, fechas y vestimenta. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué observa el juez en tarima?', 'opcion_multiple', 1, 3, 'Los criterios incluyen muscularidad, proporción, simetría, condición y presentación. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, '¿Desde dónde se construye una pose?', 'opcion_multiple', 1, 4, 'La base de la pose son los pies y la pelvis; sin base, la línea se rompe. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué es una buena transición?', 'opcion_multiple', 1, 5, 'La transición busca llegar a la siguiente pose sin perder la línea ni el control. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, 'Una alumna pierde la línea al girar entre dos poses. ¿Qué conviene corregir?', 'opcion_multiple', 1, 6, 'Los errores de transición suelen estar en el pie de giro, la pelvis y los hombros. Repasa el Módulo 11: Posing y competencia.', 'medio', v_modulo_id),
  (v_eval_id, 'Un atleta quiere competir en 12 semanas y está a 10 kg de su peso objetivo. ¿Qué opción es más razonable?', 'opcion_multiple', 1, 7, 'Un plazo demasiado corto obliga a un ritmo agresivo; es mejor ajustar el calendario. Repasa el Módulo 11: Posing y competencia.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué fase busca reducir grasa y conservar masa muscular?', 'opcion_multiple', 1, 8, 'La fase de preparación busca reducir grasa con déficit moderado y conservar músculo. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué actitud es prudente durante la peak week?', 'opcion_multiple', 1, 9, 'La peak week no tiene un protocolo universal; nada nuevo se estrena esa semana. Repasa el Módulo 11: Posing y competencia.', 'medio', v_modulo_id),
  (v_eval_id, 'Un atleta planea cortar el agua sin supervisión. ¿Qué riesgo principal existe?', 'opcion_multiple', 1, 10, 'La manipulación extrema de agua y sodio puede causar deshidratación, calambres y arritmias. Repasa el Módulo 11: Posing y competencia.', 'dificil', v_modulo_id),
  (v_eval_id, '¿Qué se debe ensayar con el tiempo real de competencia?', 'opcion_multiple', 1, 11, 'La rutina se ensaya con la duración y el orden de la competencia para entrenar la resistencia específica. Repasa el Módulo 11: Posing y competencia.', 'medio', v_modulo_id),
  (v_eval_id, '¿Cuál es un error frecuente al posar?', 'opcion_multiple', 1, 12, 'Los hombros elevados y el cuello tenso rompen la línea y ocultan el físico. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, 'Las categorías son universales y no cambian entre federaciones.', 'verdadero_falso', 1, 13, 'Falso. Las categorías dependen de la federación y del evento. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, 'El reglamento vigente es la única fuente válida para la categoría.', 'verdadero_falso', 1, 14, 'Verdadero. La convocatoria y el reglamento vigente definen los requisitos. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, 'La pose crea músculo.', 'verdadero_falso', 1, 15, 'Falso. La pose muestra el músculo; no lo crea. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, 'La tensión excesiva puede ocultar la línea en lugar de mostrarla.', 'verdadero_falso', 1, 16, 'Verdadero. Tensar de más suele perder alineación y presencia. Repasa el Módulo 11: Posing y competencia.', 'medio', v_modulo_id),
  (v_eval_id, 'La peak week tiene un protocolo único que funciona para todos.', 'verdadero_falso', 1, 17, 'Falso. No hay un protocolo universal y la evidencia es limitada. Repasa el Módulo 11: Posing y competencia.', 'facil', v_modulo_id),
  (v_eval_id, 'Manipular agua y sodio puede ser peligroso.', 'verdadero_falso', 1, 18, 'Verdadero. Puede causar deshidratación, calambres y alteraciones cardíacas. Repasa el Módulo 11: Posing y competencia.', 'medio', v_modulo_id),
  (v_eval_id, 'Nada nuevo se estrena la semana de la competencia.', 'verdadero_falso', 1, 19, 'Verdadero. Lo que no se probó antes no se estrena en tarima. Repasa el Módulo 11: Posing y competencia.', 'dificil', v_modulo_id),
  (v_eval_id, 'Si aparecen mareos o palpitaciones, se debe continuar la rutina.', 'verdadero_falso', 1, 20, 'Falso. Son señales para detener y consultar. Repasa el Módulo 11: Posing y competencia.', 'dificil', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'Del número de seguidores que tiene el atleta'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'De la marca de la ropa'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'De la categoría y del reglamento vigente'::text, TRUE::boolean, 3::smallint),
    (1::smallint, 'Del peso de la barra'::text, FALSE::boolean, 4::smallint),
    (2::smallint, 'Solo el precio de la inscripción y el color del traje'::text, FALSE::boolean, 1::smallint),
    (2::smallint, 'Solo el número de trofeos'::text, FALSE::boolean, 2::smallint),
    (2::smallint, 'Solo el color del traje'::text, FALSE::boolean, 3::smallint),
    (2::smallint, 'Categoría, edad, elegibilidad, fechas y vestimenta'::text, TRUE::boolean, 4::smallint),
    (3::smallint, 'Muscularidad, proporción, simetría, condición y presentación'::text, TRUE::boolean, 1::smallint),
    (3::smallint, 'Solo el peso corporal'::text, FALSE::boolean, 2::smallint),
    (3::smallint, 'Solo la altura'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'Solo la cantidad de seguidores que el atleta tiene en redes sociales'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'Desde los hombros y la cabeza'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'Desde los pies y la pelvis'::text, TRUE::boolean, 2::smallint),
    (4::smallint, 'Desde las manos'::text, FALSE::boolean, 3::smallint),
    (4::smallint, 'Desde la respiración'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'Moverse lo más rápido posible entre cada pose sin control'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'Cambiar de pose sin mirar'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'Llegar a la siguiente pose con la base ya preparada'::text, TRUE::boolean, 3::smallint),
    (5::smallint, 'Girar sobre las rodillas'::text, FALSE::boolean, 4::smallint),
    (6::smallint, 'El color del traje de competencia y del calzado'::text, FALSE::boolean, 1::smallint),
    (6::smallint, 'El número de repeticiones'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'La marca de la música'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'El pie de giro y la posición de los hombros'::text, TRUE::boolean, 4::smallint),
    (7::smallint, 'Elegir un evento posterior'::text, TRUE::boolean, 1::smallint),
    (7::smallint, 'Forzar un déficit extremo'::text, FALSE::boolean, 2::smallint),
    (7::smallint, 'Cortar el agua desde ya'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'Competir sin practicar poses'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'La fase de base'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'La fase de preparación'::text, TRUE::boolean, 2::smallint),
    (8::smallint, 'La peak week'::text, FALSE::boolean, 3::smallint),
    (8::smallint, 'La fase de descarga y recuperación'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'Probar un protocolo nuevo de agua y sodio la misma semana'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'Cortar el agua sin supervisión'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'Evitar cambios no probados y mantener la hidratación'::text, TRUE::boolean, 3::smallint),
    (9::smallint, 'Aumentar el volumen de entrenamiento'::text, FALSE::boolean, 4::smallint),
    (10::smallint, 'Mayor masa muscular garantizada en muy pocos días'::text, FALSE::boolean, 1::smallint),
    (10::smallint, 'Mejor recuperación'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Menor riesgo de calambres'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'Deshidratación y alteraciones del ritmo cardíaco'::text, TRUE::boolean, 4::smallint),
    (11::smallint, 'La rutina y las transiciones'::text, TRUE::boolean, 1::smallint),
    (11::smallint, 'Solo el calentamiento y los estiramientos'::text, FALSE::boolean, 2::smallint),
    (11::smallint, 'Solo la dieta'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'Solo el maquillaje'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'Mantener la respiración'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'Elevar los hombros y tensar el cuello'::text, TRUE::boolean, 2::smallint),
    (12::smallint, 'Colocar la pelvis neutra'::text, FALSE::boolean, 3::smallint),
    (12::smallint, 'Practicar frente al espejo todos los días'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, TRUE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;

-- Módulo 12: Ética y gestión profesional
DO $$
DECLARE
  v_eval_id uuid;
  v_modulo_id uuid;
  v_descripcion text;
  v_total integer;
  v_mc integer;
  v_vf integer;
BEGIN
  SELECT e.id, e.modulo_id, e.descripcion
    INTO v_eval_id, v_modulo_id, v_descripcion
  FROM evaluaciones e
  JOIN modulos m ON m.id = e.modulo_id
  JOIN cursos c ON c.id = e.curso_id
  WHERE c.codigo = 'CERT-ENT-2026' AND m.orden = 12
  ORDER BY e.created_at
  LIMIT 1;

  IF v_eval_id IS NULL THEN
    RAISE NOTICE 'No se encontró la evaluación del módulo 12';
    RETURN;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE tipo = 'opcion_multiple'),
         count(*) FILTER (WHERE tipo = 'verdadero_falso')
    INTO v_total, v_mc, v_vf
  FROM preguntas WHERE evaluacion_id = v_eval_id;

  IF v_descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.'
     AND v_total = 20 AND v_mc = 12 AND v_vf = 8 THEN
    RETURN;
  END IF;

  DELETE FROM preguntas WHERE evaluacion_id = v_eval_id;

  UPDATE evaluaciones
     SET descripcion = '20 preguntas de opción múltiple y verdadero/falso con retroalimentación por respuesta.',
         tiempo_limite_minutos = 30,
         mostrar_respuestas_despues = TRUE
   WHERE id = v_eval_id;

  INSERT INTO preguntas (evaluacion_id, enunciado, tipo, puntaje, orden, explicacion, dificultad, modulo_id)
  VALUES
  (v_eval_id, '¿Qué es la escucha activa?', 'opcion_multiple', 1, 1, 'La escucha activa parafrasea, pregunta y verifica para evitar malentendidos. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué produce una pregunta abierta?', 'opcion_multiple', 1, 2, 'Las preguntas abiertas exploran y producen información más útil. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué es el consentimiento informado?', 'opcion_multiple', 1, 3, 'El consentimiento informado explica qué se hará, para qué, los riesgos y el derecho a retirarse. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué hacer con los datos de salud del alumno?', 'opcion_multiple', 1, 4, 'Los datos de salud son sensibles y deben protegerse. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, '¿Qué hacer cuando un caso supera la formación del entrenador?', 'opcion_multiple', 1, 5, 'Derivar es una respuesta ética y profesional. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, 'Un alumno pide un plan para una lesión diagnosticada. ¿Qué corresponde?', 'opcion_multiple', 1, 6, 'El entrenador puede adaptar el entrenamiento dentro de las indicaciones médicas, no tratar la lesión. Repasa el Módulo 12: Ética y gestión profesional.', 'medio', v_modulo_id),
  (v_eval_id, 'Un patrocinador influye en una recomendación del entrenador. ¿Qué hacer?', 'opcion_multiple', 1, 7, 'Los conflictos de interés se declaran para proteger la objetividad. Repasa el Módulo 12: Ética y gestión profesional.', 'medio', v_modulo_id),
  (v_eval_id, '¿Qué debe incluir un presupuesto de servicio?', 'opcion_multiple', 1, 8, 'Un presupuesto claro incluye alcance, sesiones, precio, pago y cancelación. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, 'Un entrenador pierde el historial de dos alumnos. ¿Qué medida corrige el problema?', 'opcion_multiple', 1, 9, 'Un registro consistente, privado y con copia de seguridad protege la continuidad del servicio. Repasa el Módulo 12: Ética y gestión profesional.', 'medio', v_modulo_id),
  (v_eval_id, '¿Cómo se evalúa la formación continua?', 'opcion_multiple', 1, 10, 'La formación se mide por su efecto en la práctica y en las decisiones. Repasa el Módulo 12: Ética y gestión profesional.', 'dificil', v_modulo_id),
  (v_eval_id, 'Un alumno habla de angustia intensa y atracones. ¿Qué corresponde?', 'opcion_multiple', 1, 11, 'El entrenador escucha y deriva; no diagnostica ni trata trastornos alimentarios. Repasa el Módulo 12: Ética y gestión profesional.', 'medio', v_modulo_id),
  (v_eval_id, '¿Qué límite profesional debe respetar el entrenador?', 'opcion_multiple', 1, 12, 'El entrenador actúa dentro de su formación y deriva cuando el caso lo supera. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, 'La confidencialidad permite compartir datos del alumno en redes sociales.', 'verdadero_falso', 1, 13, 'Falso. Los datos del alumno son privados y no se comparten sin autorización. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, 'El consentimiento informado se firma una vez y se olvida.', 'verdadero_falso', 1, 14, 'Falso. Es una conversación documentada y revisable. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, 'Derivar es una respuesta ética, no una derrota.', 'verdadero_falso', 1, 15, 'Verdadero. Derivar protege al alumno y respeta los límites profesionales. Repasa el Módulo 12: Ética y gestión profesional.', 'facil', v_modulo_id),
  (v_eval_id, 'Un conflicto de interés debe declararse.', 'verdadero_falso', 1, 16, 'Verdadero. La transparencia protege la confianza. Repasa el Módulo 12: Ética y gestión profesional.', 'medio', v_modulo_id),
  (v_eval_id, 'El contrato debe aclarar lo que no incluye el servicio.', 'verdadero_falso', 1, 17, 'Verdadero. Esa claridad protege a ambas partes. Repasa el Módulo 12: Ética y gestión profesional.', 'medio', v_modulo_id),
  (v_eval_id, 'La formación continua se mide por horas acumuladas.', 'verdadero_falso', 1, 18, 'Falso. Se mide por las decisiones que cambia en la práctica. Repasa el Módulo 12: Ética y gestión profesional.', 'dificil', v_modulo_id),
  (v_eval_id, 'El código de conducta se escribe antes del conflicto.', 'verdadero_falso', 1, 19, 'Verdadero. Tener criterios previos ayuda a decidir bajo presión. Repasa el Módulo 12: Ética y gestión profesional.', 'dificil', v_modulo_id),
  (v_eval_id, 'El entrenador puede interpretar estudios médicos y diagnosticar.', 'verdadero_falso', 1, 20, 'Falso. Eso excede su formación; debe derivar. Repasa el Módulo 12: Ética y gestión profesional.', 'medio', v_modulo_id);

  INSERT INTO opciones_respuesta (pregunta_id, texto, es_correcta, orden)
  SELECT q.id, v.texto, v.es_correcta, v.op_orden
  FROM (VALUES
    (1::smallint, 'Esperar el turno para hablar'::text, FALSE::boolean, 1::smallint),
    (1::smallint, 'Dar consejos sin preguntar'::text, FALSE::boolean, 2::smallint),
    (1::smallint, 'Cambiar de tema cuando hay un silencio incómodo'::text, FALSE::boolean, 3::smallint),
    (1::smallint, 'Parafrasear y verificar lo que el alumno dijo'::text, TRUE::boolean, 4::smallint),
    (2::smallint, 'Más información que una pregunta cerrada'::text, TRUE::boolean, 1::smallint),
    (2::smallint, 'Una respuesta de sí o no'::text, FALSE::boolean, 2::smallint),
    (2::smallint, 'Menos detalles'::text, FALSE::boolean, 3::smallint),
    (2::smallint, 'El final de la conversación y del turno de palabra'::text, FALSE::boolean, 4::smallint),
    (3::smallint, 'Un formulario que se firma una vez, se archiva y se olvida del todo para siempre'::text, FALSE::boolean, 1::smallint),
    (3::smallint, 'Una conversación documentada sobre el servicio, los riesgos y el alcance'::text, TRUE::boolean, 2::smallint),
    (3::smallint, 'Una autorización para compartir datos'::text, FALSE::boolean, 3::smallint),
    (3::smallint, 'Un contrato de resultados garantizados'::text, FALSE::boolean, 4::smallint),
    (4::smallint, 'Publicarlos en redes'::text, FALSE::boolean, 1::smallint),
    (4::smallint, 'Compartirlos con otros clientes del gimnasio sin permiso'::text, FALSE::boolean, 2::smallint),
    (4::smallint, 'Protegerlos y no compartirlos sin autorización'::text, TRUE::boolean, 3::smallint),
    (4::smallint, 'Dejarlos en un grupo abierto'::text, FALSE::boolean, 4::smallint),
    (5::smallint, 'Improvisar un tratamiento'::text, FALSE::boolean, 1::smallint),
    (5::smallint, 'Ocultar la limitación'::text, FALSE::boolean, 2::smallint),
    (5::smallint, 'Prometer una solución'::text, FALSE::boolean, 3::smallint),
    (5::smallint, 'Derivar a un profesional'::text, TRUE::boolean, 4::smallint),
    (6::smallint, 'Adaptar el entrenamiento dentro de lo que autorice el médico y derivar'::text, TRUE::boolean, 1::smallint),
    (6::smallint, 'Tratar la lesión con ejercicios'::text, FALSE::boolean, 2::smallint),
    (6::smallint, 'Ignorar la lesión y entrenar igual que siempre sin consultar al médico'::text, FALSE::boolean, 3::smallint),
    (6::smallint, 'Prescribir medicamentos'::text, FALSE::boolean, 4::smallint),
    (7::smallint, 'Ocultar el patrocinio'::text, FALSE::boolean, 1::smallint),
    (7::smallint, 'Declarar el conflicto de interés'::text, TRUE::boolean, 2::smallint),
    (7::smallint, 'Recomendar solo por el pago del patrocinador'::text, FALSE::boolean, 3::smallint),
    (7::smallint, 'Eliminar la transparencia'::text, FALSE::boolean, 4::smallint),
    (8::smallint, 'Solo el precio'::text, FALSE::boolean, 1::smallint),
    (8::smallint, 'Solo el número de seguidores que tiene el entrenador en redes'::text, FALSE::boolean, 2::smallint),
    (8::smallint, 'Servicio, sesiones, precio, forma de pago y cancelación'::text, TRUE::boolean, 3::smallint),
    (8::smallint, 'Solo el nombre del gimnasio'::text, FALSE::boolean, 4::smallint),
    (9::smallint, 'Guardar todo en el móvil sin contraseña ni copia de seguridad'::text, FALSE::boolean, 1::smallint),
    (9::smallint, 'Compartir los datos en un grupo'::text, FALSE::boolean, 2::smallint),
    (9::smallint, 'No registrar nada'::text, FALSE::boolean, 3::smallint),
    (9::smallint, 'Registro con acceso limitado y copia de seguridad'::text, TRUE::boolean, 4::smallint),
    (10::smallint, 'Por las decisiones que cambió, no por los certificados acumulados'::text, TRUE::boolean, 1::smallint),
    (10::smallint, 'Por la cantidad de diplomas y certificados que cuelgan de la pared'::text, FALSE::boolean, 2::smallint),
    (10::smallint, 'Por el número de cursos vistos'::text, FALSE::boolean, 3::smallint),
    (10::smallint, 'Por las horas sentado en clase'::text, FALSE::boolean, 4::smallint),
    (11::smallint, 'Darle una dieta más estricta y menos calorías'::text, FALSE::boolean, 1::smallint),
    (11::smallint, 'Escuchar y derivar a un profesional'::text, TRUE::boolean, 2::smallint),
    (11::smallint, 'Ignorar el tema'::text, FALSE::boolean, 3::smallint),
    (11::smallint, 'Aumentar el cardio'::text, FALSE::boolean, 4::smallint),
    (12::smallint, 'No registrar entrenamientos'::text, FALSE::boolean, 1::smallint),
    (12::smallint, 'No hablar con el alumno'::text, FALSE::boolean, 2::smallint),
    (12::smallint, 'No diagnosticar ni prescribir dietas clínicas'::text, TRUE::boolean, 3::smallint),
    (12::smallint, 'No derivar a otros profesionales cuando hace falta'::text, FALSE::boolean, 4::smallint),
    (13::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (13::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (14::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (14::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (15::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (15::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (16::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (16::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (17::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (17::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (18::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (18::smallint, 'Falso'::text, TRUE::boolean, 2::smallint),
    (19::smallint, 'Verdadero'::text, TRUE::boolean, 1::smallint),
    (19::smallint, 'Falso'::text, FALSE::boolean, 2::smallint),
    (20::smallint, 'Verdadero'::text, FALSE::boolean, 1::smallint),
    (20::smallint, 'Falso'::text, TRUE::boolean, 2::smallint)
  ) AS v(q_orden, texto, es_correcta, op_orden)
  JOIN preguntas q
    ON q.evaluacion_id = v_eval_id AND q.orden = v.q_orden;
END $$;
