# Trazabilidad de la evolución de los requerimientos

Registro de cómo pasó este proyecto de un párrafo en prosa a un SRS de 11 requerimientos funcionales y 10 reglas de negocio, para usarlo como caso de estudio de un proceso de ingeniería de requerimientos asistido por IA.

**Estado:** borrador para validación del autor. Las categorías de origen de cada cambio son una propuesta a partir de la tabla de control de cambios y de los mensajes de commit; el autor debe confirmarlas o corregirlas con su memoria del proceso y con las conversaciones originales.

## 1. Propósito

El sistema puede llegar a implementarse o no, por razones institucionales. Con independencia de eso, la forma en que se construyó la especificación es un caso útil por tres razones. Parte de una narrativa en prosa que una persona del dominio le dio a una IA. Se descompuso en requerimientos atómicos con IDs y formato Entrada, Proceso, Salida. Y después se refinó con varias herramientas de IA, de modo que cada ajuste quedó en un documento con control de cambios y en un historial de Git.

Este documento reúne esa evidencia en un solo lugar, propone una clasificación de los cambios y define qué registrar de aquí en adelante para que el caso pueda reportarse con más rigor.

## 2. Fuentes y límites

| Fuente | Qué aporta | Límite |
| :--- | :--- | :--- |
| Transcripción de la sesión inicial con Gemini (9 turnos) | Qué pidió la persona y qué respondió la IA en cada turno | Los turnos 5, 7, 8 y 9 aparecen resumidos entre paréntesis, y el turno 2 no incluye las preguntas que la persona responde en el turno 3, así que no es del todo literal |
| Bitácora de evolución del SRS v1.0 (generada por Gemini al final de la sesión) | Las cuatro etapas de descomposición en forma de resumen | Es una interpretación posterior de la IA, no un registro del momento |
| `docs/SRS.md`, sección 7 (control de cambios) | Qué cambió en cada versión, de la 1.0 a la 1.7 | Describe el cambio, no quién lo pidió ni por qué |
| Historial de Git (12 commits, 5 y 6 de diciembre de 2026, horas en UTC) | Orden y momento de cada cambio | Los mensajes de commit usan una numeración de prototipo (v2, v2.2, v2.3, v2.4) distinta de la del SRS |
| Conversaciones con Claude en el proyecto de cargas académicas (versiones 1.1 a 1.7) | Disparador real de cada cambio | Aún no incorporadas a este documento |

Para las versiones 1.1 a 1.7 la columna de origen sigue siendo una hipótesis hasta incorporar esas conversaciones. Para la versión 1.0 ya se cuenta con la transcripción de la sesión inicial.

## 3. Punto de partida

El enunciado original, tal como lo planteó el autor, fue este.

> Poder realizar la carga académica de un semestre de posgrado. Normalmente la carga corresponde a cuatro materias, 1 por profesor. Este proceso implica una serie de vistos buenos y aprobaciones del profesor, jefes de departamento, secretario de investigación y decano. Una vez que todo el proceso es aprobado, se mandan las materias a control escolar, donde hay otro sistema en donde se asocia la materia con el profesor y su adscripción.

La sesión inicial lo trató como un requerimiento de negocio de alto nivel (nivel 1) y lo descompuso en cuatro etapas.

1. **Planteamiento original.** El párrafo anterior, diagnosticado como un proceso completo y no como un solo requerimiento.
2. **Primera descomposición funcional.** Cinco bloques cronológicos (creación, envío, aprobación secuencial, bloqueo de estado e integración externa), separando las reglas de negocio (4 materias, 1 profesor por materia) de las acciones del sistema.
3. **Actores, excepciones y repositorio.** El Jefe de Departamento inicia y captura. El DAP deja de capturar y pasa a validar al final. Se agrega un repositorio de programas en PDF. Cualquier aprobador puede rechazar y devolver a un estado previo que elija, con motivo.
4. **Alcance y requerimientos no funcionales.** Fase 1 sin integración con Control Escolar (solo consulta y exportación), auditoría inmutable, recordatorios por inactividad y diagrama de estados en Mermaid.

El resultado fue el SRS v1.0, con 7 requerimientos funcionales, 4 reglas de negocio, 4 no funcionales y 7 roles.

### Quién aportó qué en la sesión inicial

La transcripción permite separar las decisiones de la persona de las propuestas de la IA.

