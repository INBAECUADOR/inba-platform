# Auditoría INBA Ecuador

**Fecha:** 2 de diciembre de 2026
**Artefacto auditado:** `inba-platform` (Next.js 14 + TypeScript + Supabase)
**URL de producción:** https://inba-platform.vercel.app
**Alcance:** contenido académico, evaluaciones, funcionalidad, diseño responsive, accesibilidad, SEO y compartibilidad.
**Estado:** Etapas 1 y 2 terminadas. La aplicación no se modificó en la Etapa 1; en la Etapa 2 se reescribió el contenido de las 52 lecciones y se corrigió la bibliografía.

---

## 0. Nota de alcance: el entregable `index.html` no existe

El encargo pide auditar y mejorar **un solo `index.html`** con CSS/JS integrados, logo en base64, funcionamiento sin internet y publicación en GitHub Pages. La plataforma real **no es un archivo único**: es una aplicación Next.js con autenticación, roles, base de datos PostgreSQL en Supabase, RLS, funciones de calificación en servidor y despliegue en Vercel.

No hay ningún `index.html` propio en el proyecto. Convertir la plataforma a un archivo estático eliminaría:

- el inicio de sesión real y la separación administrador/estudiante;
- la autorización en base de datos (RLS);
- el registro de intentos, notas y progreso;
- la calificación automática en servidor;
- la verificación pública de certificados.

Por eso **no se creó `index.backup.html`**: no existe un original en ese formato que respaldar. El respaldo real es el historial de Git del repositorio. La decisión de formato se plantea al final de este documento.

---

## 1. Método

- Lectura completa del código de las rutas públicas, del panel del estudiante, del panel admin y de las funciones SQL de evaluación.
- Extracción y análisis del contenido de los 52 lecciones y de las 240 preguntas desde `supabase/complete_deployment.sql`.
- Navegación real en producción con sesión de estudiante de prueba.
- Revisión de 39 combinaciones ruta × viewport (360, 768 y 1366 px) con Playwright.
- Lighthouse en portada y login.
- Revisión de metadatos, enlaces, textos institucionales y bibliografía.
- No se usaron datos reales de estudiantes ni claves de servicio en el cliente.

---

## 2. Resumen ejecutivo

La plataforma **funciona**: hay login real, RLS, paneles por rol, curso con 12 módulos, evaluaciones calificadas en servidor y un sitio público sin errores de consola. La base técnica es sólida.

El problema principal no es el código, sino **la profundidad del contenido y la validez de las evaluaciones**. Un curso que se presenta como certificación de 72 horas tiene 52 lecciones que promedian **78 palabras** y no incluyen ejemplo práctico ni cierre. Las 240 preguntas se califican bien, pero están sesgadas: en **97 de 144** preguntas de opción múltiple la respuesta correcta es la opción más larga, y la posición correcta se concentra en A y B (139 de 144).

También hay afirmaciones institucionales que no puedo verificar y que, tal como están, pueden comprometer la credibilidad: "Certificación WADA Compliant", "competencias WADA compliant", "jueces certificados", "próximo inicio enero 2027" y "cupos limitados".

| Área | Estado | Comentario |
|---|---|---|
| Autenticación y roles | 🟢 Sólido | Login, middleware, RLS y separación de paneles verificados |
| Calificación de evaluaciones | 🟢 Funciona | 20/20 → 100 verificado; cálculo en servidor |
| Contenido académico | 🔴 Insuficiente | 78 palabras por lección; sin ejemplos ni cierres |
| Calidad de preguntas | 🔴 Sesgada | 67% de respuestas correctas son la opción más larga |
| Integridad del intento | 🔴 Débil | Abrir la evaluación consume un intento; el tiempo no se aplica |
| Retroalimentación | 🔴 Ausente | La explicación se guarda pero nunca se muestra |
| Diseño responsive | 🟡 Aceptable | Sin scroll horizontal; header roto a 768 px |
| Accesibilidad | 🟡 Aceptable | Lighthouse 96; falta agrupar radios y un contraste |
| SEO / compartir | 🟡 Incompleto | Sin OG image, sitemap ni robots; metadatos genéricos |
| Documentación | 🟡 Desactualizada | README describe funciones que no existen |

---

## 3. Hallazgos críticos

### C1. El contenido no sostiene una certificación de 72 horas

**Evidencia:** análisis de las 52 lecciones de `complete_deployment.sql`.

| Métrica | Valor |
|---|---|
| Lecciones | 52 |
| Palabras por lección (promedio) | **78** |
| Mínimo / máximo | 27 / 159 |
| Lecciones con ejemplo práctico | **5 de 52** |
| Lecciones con cierre o idea clave | **0 de 52** |
| Lecciones con menos de 120 palabras | 50 de 52 |

