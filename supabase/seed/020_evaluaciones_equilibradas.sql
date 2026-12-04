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