| Turno | Aportó la persona | Aportó la IA (Gemini) |
| :--- | :--- | :--- |
| 1 | Pregunta general sobre si un requerimiento funcional puede subdividirse | Respuesta conceptual sobre descomposición y atomicidad |
| 2 | Enunciado en prosa del proceso de carga académica | Descomposición en cinco requerimientos y una regla de negocio |
| 3 | Prefiere el formato IEEE sobre las historias de usuario. Agrega al DAP como supervisor con visto bueno final. Elige que el rechazo regrese al estado que decida el usuario. Fija al Jefe de Departamento como quien inicia. Pide un repositorio de programas visible para todos los actores | Reorganiza en seis RF, formula RN-02 y presenta al DAP como "auditor académico" |
| 4 | Fase 1 sin conexión con Control Escolar pero con consulta para su personal. La auditoría como requerimiento no funcional principal. Importancia de los recordatorios. Pide diagramas de estado en Mermaid | RF-06 modificado, RF-07 con alerta a las 48 horas hábiles, RNF-01 a RNF-03, diagrama de estados y matriz de trazabilidad |
| 5 | Pregunta si el formato Entrada, Proceso, Salida es un estándar y pide la plantilla completa para pasarla a Claude | Afirma que es "un estándar consolidado" y genera la plantilla |
| 6 | Pregunta si el requerimiento grande desaparece al subdividirse y qué terminología se usa | Jerarquía padre e hijo, trazabilidad vertical y equivalencia con épicas e historias de usuario |
| 7 a 9 | Pide exportar la conversación, luego la evolución por etapas y luego la transcripción literal | Genera los tres archivos |

Dos detalles de este cuadro importan para el análisis. La elección del formato (requerimientos estructurados IEEE en lugar de historias de usuario) fue una preferencia de la persona, sin comparar alternativas. Y la plantilla del turno 5 contiene elementos que no aparecen en los turnos visibles, como el escalamiento al DAP a las 72 horas hábiles, el RNF-04 de usabilidad y un RNF-03 de rendimiento en lugar del de disponibilidad del turno 4, de modo que esos cambios provienen de la IA sin que la transcripción muestre su discusión.

## 4. Evolución del SRS, versión por versión

Las horas son UTC (en el centro de México, restar seis). La columna Commit asocia cada versión con el commit más cercano por fecha y mensaje, y es aproximada porque el repositorio no etiqueta las versiones del SRS.

| SRS | Fecha | Commit | Qué cambió | Categoría propuesta |
| :--- | :--- | :--- | :--- | :--- |
| 1.0 | 5 dic (sesión previa) | n/d | Primera especificación IPO a partir del enunciado en prosa | Descomposición asistida por IA |
| 1.1 | 5 dic | `6f81278` 21:28 | Nuevo rol de Coordinador de Academia que captura (antes lo hacía el Jefe de Departamento). Aprobación paralela de profesores y jefes (RN-05). Programa por materia, ciclo y profesor (RN-06). Captura y exportación alineadas al formato DO-PL-FO-04 | Conocimiento del dominio; documento institucional |
| 1.2 | 5 dic | `89a2029` 21:31 | Coordinador de Posgrado (captura y envía) y Coordinador de Academia (aprueba) pasan a ser roles distintos | Corrección de un supuesto previo, hecha por la persona al iterar sobre los requerimientos |
| 1.3 | 5 dic | `83df243` 21:37 | Academias por área académica con aprobación paralela de sus coordinadores. Nuevo RF-08, panel de avance del DAP | Conocimiento del dominio; necesidad de un interesado (DAP) |
| 1.4 | 5 dic | `cf94d80` 21:56 | Solo ciclos semestrales y generaciones (RN-07). Fecha límite a 3 semanas del inicio (RN-08). Días hábiles según calendario (RN-09). Nuevo RF-09. RNF-01 con sello encadenado | Normativa y calendario; decisión de diseño |
| 1.4.1 | 5 dic | `070bff6` 22:45 | Confirmado el plazo de 21 días naturales. Doctorados con ingreso anual, maestrías anual o bienal | Confirmación de un dato |
| (docs) | 6 dic | `59eca65` 18:59 | Propuesta de event sourcing con sello encadenado y borrador SQL. No cambia el SRS | Decisión de diseño |
| 1.5 | 6 dic | `d13331b` 19:32, `33a1274` 19:37 | Nuevo RF-10 y RN-10. El DAP revisa el formato de cada programa, no su contenido. La carga se envía solo con todos los formatos aprobados | Conocimiento del dominio; corrección de una extrapolación de la IA (el DAP como validador del contenido académico), por confirmar |
| 1.6 | 6 dic | `95999ec` 19:52 | Formato vigente DO-DR-FO-20, actualización 01. Nuevo RF-11, catálogo de formatos vigentes administrado por el DAP | Documento institucional |
| 1.7 | 6 dic | `fa7c265` 20:00, `0ef25ad` 20:36, `d23e681` 20:40 | Solo programas en PDF, con lectura del pie de página. Los programas aprobados con un formato anterior siguen válidos. Un PDF sin código de SGC se rechaza en el acto | Decisión de alcance; confirmación de un dato |