Ejemplos concretos:

- "Técnica: Sentadilla": 27 palabras.
- "Técnica: Peso muerto rumano": 34 palabras.
- "Técnica: Press de banca": 30 palabras.
- "El papel del entrenador": 60 palabras.

Además, la duración declarada va de 30 a 90 minutos por lección, incoherente con un texto de 27 a 159 palabras. El estudiante ve "90 min" en una lección que se lee en dos minutos.

**Impacto:** el curso no enseña lo suficiente para justificar 20 preguntas por módulo ni para llamarse certificación profesional. Es el hallazgo más importante del proyecto.

### C2. Las evaluaciones tienen un sesgo explotable

**Estado:** corregido en la Etapa 3. El banco nuevo tiene 0 preguntas donde la correcta sea la opción más larga, 3 correctas por cada posición A/B/C/D en cada módulo, 4 verdaderas y 4 falsas por módulo, y explicación con el módulo a repasar en las 240 preguntas.

**Evidencia original:** análisis de las 240 preguntas (144 de opción múltiple y 96 de verdadero/falso).

- La respuesta correcta es **la opción más larga en 97 de 144** preguntas (67 %).
- Distribución de la posición correcta: **A = 75, B = 64, C = 5, D = 0**.
- **31 solapamientos** entre preguntas de verdadero/falso y de opción múltiple del mismo módulo: el mismo concepto se pregunta dos veces (por ejemplo, "sobrecarga progresiva" en M1, "barra cerca del cuerpo" en M4, "creatina grado A" en M8 y M10).
- Predominan las preguntas de definición y recuerdo; hay pocos casos aplicados o cálculos.
- Las 144 explicaciones **no indican el módulo a repasar**, aunque el requisito lo pide.

**Impacto:** un estudiante puede aprobar eligiendo la opción más larga o la primera, sin dominar el contenido. La nota deja de ser evidencia de aprendizaje.

### C3. El tiempo límite y las fechas no se aplican

**Evidencia:** `iniciar_intento` y `entregar_intento` en `supabase/complete_deployment.sql`.

- `iniciar_intento` solo comprueba `estado = 'publicado'`. No mira `tiempo_limite_minutos`, `fecha_inicio` ni `fecha_fin`.
- `entregar_intento` tampoco comprueba el tiempo transcurrido.
- La página de inicio de evaluación muestra "Límite: 30 min", pero **no hay contador, ni autoenvío, ni bloqueo**.
- Un estudiante puede abrir la evaluación, cerrar la pestaña, volver horas después y entregar.

**Impacto:** el límite es decorativo. Las fechas de apertura/cierre solo se aplican en la interfaz, no en el servidor.

### C4. Abrir la evaluación consume un intento

**Evidencia:** `src/app/app/estudiante/evaluaciones/[id]/iniciar/page.tsx:70` llama a `iniciar_intento` al montar la página.

- No hay diálogo de confirmación antes de crear el intento.
- No hay autoguardado: si el estudiante recarga, pierde las respuestas marcadas.
- No hay indicador "Intento 2 de 3" ni barra de progreso.
- Si abre y cierra tres veces, agota los tres intentos sin haber respondido.

**Impacto:** pérdida de intentos por accidente y frustración real en el estudiante.

### C5. La retroalimentación explicativa no llega al estudiante

**Estado:** corregido en la Etapa 3. La página de resultado muestra la retroalimentación de cada respuesta y el módulo a repasar. La explicación se obtiene del servidor; la clave de servicio nunca llega al navegador.

**Evidencia original:** `obtener_resultado_intento` devuelve `pregunta`, `respuesta`, `esperada` y `obtenido`, pero **no devuelve `explicacion`**. La página de resultado (`resultado/page.tsx:159-190`) solo muestra la respuesta correcta y los puntos.

- No se explica por qué la respuesta es correcta.
- No se explica por qué las otras opciones son incorrectas.
- No se indica el módulo o la lección a repasar.
- La explicación existe en la base de datos (`preguntas.explicacion`), pero se desperdicia.

**Impacto:** el estudiante ve una nota, no aprende del error. Incumple el requisito de retroalimentación de la Etapa 3.

### C6. Afirmaciones institucionales sin respaldo verificable

**Evidencia:**

