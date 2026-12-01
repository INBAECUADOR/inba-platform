-- ============================================
-- CONTENIDO PROFUNDO DE LECCIONES
-- ============================================
-- Reemplaza el contenido de las lecciones que solo tenían un párrafo.
-- Idempotente: se puede ejecutar varias veces.
-- No modifica preguntas, intentos ni datos de estudiantes.

-- MÓDULO 2: grupos musculares
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Antes de elegir ejercicios conviene saber qué músculo produce cada movimiento. Este bloque resume los grupos que más se entrenan en el gimnasio y su función principal.

Pecho (pectoral mayor y menor):
- Función: aducir y rotar internamente el brazo; empujar hacia delante.
- Ejercicios: press de banca, press inclinado, aperturas y fondos.
- Clave: el ángulo del banco cambia el énfasis; el inclinado carga más la porción clavicular.

Espalda:
- Dorsal ancho: extiende, aduce y rota el brazo (dominadas, jalón, remo).
- Trapecio: eleva y retrae la escápula (remo, encogimientos, face pull).
- Romboides: retraen la escápula y estabilizan el hombro.
- Erectores de la columna: extienden y estabilizan la columna (peso muerto, hipersextensiones).
- Clave: pensar en llevar el codo hacia el bolsillo trasero mejora la retracción escapular.

Hombros (deltoides):
- Anterior: flexión del hombro (press militar, elevaciones frontales).
- Medio: abducción del brazo (elevaciones laterales).
- Posterior: extensión y rotación externa (pájaros, face pull).
- Manguito rotador: estabiliza la articulación; se entrena con rotaciones y cargas moderadas.

Cómo estudiar esta lección:
1. Palpa el músculo y ejecuta el movimiento sin carga para identificar su función.
2. Relaciona cada ejercicio con la función y el plano de movimiento, no con el nombre.
3. Explica en voz alta qué músculo trabaja, en qué plano se mueve y qué articulación participa.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Relacionar cada grupo muscular con su función principal',
    'Elegir ejercicios por función y no por costumbre',
    'Explicar el papel estabilizador del manguito rotador'
  ])
)
WHERE l.titulo = 'Principales grupos musculares - Pecho, espalda, hombros'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 2
  );

-- MÓDULO 4: sentadilla
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Objetivo: entrenar principalmente cuádriceps, glúteos y aductores, con el core y la espalda estabilizando la carga.

Colocación:
- Barra sobre la porción alta de la espalda (trapecio), nunca sobre el cuello.
- Manos algo más anchas que los hombros y muñecas alineadas.
- Pies a la anchura de los hombros o algo más, punteras ligeramente hacia fuera.
- Mirada al frente, pecho alto y abdomen con presión (respiración diafragmática).

Ejecución:
1. Desbloquea la barra y da un paso atrás, o usa los soportes de seguridad.
2. Inicia el descenso llevando la cadera atrás y abajo, con las rodillas siguiendo la dirección de los pies.
3. Baja hasta donde mantengas la columna neutra y los talones apoyados; para la mayoría, muslos paralelos o algo por debajo.
4. Sube empujando el suelo con todo el pie y manteniendo el torso firme.

Señales de buena técnica:
- Rodillas alineadas con el segundo dedo del pie, sin colapsar hacia dentro.
- Cadera y pecho suben al mismo tiempo.
- Talones y dedos permanecen en contacto con el suelo.

Errores frecuentes y corrección:
- Rodillas hacia dentro: activa el glúteo medio y reduce la carga hasta corregirlo.
- La cadera sube antes que el pecho: suele indicar falta de fuerza de cuádriceps o exceso de peso.
- Los talones se levantan: mejora la movilidad de tobillo o usa calzado con elevación.
- Se redondea la zona lumbar al bajar: limita la profundidad al rango que controlas.

Seguridad:
- Usa barras de seguridad o un compañero cuando la carga sea alta.
- Si aparece dolor de rodilla o lumbar persistente, detén el ejercicio y valora con un profesional sanitario.

Progresión:
- Domina el patrón con peso corporal y barra vacía; después sube 2,5 a 5 kg cuando completes el rango con técnica estable.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Ejecutar la sentadilla con columna neutra y rodillas alineadas',
    'Detectar y corregir los tres errores técnicos más frecuentes',
    'Progresar la carga sin sacrificar el rango de movimiento'
  ])
)
WHERE l.titulo = 'Técnica: Sentadilla'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 4
  );

