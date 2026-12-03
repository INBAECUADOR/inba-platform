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