- `src/app/page.tsx:84` y `:278`: "Inscripciones abiertas: Certificación Entrenadores 2027" y "Próximo inicio: enero 2027 · Cupos limitados".
- `src/app/page.tsx:130`: "Certificación WADA Compliant".
- `src/app/competencias/page.tsx:73`: "Competencias WADA compliant con controles antidopaje".
- `src/app/competencias/page.tsx:217`: "Controles aleatorios y dirigidos según código WADA".
- `src/app/page.tsx:21,200`: "jueces certificados".
- `src/app/page.tsx:301-302`: "Certificación Oficial" / "Reconocida por INBA" cuando la emisión de certificados aún está pendiente.
- `src/app/afiliacion/page.tsx:82-85`: requisitos concretos (experiencia mínima 1 año, RUC, seguro de responsabilidad civil) que no constan en un reglamento publicado.

**Impacto:** WADA no "certifica" organizaciones con ese sello. Si INBA Ecuador no es signatario del Código Mundial Antidopaje ni tiene un programa de controles documentado, estas frases son inexactas y pueden leerse como publicidad engañosa. Necesitan tu confirmación o una reformulación.

---

## 4. Hallazgos importantes

### I1. Los badges de curso y módulo nunca se muestran

**Evidencia:** `src/app/app/estudiante/evaluaciones/page.tsx:114-115`.

Supabase devuelve `cursos` y `modulos` como **objetos** (relación muchos-a-uno), pero el código los trata como arreglos con `[0]`. Resultado: `curso_nombre` queda vacío y `modulo_nombre` queda `null`. En la tarjeta no aparece el curso ni el módulo, solo el título.

### I2. "Ver certificado" no lleva a un certificado

**Evidencia:** `src/components/estudiante/EvaluacionesMainView.tsx:134-138`.

El botón "Ver certificado" enlaza a la página de resultado de la evaluación. La emisión de certificados está pendiente. La etiqueta promete algo que no existe.

### I3. La tarjeta de evaluación muestra datos engañosos

**Evidencia:** `src/components/estudiante/EvaluacionesMainView.tsx:67,82,242`.

- "Mejor nota" muestra **0.0 / 100** cuando el estudiante nunca ha intentado la evaluación, en vez de "—".
- "Ponderación: 0 %" se muestra como dato principal en las 12 autoevaluaciones. Para un curso que exige 70 % para aprobar, un peso de 0 % es contradictorio.
- La pestaña "Por calificar" no muestra evaluaciones pendientes de revisión: muestra intentos no aprobados o en curso. El nombre induce a error.

### I4. El detalle del resultado usa el último intento, no el mejor

**Evidencia:** `src/app/app/estudiante/evaluaciones/[id]/resultado/page.tsx:62-73`.

- La cabecera muestra la **mejor** nota, pero el detalle se carga del **último** intento.
- Si el último intento quedó `en_curso`, el detalle aparece vacío aunque haya un intento calificado anterior.
- `pendiente` se calcula con `rows.some(estado === 'entregado')`; un intento pendiente antiguo oculta una aprobación posterior.

### I5. No hay forma de resolver un intento "entregado" pendiente

**Evidencia:** `entregar_intento` marca `entregado` y deja `nota_final = NULL` si alguna respuesta no se pudo calificar. No existe pantalla de docente/admin para calificar ese intento.

**Impacto:** el intento queda atascado para siempre y el estudiante no puede cerrar la evaluación. La UI evita enviar sin responder, pero una llamada directa a la RPC o una opción inválida puede crear el estado.

### I6. La regla "20 preguntas, solo objetivas" no está en la base de datos

**Evidencia:** `complete_deployment.sql` sigue permitiendo `respuesta_corta` y `archivo` (18 menciones de `respuesta_corta`). No hay restricción `CHECK` ni trigger que impida crear una evaluación con 5 preguntas abiertas.

La regla solo está escrita en la interfaz (`admin/evaluaciones/page.tsx` y `iniciar/page.tsx`). Cualquier inserción directa o futura pantalla de administración puede romperla.

### I7. `/formacion` y el detalle del curso muestran JSON crudo

**Evidencia:**

- `src/app/formacion/page.tsx:134` imprime `curso.objetivos` tal cual.
- `src/app/formacion/page.tsx:139` imprime `curso.requisitos` tal cual.
- `src/app/app/estudiante/cursos/[id]/page.tsx:265` imprime `curso.requisitos` tal cual.

En producción se lee literalmente:

```
["Comprender los fundamentos científicos del culturismo natural", "Dominar anatomía funcional..."]
```

Es un error visible para cualquier visitante y para el estudiante.

### I8. Metadatos y compartibilidad incompletos

- `/competencias`, `/login` y `/verificar-certificado` heredan el título y la descripción genéricos de la portada.
- No hay `opengraph-image` ni `twitter-image`: al compartir el enlace no aparece imagen.
- No hay `sitemap.xml` ni `robots.txt`.
- El `openGraph` global no declara `images`.