### Categorías de origen

- **Descomposición asistida por IA.** Ordenar y estructurar lo que el autor dijo, sin agregar hechos del dominio.
- **Conocimiento del dominio.** Un hecho sobre cómo funciona realmente el proceso que solo conocía quien lo opera (roles, flujo real, quién aprueba qué).
- **Documento institucional o normativa.** Un formato, calendario o regla escrita que existe fuera del proyecto (DO-PL-FO-04, DO-DR-FO-20, calendario académico).
- **Corrección de un supuesto previo.** Un requerimiento anterior se reemplaza porque resultó incorrecto o incompleto.
- **Decisión de diseño o de alcance.** Una elección que podía haberse hecho de otra manera (sello encadenado, event sourcing, solo PDF).
- **Confirmación de un dato.** Se valida un valor que estaba supuesto (21 días, periodicidad de ingreso).

## 5. El cambio en cifras

| Elemento | SRS 1.0 | SRS 1.7 |
| :--- | :---: | :---: |
| Requerimientos funcionales | 7 | 11 |
| Reglas de negocio | 4 | 10 |
| Requerimientos no funcionales | 4 | 4 |
| Roles | 7 | 9 |
| Estados del flujo | 7 | 8 |
| Preguntas abiertas registradas | no había sección | 6 |

Los cuatro requerimientos no funcionales se conservaron. Casi todo el crecimiento está en reglas de negocio y en roles.

## 6. Observaciones preliminares

Son descriptivas y de un solo caso. No se pueden generalizar.