-- MÓDULO 4: peso muerto rumano
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Objetivo: entrenar isquiosurales y glúteos con un patrón de bisagra de cadera, manteniendo la espalda neutra.

Colocación:
- Barra a la altura de la cadera, agarre al ancho de los hombros.
- Pies a la anchura de la cadera, rodillas ligeramente flexionadas y fijas.
- Escápulas retraídas, abdomen con presión y mirada al frente o algo baja.

Ejecución:
1. Empuja la cadera hacia atrás mientras la barra baja pegada a los muslos.
2. Detén el descenso cuando sientas estiramiento en los isquiosurales o cuando la espalda empiece a redondearse.
3. Vuelve de pie extendiendo la cadera, sin hiperextender la zona lumbar.

Señales de buena técnica:
- La barra se mantiene en contacto con las piernas.
- Las rodillas casi no cambian de ángulo: el movimiento es de cadera.
- El peso se reparte entre talones y planta, sin perder el equilibrio.

Errores frecuentes y corrección:
- Convertirlo en una sentadilla: reduce la flexión de rodilla y lleva la cadera más atrás.
- Redondear la espalda: disminuye la carga y mejora la movilidad de isquiosurales.
- Alejar la barra del cuerpo: mantén la barra rozando el muslo para reducir el torque lumbar.
- Hiperextender al subir: termina el movimiento con glúteos contraídos y costillas abajo.

Seguridad:
- Empieza con barra vacía o mancuernas y prioriza el control excéntrico.
- Si hay dolor lumbar o una hernia diagnosticada, consulta antes de cargar.

Progresión:
- Aumenta la carga cuando puedas completar 8 a 10 repeticiones con la espalda neutra y sin perder el contacto de la barra.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Diferenciar la bisagra de cadera de la sentadilla',
    'Mantener la barra próxima al cuerpo durante todo el recorrido',
    'Identificar el límite de rango sin redondear la espalda'
  ])
)
WHERE l.titulo = 'Técnica: Peso muerto rumano'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 4
  );

-- MÓDULO 4: press de banca
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Objetivo: entrenar pectoral, deltoides anterior y tríceps con una base estable y un recorrido seguro.

Colocación:
- Ojos bajo la barra, glúteos y espalda alta apoyados en el banco.
- Pies firmes en el suelo y rodillas a unos 90 grados.
- Escápulas retraídas y deprimidas (hombros "guardados" atrás y abajo).
- Agarre algo más ancho que los hombros; muñecas rectas sobre el codo.

Ejecución:
1. Retira la barra con ayuda o con cuidado y colócala sobre la línea del pecho.
2. Baja la barra con control hasta tocar la parte media del pecho, con los codos a unos 45 a 60 grados del torso.
3. Empuja hasta extender los codos sin bloquear de golpe y sin perder las escápulas.

Señales de buena técnica:
- Los hombros no se adelantan ni se elevan al empujar.
- La barra sube en línea recta sobre el pecho.
- Los pies siguen en el suelo y los glúteos no se despegan del banco.

Errores frecuentes y corrección:
- Codos abiertos a 90 grados: aumenta el riesgo de hombro; ciérralos ligeramente.
- Rebote en el pecho: baja con control y haz una pausa breve.
- Hombros adelantados: refuerza la retracción escapular y reduce la carga.
- Arco excesivo: mantén cinco puntos de apoyo y consulta si hay dolor lumbar.

Seguridad:
- Usa un compañero o soportes cuando entrenes cerca del fallo.
- No uses pinzas sin un compañero; ante la duda, deja que la barra ruede o pide ayuda.

Progresión:
- Sube la carga cuando completes 6 a 10 repeticiones con escápulas estables y sin dolor de hombro.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Colocar escápulas y pies para una base estable',
    'Mantener una trayectoria segura de la barra',
    'Reconocer cuándo detener la serie por pérdida de técnica'
  ])
)
WHERE l.titulo = 'Técnica: Press de banca'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 4
  );

-- MÓDULO 4: remo y jalón
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Objetivo: entrenar la espalda con dos patrones complementarios: tirar horizontal (remo) y tirar vertical (jalón y dominadas).