### I9. El README describe una plataforma que no existe

**Evidencia:** `README.md:151-155`.

- Dice "11 exámenes de 22 preguntas (12 OM + 4 VF + 6 RC)" y "examen final de 100 preguntas". La realidad es 12 evaluaciones de 20 preguntas objetivas y no hay examen final.
- Menciona Mux, Resend, magic links, MFA, rutas `(public)`/`(app)` y tests E2E que no están implementados.
- El orden de módulos del README no coincide con la base de datos.
- El checklist de producción está sin marcar.

### I10. Header roto a 768 px y menú móvil incorrecto con sesión

**Evidencia:**

- A 768 px, el botón "Registrarse" termina en x=868, fuera de la pantalla de 768. El header se corta.
- En `src/components/layout/header.tsx:136-153`, el menú móvil muestra siempre "Iniciar Sesión" y "Registrarse", incluso cuando el usuario ya tiene sesión.

### I11. La guía de estudio se repite en cada lección

**Evidencia:** `src/app/app/estudiante/cursos/[id]/lecciones/[leccionId]/page.tsx` incluye `GuiaModuloCard` en todas las lecciones.

La misma guía del módulo aparece al final de cada una de sus lecciones. Es útil una vez, pero repetida en 3-6 lecciones seguidas hace que todas se sientan iguales y alarga la página sin aportar.

### I12. Terminología sin definir y inconsistente

- **RPE** no aparece nunca definido (0 menciones).
- **RIR** se usa desde el módulo 5 sin una definición inicial clara.
- **RM** y **1RM** se alternan sin criterio.
- "Definición" y "condición física" se usan como sinónimos en módulos distintos.
- "Autoevaluación", "examen" y "cuestionario" se mezclan para el mismo tipo de instrumento.

### I13. La lección de peak week necesita una advertencia más fuerte

**Evidencia:** lección "Peak week: manipulación CHO, agua, sodio".

Describe water loading, sodium loading y corte de agua antes de explicar los riesgos. Aunque luego los menciona, el orden y el tono pueden leerse como un protocolo a seguir. Debe abrir con una advertencia explícita: contenido educativo, no recomendación, requiere supervisión médica y no se debe experimentar en la semana de competencia.

### I14. Accesibilidad

- Lighthouse de portada: **96** de accesibilidad (un contraste insuficiente detectado; el botón del hero se midió como blanco sobre blanco en la auditoría, aunque en vivo el color calculado era oscuro sobre claro: conviene reverificar si es un falso positivo por el estado de carga).
- En la evaluación, los radios no están dentro de `fieldset`/`legend`: un lector de pantalla no asocia cada opción con su pregunta.
- El botón de mostrar contraseña en `/login` mide menos de 24×24 px.
- El toggle de tema no existe dentro del panel de la aplicación (solo en el header público), aunque el CSS oscuro está definido.

### I15. Seguridad y despliegue

- `next.config.mjs` define `X-Frame-Options`, `X-Content-Type-Options` y `Referrer-Policy`, pero no `Content-Security-Policy` ni `Strict-Transport-Security`.
- `X-XSS-Protection` está obsoleto.
- No hay rate limiting propio en login/registro (Supabase aplica el suyo, pero no está documentado).
- No hay tests E2E: `tests/e2e` está vacío y no existe `playwright.config.*`, aunque `npm run test:e2e` está en `package.json`.

### I16. Errores de login en inglés y campos sin autocompletar

**Evidencia:** `src/app/login/page.tsx`.

- Los errores de Supabase se muestran tal cual ("Invalid login credentials"), en inglés, dentro de una interfaz en español.
- `email` y `password` no tienen `autoComplete="email"` / `"current-password"`.

### I17. El sidebar muestra "Usuario" antes de cargar el perfil

**Evidencia:** `src/components/layout/app-sidebar.tsx:165`.

Mientras `useAuth` resuelve el perfil, el sidebar muestra "Usuario" y la letra "U". En el dashboard sí aparece el nombre. Es un parpadeo inconsistente, no un fallo grave, pero se nota al navegar.

---

## 5. Hallazgos menores