1. **El crecimiento vino del dominio, no del formato.** Los cambios más grandes (Coordinador de Posgrado y Coordinador de Academia, aprobaciones paralelas, generaciones, formato vigente de programas) dependen de hechos del proceso real que no estaban en el enunciado inicial. La estructura IPO con IDs ordenó el cambio, pero no lo descubrió. Esta lectura debe confirmarse con las conversaciones.
2. **Hubo reversiones explícitas, de dos orígenes distintos.** Quién captura la carga lo había fijado la propia persona en el turno 3 (el Jefe de Departamento), y fue ella misma quien lo corrigió después, al iterar sobre los requerimientos, con la separación del Coordinador de Posgrado que captura y envía y del Jefe que solo aprueba (versión 1.2). En cambio, la idea de que el DAP validara el contenido académico de los programas no la dijo la persona. En el turno 3 ella pidió un repositorio que revisaran todos los actores, "especialmente el DAP", y fue la IA quien lo presentó como auditoría académica. La versión 1.5 lo corrigió a revisión de formato. Es un ejemplo claro de una extrapolación de la IA que el conocimiento del dominio descartó.
3. **Los cambios pudieron ser locales.** RF-03, RF-04 y RF-05 se editaron en su lugar a lo largo de las versiones (actor, validaciones, estados) sin reescribir el documento, y la matriz de trazabilidad de la sección 6 del SRS se mantuvo alineada. La atomicidad y los IDs parecen haber facilitado actualizar con precisión, aunque este documento no mide ese efecto.
4. **Dos numeraciones conviven.** Los commits hablan de prototipo v2, v2.2, v2.3 y v2.4, y el SRS de versiones 1.1 a 1.7. Esa diferencia ya es una brecha de trazabilidad, y conviene corregirla en el protocolo de la sección 7.
5. **Ritmo.** En el historial de Git, los cambios de las versiones 1.1 a 1.4.1 ocupan 77 minutos y los de las versiones 1.5 a 1.7, cerca de 70 minutos. El repositorio no registra el tiempo de reflexión ni de consulta con otras personas que hubo entre un cambio y otro.
6. **Preguntas abiertas.** Seis preguntas siguen sin respuesta en `docs/SRS.md`. Son un indicador natural de qué tan completa estaba la especificación cuando el prototipo se dio por suficiente.
7. **Una afirmación sobre estándares requería verificación.** En el turno 5 la IA presentó el formato Entrada, Proceso, Salida como "un estándar consolidado" compatible con IEEE 830 e ISO/IEC/IEEE 29148. La revisión posterior muestra una situación más matizada. IEEE 830 recomienda considerar, para cada función, las validaciones de las entradas, la secuencia de operaciones, la respuesta a situaciones anormales y la relación entre salidas y entradas ([NASA Software Engineering Handbook](https://swehb.nasa.gov/x/7gFiC)), y una plantilla ANSI/IEEE anterior organizaba cada requerimiento funcional en introducción, entradas, procesamiento y salidas ([plantilla de 1984](https://www.rose-hulman.edu/Class/csse/cs414/Examples/SRS/SRSstds-ANSI.doc)). En cambio, ISO/IEC/IEEE 29148 declara que no pretende prescribir el nombre, el formato ni el contenido explícito de los productos de información ([IEEE](https://standards.ieee.org/ieee/1547/6937/)). Además, 29148 reemplaza a IEEE 830-1998 ([Wikipedia](https://www.wikipedia.com/wiki/IEEE_830)). El formato es una práctica respaldada, no un estándar obligatorio, y el SRS cita ambas normas como referencia sin distinguir su estatus.
8. **La propia transcripción es un artefacto de la IA.** La transcripción "literal" que entregó Gemini tiene turnos resumidos y omite las preguntas del turno 2. Para un reporte conviene exportar las conversaciones con la función nativa de cada herramienta, no pedirle a la IA que las reconstruya.

## 7. Qué registrar de aquí en adelante

Para que el caso sirva como reporte y como modelo del semestre, cada cambio a un requerimiento debería dejar una fila con estos campos.

| Campo | Contenido |
| :--- | :--- |
| Versión y commit | La versión del SRS y el hash del commit, con una sola numeración |
| Fecha y hora | Momento del cambio |
| Disparador | Qué lo provocó (una pregunta del autor, una observación de un interesado, un documento, un error del prototipo) |
| Categoría de origen | Una de las seis de la sección 4 |
| Herramienta y modo | Qué IA se usó y cómo (generó, revisó, propuso alternativas) |
| Evidencia | Enlace o identificador de la conversación y del prompt |
| Decisión humana | Aceptó, modificó o rechazó lo que propuso la IA |
| Elementos afectados | Requerimientos, reglas, estados y secciones del prototipo |
| Costo | Número de iteraciones y tiempo aproximado |
| Defecto detectado | Si el cambio corrige algo que el prototipo mostró como ambiguo o incompleto |

Con eso se podrían contar, por ejemplo, qué proporción de los cambios nació de conocimiento del dominio y qué proporción de decisiones de diseño, cuántas veces se corrigió algo ya especificado, y cuánto tardó cada ciclo de refinamiento.

## 8. Cómo conecta con la literatura

La evidencia sobre qué formato de requerimientos funciona mejor para guiar a una IA que genera código es todavía escasa. Un estudio de entrevistas con 18 profesionales encontró que casi todos partían de historias de usuario, que los requerimientos documentados de forma tradicional resultaban demasiado abstractos para dárselos directamente al modelo y que los desglosaban a mano en tareas pequeñas ([Ullrich y Koch 2025](https://doi.org/10.48550/arXiv.2507.07548)). Las propuestas de desarrollo guiado por especificaciones tratan la especificación como la fuente de verdad y el código como derivado ([Piskala 2026](https://doi.org/10.48550/arXiv.2602.00180)) (no leído en su totalidad). Un estudio empírico reciente observa que el detalle de implementación ayuda a los agentes, pero hace que las especificaciones se degraden con el tiempo ([Agarwal et al. 2026](https://doi.org/10.48550/arXiv.2608.25202)) (no leído en su totalidad). Este caso aporta una trayectoria completa, de la prosa a la especificación formal y a un prototipo funcional, con historial verificable.

## 9. Limitaciones

Es un solo sistema, un solo autor del dominio y un lapso de dos días en el historial de Git. El autor es a la vez quien opera el proceso, quien dirigió a las IA y quien analiza el caso. La clasificación de la sección 4 es una hipótesis y no una medición. Una parte de la evidencia (la transcripción y la bitácora de Gemini) fue reconstruida por la propia IA. Nada de esto permite concluir que un formato de requerimientos sea mejor que otro.