Remo con barra o mancuerna:
- Torso inclinado, columna neutra y abdomen con presión.
- Lleva el codo hacia la cadera, no la mano hacia el hombro.
- Evita balancear el tronco para completar la repetición.

Jalón y dominadas:
- Agarre algo más ancho que los hombros.
- Inicia deprimiendo la escápula y después flexiona los codos.
- Baja el peso con control hasta extender los brazos sin perder el control del hombro.

Señales de buena técnica:
- El movimiento nace de la escápula y termina en el codo.
- El torso permanece estable; no hay tirones de cadera.
- Sientes trabajo en dorsal y no solo en bíceps.

Errores frecuentes y corrección:
- Encoger los hombros hacia las orejas: deprime la escápula antes de tirar.
- Balanceo del tronco en el remo: reduce la carga y apoya el pecho si es necesario.
- Rango parcial en el jalón: controla la fase excéntrica hasta la extensión.
- Usar solo los brazos: piensa en llevar el codo atrás y abajo.

Progresión:
- Alterna remo horizontal y vertical en la semana; sube la carga cuando controles 8 a 12 repeticiones sin balanceo.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Ejecutar remo y jalón con inicio escapular',
    'Evitar el balanceo y el uso exclusivo de brazos',
    'Combinar patrones horizontales y verticales en el programa'
  ])
)
WHERE l.titulo = 'Técnica: Remo y Jalón'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 4
  );

-- MÓDULO 6: progresión sin fallo
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Entrenar cerca del fallo no es lo mismo que entrenar al fallo en cada serie. La evidencia actual muestra que dejar una o dos repeticiones en reserva (RIR) produce una hipertrofia similar con menos fatiga acumulada.

Qué significan RIR y RPE:
- RIR (repeticiones en reserva): cuántas repeticiones más podrías hacer con buena técnica.
- RPE (esfuerzo percibido): escala de 1 a 10; RPE 8 equivale a unas 2 repeticiones en reserva.

Cómo progresar sin llegar al fallo:
1. Elige un rango de repeticiones (por ejemplo, 6 a 10).
2. Cuando completes el límite superior en todas las series con RIR 2, sube la carga un 2,5 a 5 %.
3. Vuelve al límite inferior del rango y repite el ciclo.
4. Registra carga, repeticiones y RIR para tomar decisiones con datos.

Cuándo sí acercarse al fallo:
- En la última serie de un ejercicio aislado y seguro (máquinas, poleas).
- Con supervisión y en ejercicios donde perder una repetición no implique riesgo.

Cuándo evitarlo:
- Press de banca, sentadilla y peso muerto con cargas altas sin soportes.
- Atletas con poco sueño, mucho estrés o en semanas de alta carga.
- Personas que inician: primero técnica y adherencia.

Error frecuente: confundir "entrenar duro" con "fallar siempre". La fatiga excesiva reduce la calidad de las series siguientes y puede aumentar el riesgo de lesión.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Explicar RIR y RPE con ejemplos',
    'Aplicar una progresión doble sin llegar al fallo',
    'Decidir cuándo acercarse al fallo y cuándo no'
  ])
)
WHERE l.titulo = 'Progresión sin fallo obligatorio'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 6
  );

-- MÓDULO 7: tests de movilidad y fuerza
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Una evaluación útil es la que puedes repetir en las mismas condiciones y comparar en el tiempo. Estos tests son sencillos, seguros y no requieren equipamiento especial.

Movilidad:
- Sentadilla profunda con brazos al frente: observa talones, rodillas y columna.
- Test de Thomas: valora el acortamiento de flexores de cadera.
- Movilidad de tobillo en pared: distancia del dedo gordo a la pared con la rodilla tocando.
- Movilidad de hombro (manos a la espalda): distancia entre manos y simetría.

Fuerza y control:
- Sentadilla a cajón o prueba de levantarse de la silla en 30 segundos.
- Plancha frontal: tiempo con cadera neutra, sin arquear la lumbar.
- Prensa manual (dinamómetro) si se dispone; si no, dominadas o flexiones máximas.
- Test de carga progresiva en el ejercicio principal: repeticiones con un peso submáximo.

Cómo registrar:
1. Anota fecha, hora, calzado y calentamiento.
2. Repite el mismo protocolo cada 4 a 6 semanas.
3. Compara la tendencia, no una sola medición.
4. Usa los resultados para decidir, no para etiquetar al atleta.