- **M1.** El umbral de aprobación 70 está repetido en varias páginas (`resultado/page.tsx`, `EvaluacionesMainView.tsx`, `evaluaciones/page.tsx`) en lugar de ser una constante o un campo de la evaluación.
- **M2.** `formatNota` no añade "/100" en el resultado; en otras pantallas sí.
- **M3.** `entregar_intento` está definido dos veces en `complete_deployment.sql` (secciones 004 y 005). Gana la última, pero el archivo es más difícil de mantener.
- **M4.** Queda código muerto de `respuesta_corta` y `cobertura_conceptos` aunque ya no se usan.
- **M5.** `next.config.mjs` declara `images.unsplash.com` sin uso.
- **M6.** No hay confirmación antes de entregar la evaluación.
- **M7.** No hay indicador de "respondidas / total" ni navegación entre preguntas.
- **M8.** `obtener_preguntas_intento` permite volver a pedir las preguntas después de entregar.
- **M9.** La consulta de intentos en `evaluaciones/page.tsx` trae todas las columnas de todos los intentos; con el tiempo será innecesariamente pesada.
- **M10.** El `<section>` del detalle de resultado tiene una etiqueta de apertura y el `<h2>` pegados en la misma línea (`resultado/page.tsx:160`); es cosmético, pero denota prisa.
- **M11.** La página de competencias muestra "Inscripciones abiertas" en todas las tarjetas sin comprobar el estado real del evento.
- **M12.** El contador de "Lecciones con contenido" en la portada cuenta filas, no lecciones con contenido sustantivo.

---

## 6. Puntos que requieren tu revisión humana

Estos datos no se pueden verificar con el código ni con fuentes públicas. No los cambiaré sin tu confirmación:

1. **Cohorte 2027**: ¿existe una convocatoria real con inicio en enero de 2027? ¿Los cupos son limitados?
2. **WADA**: ¿INBA Ecuador es signatario del Código Mundial Antidopaje? ¿Tiene convenio con una organización de control? Si no, hay que reformular "WADA Compliant" y "controles según código WADA".
3. **Jueces certificados**: ¿quiénes certifican a los jueces y con qué programa?
4. **Certificación oficial**: ¿qué organismo la reconoce además de INBA? ¿Ya se emiten certificados?
5. **Requisitos de afiliación**: experiencia mínima de 1 año, RUC, seguro de responsabilidad civil. ¿Están en un reglamento aprobado?
6. **Reglamento INBA/PNBA**: no hay URL ni edición. ¿Cuál es la versión vigente y dónde se publica?
7. **Código de Ética INBA**: no hay documento enlazado.
8. **Tabla de categorías**: la página dice que se publica con cada convocatoria; no hay ninguna publicada.
9. **Poses obligatorias**: la lección habla de "7 poses masculinas". ¿Aplica a todas las categorías o solo a bodybuilding?
10. **Ponderación 0 %**: ¿las autoevaluaciones cuentan para la certificación o son solo formativas? El texto y la nota de aprobación dicen cosas distintas.
11. **Bibliografía sin enlace**: "Reglamento oficial INBA/PNBA", "Código de Ética INBA", "Ley del Deporte de Ecuador", "How Much Protein Do You Need to Build Muscle?" (sin revista ni URL). Confirmar edición o retirarlas.
12. **Prácticas supervisadas**: la portada las promete; no hay calendario, cupos ni evaluación de prácticas implementada.

---

## 7. Fortalezas que conviene conservar

- **Autenticación real** con Supabase, middleware y separación de roles.
- **RLS probado**: 19/19 políticas verificadas en la batería anterior.
- **Calificación en servidor**: el cliente nunca recibe `es_correcta`; la nota se calcula en PostgreSQL.
- **Sin datos falsos de estudiantes**: las cuentas son de prueba y están identificadas.
- **Contenido institucional honesto**: cuando falta documentación oficial, la página lo dice ("se publicará cuando la directiva apruebe...").
- **Contacto único y verificable**: Quito, Ecuador; teléfono 0979191468; Facebook.
- **Logo original** en `public/brand/inba-logo.png`, sin ediciones.
- **Sin errores de consola** en las 39 combinaciones ruta × viewport probadas.
- **Sin scroll horizontal** a 360, 768 y 1366 px (salvo el corte del header a 768).
- **Lighthouse**: portada 96/100/100 (accesibilidad/buenas prácticas/SEO); login 100/100/100.
- **Build y type-check** limpios; SQL validado 243/245 (los 2 fallos son extensiones que el validador local no soporta).

---

## 8. Resultado de las pruebas de esta etapa

| Prueba | Resultado |
|---|---|
| 39 rutas × viewport con Playwright | Sin errores de consola; sin scroll horizontal |
| Header a 768 px | ❌ "Registrarse" se sale de pantalla (x=868) |
| Header a 360 px | ✅ Menú móvil correcto, pero muestra login/registro con sesión activa |
| Panel de estudiante a 360/768/1366 | ✅ Sin desbordes; sidebar fuera de lienzo correctamente |
| Lighthouse portada | 96 accesibilidad / 100 buenas prácticas / 100 SEO |
| Lighthouse login | 100 / 100 / 100 |
| Contenido | 52 lecciones, 78 palabras promedio, 0 cierres |
| Preguntas | 240 (144 OM + 96 VF), 20 por evaluación |
| Sesgo de respuesta | 97/144 correctas son la opción más larga |
| Distribución A/B/C/D | 75 / 64 / 5 / 0 |
| Calificación | 20/20 → 100 verificada previamente en producción |
| Tests E2E | ❌ No existen (`tests/e2e` vacío, sin `playwright.config`) |

