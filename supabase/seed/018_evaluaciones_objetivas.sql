-- ============================================================
-- 018 - EVALUACIONES OBJETIVAS (20 PREGUNTAS POR MÓDULO)
-- ============================================================
-- Reemplaza las preguntas abiertas por 20 preguntas objetivas:
-- 12 de opción múltiple y 8 de verdadero/falso por evaluación.
-- Todas valen 1 punto y se califican automáticamente (nota = % aciertos).
--
-- Es idempotente: si una evaluación ya tiene 20 preguntas y todas son
-- objetivas, no la modifica ni borra respuestas de intentos existentes.
-- ============================================================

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