Límites:
- Un test no diagnostica. Si hay dolor, asimetría marcada o antecedentes de lesión, deriva a fisioterapia o medicina deportiva.
- La fuerza medida en un test no siempre se traslada al gesto deportivo; interprétala junto con el rendimiento y la técnica.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Aplicar tests de movilidad y fuerza reproducibles',
    'Registrar y comparar resultados en el tiempo',
    'Reconocer los límites de la evaluación y derivar cuando corresponda'
  ])
)
WHERE l.titulo = 'Tests de movilidad y fuerza'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 7
  );

-- MÓDULO 10: qué es un suplemento
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Un suplemento dietético es un producto que se ingiere para complementar la dieta; no es un medicamento ni reemplaza los alimentos. En Ecuador y en la mayoría de países su regulación es menos estricta que la de los fármacos, por lo que la calidad depende en gran medida del fabricante.

Qué puede hacer y qué no:
- Puede cubrir un déficit concreto (por ejemplo, vitamina D en personas con déficit documentado).
- No compensa una alimentación desordenada ni sustituye el entrenamiento.
- No existe un suplemento que "queme grasa" o "construya músculo" por sí solo.

Categorías habituales:
- Con evidencia razonable en contextos específicos: creatina monohidrato, cafeína, proteína en polvo, beta-alanina.
- De uso clínico y bajo supervisión: hierro, vitamina D, omega-3 en indicaciones concretas.
- Sin evidencia suficiente o con riesgo: mezclas "prohormonas", estimulantes no declarados, productos milagro.

Riesgos reales:
- Contaminación con sustancias prohibidas por la WADA.
- Dosis no declaradas y etiquetas incompletas.
- Interacciones con medicamentos o condiciones de salud.

Regla práctica para el entrenador:
1. No recomiendes suplementos como primera opción.
2. Si se plantea usar uno, verifica el sello Informed Sport, NSF Certified for Sport o Cologne List.
3. Consulta la Lista de Prohibiciones vigente y deriva al nutricionista o médico.
4. Documenta la recomendación y los límites de tu rol.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Definir qué es un suplemento y qué no es',
    'Distinguir categorías por nivel de evidencia',
    'Aplicar criterios de seguridad y antidopaje antes de recomendar'
  ])
)
WHERE l.titulo = 'Qué es un suplemento y sus límites'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 10
  );

-- MÓDULO 11: categorías y reglamento
UPDATE lecciones l
SET contenido_json = jsonb_build_object(
  'contenido', $c$Cada categoría tiene un estándar distinto y el entrenador debe conocerlo antes de planificar una preparación.

Qué revisar en el reglamento:
- Categorías y divisiones disponibles en la temporada.
- Criterios de elegibilidad (edad, nacionalidad, afiliación, categoría debutante o novato).
- Poses obligatorias y orden de comparación.
- Criterios de juzgamiento y su ponderación.
- Pesaje, talla y control de sustancias.

Criterios de juzgamiento habituales:
- Muscularidad: desarrollo muscular global.
- Proporción y simetría: equilibrio entre grupos y lados.
- Condición física: definición y ausencia de retención.
- Presentación: poses, transiciones, expresión y confianza.

Cómo usar el reglamento en la práctica:
1. Elige la categoría con el reglamento en la mano, no por intuición.
2. Compara el físico actual con los criterios y define prioridades realistas.
3. Planifica el pico de forma con antelación (12 a 24 semanas según el caso).
4. Revisa las poses con un juez o entrenador con experiencia.

Advertencia profesional:
- No prometas resultados ni posiciones. El resultado depende del jurado, del nivel de la categoría y de factores que no controlas.
- Prioriza la salud: una preparación agresiva puede afectar el rendimiento, el sueño y el sistema hormonal.$c$,
  'objetivos', to_jsonb(ARRAY[
    'Leer el reglamento y ubicar los requisitos de cada categoría',
    'Relacionar los criterios de juzgamiento con la preparación',
    'Planificar sin prometer resultados deportivos'
  ])
)
WHERE l.titulo = 'Evaluación de categorías y reglamento'
  AND l.tema_id IN (
    SELECT t.id FROM temas t JOIN modulos m ON m.id = t.modulo_id WHERE m.orden = 11
  );