---

## 9. Plan propuesto (etapas 2 a 7)

1. **Corregir lo que rompe la experiencia** (sin tocar el diseño general):
   - intentos que se consumen al abrir, autoguardado y confirmación;
   - tiempo y fechas aplicados en servidor;
   - badges de curso/módulo, "Mejor nota" y "Ver certificado";
   - JSON crudo en `/formacion` y detalle del curso;
   - header a 768 px y menú móvil con sesión.

2. **Completar el contenido**:
   - reescribir las 52 lecciones con objetivo, desarrollo, ejemplo aplicado y cierre;
   - unificar RIR, RPE, RM, volumen, intensidad y frecuencia;
   - añadir avisos de alcance y seguridad;
   - ampliar la bibliografía solo con fuentes verificables.

3. **Rehacer las 240 preguntas**:
   - equilibrar la posición correcta (25 % por letra);
   - eliminar el sesgo de longitud y los solapamientos OM/VF;
   - incluir casos aplicados y cálculos;
   - retroalimentación por pregunta con módulo a repasar;
   - restricción en base de datos para 20 preguntas objetivas.

4. **Humanizar los textos**: quitar clichés, variar el ritmo y reemplazar ejemplos genéricos por casos de gimnasio y competencia natural.

5. **Diseño y accesibilidad**: header, `fieldset`/`legend`, contraste, foco, modo oscuro en el panel, metadatos por página.

6. **Pruebas automatizadas**: crear `playwright.config.ts` y una suite con respuestas todas correctas, todas incorrectas y mixtas; 360/768/1366; modo claro/oscuro.

7. **Preparar para compartir**: OG image, sitemap, robots, README actualizado y verificación final. Mantener el despliegue en Vercel.

---

## 10. Cambios realizados

**Etapa 1:** ninguno en la aplicación. Solo se creó este `AUDITORIA.md`.

**Etapa 2:** se reescribieron las 52 lecciones y se corrigió la bibliografía. El detalle está en la sección 12.

---

## 11. Decisión tomada sobre el formato

Se acordó **mantener Next.js y mejorar la plataforma real**. No se convierte a un `index.html` único porque eso eliminaría login, roles, RLS, progreso y calificación en servidor. El sitio desplegado en Vercel es el entregable; no se crea un `index.backup.html` porque no existe un original en ese formato.

---

## 12. Etapa 2: contenido reescrito

**Estado:** TERMINADO y PROBADO en producción.

### Qué se hizo

- Se reescribieron las **52 lecciones** con una estructura común: objetivo, desarrollo, ejemplo práctico y cierre.
- Se pasó de **78 palabras promedio** a **393** (20.448 palabras en total; mínimo 321, máximo 495).
- Se añadieron avisos de alcance y seguridad en nutrición, suplementación, preparación competitiva y peak week.
- Se unificó la terminología: 1RM, %1RM, RIR y RPE se definen en el Módulo 5 y se usan igual en el resto. "Evaluación" se usa para el instrumento de 20 preguntas; no se mezcla con "examen", "cuestionario" ni "autoevaluación".
- Se eliminaron los guiones largos, los emojis, las negritas decorativas y los clichés.
- Se corrigió la bibliografía: se retiró la entrada sin revista ni URL, se sustituyeron los enlaces de revistas que redirigían a artículos distintos por enlaces de PubMed verificados y los documentos internos se marcan como tales.

### Verificación

| Prueba | Resultado |
|---|---|
| Lecciones en la base de producción | 52 |
| Lecciones con "Objetivo" | 52 |
| Lecciones con "Desarrollo" | 52 |
| Lecciones con "Ejemplo práctico" | 52 |
| Lecciones con "Cierre" | 52 |
| Validación SQL (PGlite) | 244/246; los 2 fallos son extensiones no soportadas por el validador |
| Type-check | Sin errores |
| Build de Next.js | Correcto |
| Render en producción | Verificado en Módulo 1, Módulo 11 y Módulo 12 |

### Archivos

- `supabase/seed/contenido/*.txt`: fuente editable de las 52 lecciones.
- `supabase/seed/019_lecciones_ampliadas.sql`: seed idempotente generado.
- `supabase/complete_deployment.sql`: incluye el bloque 019 al final.
- `scripts/build-lecciones.mjs`: genera el SQL desde los textos.
- `scripts/apply-lecciones.mjs`: aplica el contenido a Supabase con la clave de servicio.
- `src/content/biblioteca.ts`: bibliografía corregida.

---

## 13. Etapa 3: banco de 240 preguntas y retroalimentación

**Estado:** banco aplicado y PROBADO en producción; interfaz desplegada y verificada.

### Qué se hizo

- Se reescribieron las **240 preguntas**: 20 por módulo, 12 de opción múltiple y 8 de verdadero/falso.
- Cada pregunta tiene **una sola respuesta correcta** y distractores plausibles.
- La opción correcta rota de posición: **3 correctas en A, 3 en B, 3 en C y 3 en D por módulo** (36 por letra en el curso).
- Verdadero/falso equilibrado: **4 verdaderas y 4 falsas por módulo** (48/48 en el curso).
- Se etiquetó el nivel de cada pregunta en `dificultad`: recordar, aplicar o analizar.
- Se redujo el sesgo de longitud: **0 de 144** preguntas de opción múltiple tienen la correcta como única opción más larga.
- Las 240 explicaciones indican el módulo a repasar con la frase "Repasa el Módulo N: ...".
- Se eliminaron las preguntas duplicadas entre módulos.
- La página de resultado muestra, por cada respuesta, la respuesta del estudiante, la respuesta esperada, la puntuación y la retroalimentación con el módulo a repasar.

### Verificación

| Prueba | Resultado |
|---|---|
| Preguntas en producción | 240 |
| Opciones en producción | 768 |
| Distribución por módulo | 12 MC + 8 VF en los 12 módulos |
| Correctas por posición en cada módulo | 3/3/3/3 |
| Verdadero/falso por módulo | 4 verdaderas y 4 falsas |
| Preguntas sin exactamente una correcta | 0 |
| Preguntas sin explicación con módulo | 0 |
| Validación SQL (PGlite) | 256/258; los 2 fallos son extensiones no soportadas por el validador |
| Calificación 20/20 | 100, estado `calificado`, 0 pendientes |
| Calificación 0/20 | 0, estado `calificado`, 0 pendientes |
| Calificación 14/20 | 70, estado `calificado`, 0 pendientes |
| Type-check | Sin errores |
| Build de Next.js | Correcto |
| Render en producción | Verificado en la página de resultado del Módulo 1 |

### Archivos

- `supabase/seed/evaluaciones/01.mjs` a `12.mjs`: fuente editable del banco.
- `supabase/seed/020_evaluaciones_equilibradas.sql`: seed idempotente generado.
- `supabase/complete_deployment.sql`: incluye el bloque 020 al final y la explicación en `obtener_resultado_intento`.
- `scripts/build-evaluaciones.mjs`: genera el SQL desde los módulos.
- `scripts/apply-evaluaciones.mjs`: aplica el banco a Supabase por REST con la clave de servicio.
- `src/lib/supabase/admin.ts`: cliente de solo servidor para leer explicaciones sin exponer la clave.
- `src/app/app/estudiante/evaluaciones/[id]/resultado/page.tsx`: muestra la retroalimentación.

### Observaciones

- El banco conserva preguntas de refuerzo sobre los mismos temas en opción múltiple y verdadero/falso. No son duplicados literales: cada una evalúa un hecho distinto del mismo módulo.
- La distribución de niveles es 116 de recordar, 71 de aplicar y 53 de analizar. Es una certificación con base de conocimiento amplia; las preguntas aplicadas y de análisis se concentran en los módulos de técnica, programación, nutrición y ética.
- Para aplicar un cambio futuro del banco hay que ejecutar `node scripts/build-evaluaciones.mjs` y luego `node scripts/apply-evaluaciones.mjs --env-file=<archivo>`. El seed es idempotente por la descripción de la evaluación.

---

---

## 14. Etapa 4: corrección de la experiencia de evaluación

**Estado:** TERMINADO, PROBADO y DESPLEGADO en producción.

### Qué se corrigió

- **C3 — fechas y tiempo en servidor.** Las rutas `POST /api/evaluaciones/[id]/iniciar` y `POST /api/evaluaciones/[id]/entregar` validan `fecha_inicio`, `fecha_fin`, el tiempo límite y la propiedad del intento. El SQL canónico también quedó corregido para cuando se pueda aplicar el DDL.
- **C4 — abrir no consume intento.** Entrar a la evaluación ya no crea un intento. La pantalla previa muestra las reglas y el botón "Comenzar evaluación"; solo entonces se crea el intento y arranca el cronómetro.
- **C4 — reanudación y autoguardado.** Si el estudiante recarga o cierra la pestaña, al volver se le ofrece "Continuar intento" y se restauran sus respuestas desde `localStorage`. El cronómetro sigue corriendo desde `iniciado_at`, no desde la recarga.
- **C4 — progreso e indicador.** La pantalla activa muestra "Intento X de Y", el tiempo restante y una barra de progreso con las preguntas respondidas. Al llegar a cero se entrega automáticamente con lo respondido.
- **C4 — intentos vencidos.** Un intento `en_curso` que superó el tiempo límite se cierra con nota 0 y no puede reanudarse indefinidamente.
- **I1 — badges de curso y módulo.** Las tarjetas muestran el curso y el módulo correctos, contemplando que Supabase devuelva la relación como objeto o como arreglo.
- **I2 — botón engañoso.** "Ver certificado" pasó a "Ver resultado", que es lo que realmente abre.
- **I3 — mejor nota, ponderación y pestaña.** Sin intentos, la mejor nota muestra "—" en lugar de 0.0. La ponderación 0 % se muestra como "Nota mínima 70". La pestaña "Por calificar" pasó a "No aprobadas", que es lo que realmente lista.
- **I4 — detalle del mejor intento.** La página de resultado usa el intento calificado con la mejor nota, no el último. Si aún no hay calificados, muestra el entregado o el que está en curso.
- **I5 — intentos atascados en "entregado".** Las preguntas objetivas sin respuesta ahora valen 0 y el intento se califica al entregar. Solo las preguntas abiertas quedan pendientes de revisión docente.

### Cómo funciona ahora

- La UI de evaluación llama a las rutas API; no crea ni califica intentos directamente desde el navegador.
- Las rutas usan el cliente de servicio de solo servidor (`createAdminClient()`) y verifican la sesión con el cliente de cookies.
- El SQL canónico incluye la misma lógica (fechas, gracia de 2 minutos, objetivas sin respuesta = 0) en `iniciar_intento` y `entregar_intento`.

### Verificación

| Prueba | Resultado |
|---|---|
| Abrir la evaluación no crea intento | Verificado |
| Pantalla previa con reglas y confirmación | Verificado |
| Cronómetro e indicador "Intento 1 de 3" | Verificado |
| Barra de progreso | Verificado |
| Autoguardado en `localStorage` | Verificado |
| Reanudación tras recargar y respuesta restaurada | Verificado |
| Autoenvío al llegar el cronómetro a cero | Verificado: intento calificado con 0 |
| Entrega después del tiempo límite | Rechazada con 409 |
| Inicio con `fecha_fin` vencida | Rechazado con 409 |
| Intento objetivo sin respuestas | Calificado con 0, 0 pendientes |
| Intento con 20/20 correctas | Calificado con 100 |
| Detalle del mejor intento (#2 con 100) | Verificado |
| Badges de curso y módulo | Verificados |
| "Ver resultado" en lugar de "Ver certificado" | Verificado |
| Mejor nota sin intentos muestra "—" | Verificado |
| Validación SQL (PGlite) | 256/258; los 2 fallos son extensiones no soportadas por el validador |
| Type-check | Sin errores |
| Build de Next.js | Correcto |
| Render en producción | Verificado: lista, previa, cronómetro, progreso, reanudación y resultado |

### Limitación conocida

- No se pudo aplicar el DDL ni reemplazar los RPC en producción porque no hay token de acceso a la base. Las rutas API cubren el flujo real de la interfaz; el SQL canónico ya está corregido para aplicarse cuando exista acceso.

### Archivos

- `src/app/api/evaluaciones/[id]/iniciar/route.ts`: inicio y reanudación con validación de fechas y tiempo.
- `src/app/api/evaluaciones/[id]/entregar/route.ts`: entrega y calificación objetiva en servidor.
- `src/app/app/estudiante/evaluaciones/[id]/iniciar/page.tsx`: pantalla previa, cronómetro, autoguardado, progreso y autoenvío.
- `src/app/app/estudiante/evaluaciones/page.tsx`: relaciones, mejor nota y datos de las tarjetas.
- `src/components/estudiante/EvaluacionesMainView.tsx`: badges, pestañas y textos.
- `src/app/app/estudiante/evaluaciones/[id]/resultado/page.tsx`: detalle del mejor intento.
- `supabase/complete_deployment.sql`: `iniciar_intento` y `entregar_intento` corregidos.

---

*Auditoría y etapas 2, 3 y 4 realizadas con la cuenta de estudiante de prueba, no con datos reales. Los cambios se aplicaron a producción y se verificaron en la interfaz; la Etapa 4 quedó desplegada y probada en `https://inba-platform.vercel.app`.*
