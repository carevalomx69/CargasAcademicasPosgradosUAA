# Especificación de Requerimientos de Software (SRS)
## Sistema de Gestión y Aprobación de Carga Académica de Posgrado (Fase 1 - Piloto)

**Estándar de referencia:** ISO/IEC/IEEE 29148 / IEEE 830  
**Versión:** 1.7  
**Estado:** Borrador para Prototipado (ajustado con la revisión del 6 de diciembre de 2026)  

---

## 1. Introducción

### 1.1 Propósito
Definir los requerimientos funcionales y no funcionales para digitalizar, agilizar y auditar el flujo de aprobación de la carga académica semestral de posgrado, sustituyendo el proceso manual basado en hojas de cálculo y oficios físicos.

### 1.2 Alcance del Producto (Fase 1 - Piloto)
El sistema gestionará la captura, revisión, aprobación multinivel y consulta de programas de estudio. En esta primera fase, el área de **Control Escolar** accederá mediante un perfil de consulta y exportación (la integración automática vía API queda diferida para la Fase 2).

### 1.3 Actores y Roles del Sistema

| Rol | Responsabilidad Principal |
| :--- | :--- |
| **Coordinador de Posgrado** | Gestiona el posgrado por delegación del centro académico. Sube los programas al repositorio, captura la propuesta de carga seleccionando programas y la envía al flujo de aprobación. |
| **Coordinador de Academia** | Figura distinta del Coordinador de Posgrado. Hay una academia por área académica, con un solo coordinador, dentro de un departamento. Aprueba las materias de su academia antes de que la carga pase a los jefes de departamento. |
| **Profesor** | Revisa y otorga visto bueno a la asignación de su materia. |
| **Jefe de Departamento** | Aprueba que el profesor de su departamento imparta la materia asignada por el coordinador. Una carga puede requerir a varios jefes. |
| **Secretario de Investigación** | Evalúa y aprueba la pertinencia académica/investigación de la carga. |
| **Decano** | Otorga la aprobación directiva de la facultad/unidad. |
| **DAP (Depto. de Apoyo al Posgrado)** | Supervisa el proceso de todos los posgrados de la institución (alrededor de 26), mantiene el catálogo de formatos vigentes (RF-11), revisa que cada programa subido al repositorio use el formato vigente (no su contenido académico, RF-10) y otorga el visto bueno administrativo final. |
| **Control Escolar** | Consulta cargas en estado `Aprobada` y exporta reportes para captura en su sistema. |
| **Control Interno (Auditoría)** | Consulta de solo lectura de la bitácora histórica y tiempos de respuesta. |

---

## 2. Reglas de Negocio (RN)

* **RN-01 (Composición de la carga):** Una carga semestral estándar consta de **4 materias**, con una asignación de **1 profesor titular por materia**. Cualquier excepción requiere justificación escrita obligatoria.
* **RN-02 (Secuencia de aprobación):** El flujo ordinario sigue estrictamente el orden:  
  `Borrador` → `En Revisión - Profesores` → `En Revisión - Coord. Academia` → `En Revisión - Jefes Depto` → `En Revisión - Sec. Investigación` → `En Revisión - Decano` → `En Revisión - DAP` → `Aprobada`.
* **RN-03 (Inmutabilidad tras aprobación):** Una vez que una carga alcanza el estado `Aprobada`, ningún rol puede modificar su contenido.
* **RN-04 (Devolución flexible):** Cualquier aprobador en turno puede rechazar la propuesta y devolverla a **cualquier estado previo** de la cadena (incluyendo `Borrador`), registrando obligatoriamente el motivo.
* **RN-05 (Aprobaciones paralelas):** En `En Revisión - Profesores` cada profesor aprueba solo su materia y la carga avanza cuando todos aprueban. En `En Revisión - Coord. Academia` aprueba el coordinador de cada academia (área académica) a la que pertenecen las materias; la carga avanza cuando todos aprueban. En `En Revisión - Jefes Depto` aprueba el jefe de cada departamento al que pertenecen los profesores de la carga (para un profesor externo, el departamento de la materia según el plan); la carga avanza cuando todos aprueban.
* **RN-07 (Ciclos y generaciones):** Solo hay ciclos semestrales: enero–junio y agosto–diciembre, con las fechas del calendario académico administrativo. Cada posgrado inicia sus generaciones en uno de los dos semestres. Las maestrías duran 4 semestres y los doctorados 8. Los doctorados abren generación cada año; las maestrías cada año o cada 2 años, según el posgrado (dato de su catálogo). En cada ciclo se requiere una carga por generación activa, que indica su semestre.
* **RN-08 (Fecha límite):** La carga debe estar aprobada 3 semanas (21 días naturales) antes del inicio de clases de posgrado del ciclo. Si esa fecha cae en día inhábil, se recorre al último día hábil anterior.
* **RN-09 (Días hábiles):** Los plazos en horas o días hábiles (RF-07, RF-08) descuentan fines de semana, vacaciones y días feriados del calendario académico administrativo.
* **RN-06 (Programa por profesor y ciclo):** Cada programa de materia del repositorio corresponde a una materia, un ciclo escolar y un profesor.
* **RN-10 (Formato vigente de programas):** Todo programa subido al repositorio queda `En revisión de formato` hasta que el DAP lo aprueba. El repositorio solo acepta programas en PDF; el Word es el archivo fuente que el Coordinador de Posgrado comparte con los profesores para adecuar el contenido. El formato vigente se identifica por el pie de página del programa (código, actualización y emisión del Sistema de Gestión de Calidad); a diciembre de 2026 es `DO-DR-FO-20`, actualización 01, emisión 14/04/2026. El sistema no acepta un archivo cuyo pie de página trae una actualización anterior. Los programas aprobados con una actualización anterior siguen válidos y no se rehacen (confirmado el 6 de diciembre de 2026); en el futuro podría pedirse su actualización general. El DAP revisa solo el formato (pie de página vigente, encabezado completo, secciones requeridas y datos de identificación); el contenido académico es responsabilidad de los profesores. La carga solo puede enviarse cuando todos sus programas tienen el formato aprobado (confirmado el 6 de diciembre de 2026); el DAP vuelve a verificarlo antes del visto bueno final.

---

## 3. Requerimientos Funcionales (Estándar IPO)

### RF-01: Creación y edición de propuesta de carga académica
* **Actor:** Coordinador de Posgrado
* **Prioridad:** Alta
* **Entrada:** Datos del formato DO-PL-FO-04: nombre del posgrado, ciclo escolar, semestre y generación; por cada materia, el programa del repositorio (que define materia y profesor), idioma, función, si es tutoral y número de alumnos; justificación (si aplica excepción a RN-01).
* **Proceso:** El sistema valida que los campos obligatorios estén completos, verifica la regla **RN-01** y almacena la propuesta asociada al posgrado. Determina los departamentos que deben aprobar a partir de los profesores (RN-05).
* **Salida:** Registro de carga académica creado en estado `Borrador` y confirmación visual en pantalla.

### RF-02: Repositorio centralizado de programas de estudio
* **Actor:** Todos los roles autenticados (especialmente DAP)
* **Prioridad:** Media
* **Entrada:** Selección de materia o filtro por semestre/programa de posgrado.
* **Proceso:** El sistema consulta el repositorio documental y recupera la versión vigente del programa analítico de la materia.
* **Salida:** Visualización en línea o descarga del archivo en formato PDF, con el estado de formato de cada programa (RF-10). El Coordinador de Posgrado puede subir programas nuevos al repositorio; cada programa subido pasa a revisión de formato del DAP.

### RF-03: Envío de propuesta a flujo de aprobación
* **Actor:** Coordinador de Posgrado
* **Prioridad:** Alta
* **Entrada:** Solicitud de envío sobre una carga académica en estado `Borrador`.
* **Proceso:** El sistema verifica que la propuesta tenga al menos una materia asignada y que todos sus programas tengan el formato aprobado por el DAP (RN-10), cambia su estado a `En Revisión - Profesores`, bloquea la edición directa y genera notificaciones.
* **Salida:** Cambio de estado registrado en bitácora y notificación enviada al/los profesor(es) asignado(s).

### RF-04: Aprobación secuencial y visto bueno final (DAP)
* **Actor:** Profesor, Coordinador de Academia, Jefe de Departamento, Secretario de Investigación, Decano, DAP
* **Prioridad:** Alta
* **Entrada:** Identificador de usuario autenticado, acción de "Aprobar" y observaciones opcionales.
* **Proceso:** El sistema valida que el usuario tenga el rol correspondiente al estado actual (**RN-02**). En los estados de aprobación paralela (RN-05) registra el visto bueno individual y avanza cuando todos los responsables aprobaron. Si aprueba el Coordinador, Secretario o Decano, avanza al siguiente estado. Si aprueba el **DAP**, el sistema verifica que todos los programas de la carga tengan el formato aprobado (RN-10), cambia el estado final a `Aprobada` y aplica **RN-03**.
* **Salida:** Actualización de estado, registro en bitácora y notificación al siguiente actor en la secuencia (o a Control Escolar al finalizar).

### RF-05: Rechazo y devolución flexible de estado
* **Actor:** Profesor, Coordinador de Academia, Jefe de Departamento, Secretario de Investigación, Decano, DAP
* **Prioridad:** Alta
* **Entrada:** Acción de "Rechazar", motivo del rechazo (texto obligatorio) y selección del estado destino (cualquier estado anterior al actual).
* **Proceso:** El sistema valida que el estado destino sea previo al actual (**RN-04**), actualiza el estado de la propuesta, registra el evento con el motivo y habilita la edición si el estado destino es `Borrador` y borra los vistos buenos paralelos de las etapas que se repiten.
* **Salida:** Notificación al responsable del estado destino incluyendo el motivo del rechazo.

### RF-06: Consulta y exportación para Control Escolar (Alcance Piloto)
* **Actor:** Control Escolar
* **Prioridad:** Alta
* **Entrada:** Filtro por periodo semestral o departamento sobre cargas en estado `Aprobada`.
* **Proceso:** El sistema recupera exclusivamente las cargas aprobadas con el detalle de materias, profesores y adscripciones, y formatea los datos para descarga.
* **Salida:** Vista tabular en pantalla y archivo descargable en formato CSV/Excel y PDF con las columnas del formato DO-PL-FO-04 y las firmas electrónicas de la cadena de aprobación.

### RF-07: Notificaciones y recordatorios por inactividad (SLA)
* **Actor:** Sistema (Proceso automático)
* **Prioridad:** Media
* **Entrada:** Reloj del sistema y marcas de tiempo (`timestamp`) del último cambio de estado de cada carga activa.
* **Proceso:** Si una carga permanece más de **48 horas hábiles** (parámetro configurable) sin acción en un estado de revisión, el sistema dispara un recordatorio al aprobador en turno. Si supera las **72 horas hábiles**, envía una alerta de escalamiento al **DAP**.
* **Salida:** Correo electrónico de recordatorio/escalamiento enviado y registrado en bitácora.

---

### RF-08: Panel de avance de cargas para el DAP
* **Actor:** DAP (consulta también Control Interno)
* **Prioridad:** Alta
* **Entrada:** Catálogo de posgrados con su centro académico, tipo (maestría o doctorado), semestre de inicio de generación y frecuencia de nuevas generaciones; calendario académico; estado de las cargas; umbral de riesgo en días hábiles (parámetro configurable).
* **Proceso:** Para el ciclo seleccionado, el sistema calcula las cargas esperadas de cada posgrado (una por generación activa, RN-07), la etapa de cada una y los días hábiles que faltan para la fecha límite (RN-08). Asigna un estado: `Aprobada`, `A tiempo`, `En riesgo` (faltan días hábiles iguales o menores al umbral y no todas están aprobadas), `Vencida` (pasó la fecha límite) o `Sin carga`. Señala las cargas escaladas por RF-07.
* **Salida:** Vista ordenada por fecha de inicio de ciclo, con totales por estado, filtros por centro académico y estado, y acceso al detalle de las cargas de cada posgrado.

### RF-09: Historial de generaciones
* **Actor:** Coordinador de Posgrado (su posgrado), DAP y Control Interno (todos)
* **Prioridad:** Media
* **Entrada:** Selección de posgrado.
* **Proceso:** El sistema reúne las generaciones del posgrado y, por cada ciclo, la carga de cada semestre: aprobada, en flujo, sin capturar o por venir.
* **Salida:** Matriz generación × ciclo con acceso al detalle de cada carga, incluidas las históricas migradas.

### RF-10: Revisión de formato de programas por el DAP
* **Actor:** DAP (revisa); Coordinador de Posgrado (sube y corrige)
* **Prioridad:** Alta
* **Entrada:** Programa subido o corregido por el Coordinador de Posgrado (materia, ciclo, profesor y archivo PDF). Lista de verificación de formato y observaciones del DAP.
* **Proceso:** Al subir un programa, el sistema rechaza cualquier archivo que no sea PDF, lee el texto del pie de página del PDF y lo compara con el catálogo de RF-11. Si trae una actualización anterior, rechaza la subida en el acto, indica cuál es el formato vigente y lo registra en bitácora. Si no encuentra el código en el pie de página (formato sin códigos o PDF escaneado), también rechaza la subida con el mensaje «código de SGC ausente o no identificado». Si es vigente, lo registra con estado `En revisión de formato` y versión 1, y notifica al DAP. El DAP marca la lista de verificación de formato (plantilla vigente, encabezado completo, secciones requeridas, datos de identificación) y aprueba, o rechaza con observaciones obligatorias. Si rechaza, el sistema notifica al Coordinador de Posgrado, que sube una versión corregida (v2, v3…); la nueva versión vuelve a revisión y se notifica de nuevo al DAP. El DAP no revisa el contenido académico. El tiempo en revisión se mide en horas hábiles (RN-09).
* **Salida:** Estado de formato del programa (`En revisión de formato`, `Formato aprobado` o `Formato rechazado`) visible en el repositorio y en el detalle de la carga; notificaciones al DAP y al Coordinador; registro en bitácora de cada subida, corrección, aprobación y rechazo.

### RF-11: Catálogo de formatos vigentes
* **Actor:** DAP (administra); todos los roles (consultan)
* **Prioridad:** Alta
* **Entrada:** Código del formato, nombre, número de actualización y fecha de emisión, como se publican en el Sistema de Gestión de Calidad (SGC).
* **Proceso:** El sistema guarda el historial de actualizaciones de cada formato y marca una sola como vigente. Cuando el DAP registra una nueva actualización, la anterior pasa a obsoleta, el sistema notifica a todos los Coordinadores de Posgrado (con el número de programas de su posgrado que tienen la actualización anterior) y, desde ese momento, RF-10 rechaza los archivos con la actualización anterior. Los programas ya aprobados conservan su validez; solo las subidas nuevas deben usar la actualización vigente.
* **Salida:** Tabla de formatos con su estado (vigente u obsoleto desde cierta fecha) y el número de programas del repositorio en cada actualización, visible para todos; avisos a coordinadores; registro en bitácora. Resuelve que el aviso de cambio del SGC no siempre llega a los coordinadores y que el repositorio del SGC no siempre está disponible.

## 4. Requerimientos No Funcionales (RNF)

* **RNF-01 (Pista de auditoría inmutable):** Toda acción (creación, edición, cambio de estado, aprobación, rechazo, carga, corrección, revisión de formato o descarga de programa, exportación, recordatorios y escalamientos) debe registrarse en una tabla de auditoría de solo lectura (sin permisos de `UPDATE` o `DELETE` a nivel de aplicación). Debe incluir: `usuario_id`, `rol`, `accion`, `estado_anterior`, `estado_nuevo`, `comentarios`, `fecha_hora_utc` e `ip_origen`. Cada registro guarda además el sello criptográfico (SHA-256) de su contenido encadenado con el del registro anterior, para que cualquier alteración sea detectable. La estrategia completa está en [AUDITORIA.md](AUDITORIA.md).
* **RNF-02 (Control de acceso basado en roles - RBAC):** El acceso a vistas, acciones y endpoints debe validarse estrictamente según el rol del usuario y la pertenencia a su departamento/facultad.
* **RNF-03 (Rendimiento):** Las vistas de listado, detalle de carga y descarga de PDFs deben responder en menos de 3 segundos bajo carga normal de cierre semestral.
* **RNF-04 (Usabilidad para prototipo):** La interfaz debe mostrar claramente una barra de progreso visual indicando en qué etapa de las 7 posibles se encuentra la carga académica y quién es el responsable actual.

---

## 5. Diagrama de Estados (Flujo de Aprobación y Rechazo)

```mermaid
stateDiagram-v2
    [*] --> Borrador : RF-01 (Coord. Posgrado captura)
    Borrador --> Rev_Profesores : RF-03 (Envía a flujo; programas con formato aprobado RF-10)
    state "En Revisión - Profesores (paralelo)" as Rev_Profesores
    state "En Revisión - Coord. Academia (paralelo)" as Rev_Coord
    state "En Revisión - Jefes Depto (paralelo)" as Rev_Jefes
    state "En Revisión - Sec. Investigación" as Rev_Secretario
    state "En Revisión - Decano" as Rev_Decano
    state "En Revisión - DAP" as Rev_DAP
    Rev_Profesores --> Rev_Coord : Todos aprueban (RF-04)
    Rev_Coord --> Rev_Jefes : Todas las academias aprueban (RF-04)
    Rev_Jefes --> Rev_Secretario : Todos aprueban (RF-04)
    Rev_Secretario --> Rev_Decano : Aprueba (RF-04)
    Rev_Decano --> Rev_DAP : Aprueba (RF-04)
    Rev_DAP --> Aprobada : Visto Bueno Final (RF-04, exige formatos aprobados RF-10)
    Aprobada --> [*] : Consulta/Exportación Control Escolar (RF-06)
```

Cualquier aprobador en turno puede devolver la carga a cualquier estado anterior, incluido `Borrador` (RF-05, RN-04).

---

## 6. Matriz de Trazabilidad

| ID | Requerimiento | Regla Asociada | Actor(es) | Criterio de Verificación |
| :--- | :--- | :--- | :--- | :--- |
| **RF-01** | Creación de carga | RN-01, RN-06 | Coord. Posgrado | Guarda 4 materias y 4 profesores en `Borrador` |
| **RF-02** | Repositorio de programas | RN-06, RN-10 | Todos / DAP | Descarga correcta del PDF de cada materia |
| **RF-03** | Envío a flujo | RN-02 | Coord. Posgrado | Cambia estado a `En Revisión - Profesores` |
| **RF-04** | Aprobación secuencial | RN-02, RN-03, RN-05 | Cadena de mando | Avanza paso a paso hasta `Aprobada` y bloquea |
| **RF-05** | Rechazo flexible | RN-04 | Aprobadores | Permite elegir estado previo y exige motivo |
| **RF-06** | Consulta Control Escolar | RN-03 | Control Escolar | Exporta CSV/PDF solo de cargas en `Aprobada` |
| **RF-07** | Recordatorios SLA | - | Sistema / DAP | Genera alerta tras 48h/72h sin actividad |
| **RF-08** | Panel de avance DAP | RN-07, RN-08, RN-09 | DAP, Control Interno | Muestra las cargas esperadas de los 26 posgrados y marca en riesgo los no aprobados dentro del umbral antes de la fecha límite |
| **RF-09** | Historial de generaciones | RN-07 | Coord. Posgrado, DAP | Muestra cada generación con sus cargas por ciclo |
| **RF-10** | Revisión de formato de programas | RN-06, RN-10 | DAP, Coord. Posgrado | Notifica al DAP al subir un programa; el rechazo exige observaciones; la carga solo se envía con todos sus formatos aprobados |
| **RF-11** | Catálogo de formatos vigentes | RN-10 | DAP, Coord. Posgrado | Al publicar una actualización avisa a los coordinadores y rechaza en el acto un archivo con la actualización anterior |


---

## 7. Control de cambios

| Versión | Fecha | Cambio |
| :--- | :--- | :--- |
| 1.0 | 2026 | Versión inicial ordenada con IA a partir de la experiencia del proceso. |
| 1.1 | 5 dic 2026 | Nuevo rol Coordinador de Academia, que captura la carga (antes Jefe de Departamento) y aprueba tras los profesores. Aprobación paralela de profesores y de jefes de los departamentos de los profesores (RN-05). Programa por materia, ciclo y profesor (RN-06). Captura y exportación alineadas al formato DO-PL-FO-04. |
| 1.2 | 5 dic 2026 | Coordinador de Posgrado (captura y envía) y Coordinador de Academia (aprueba tras los profesores) son roles distintos. |
| 1.3 | 5 dic 2026 | Academias por área académica con aprobación paralela de sus coordinadores. Nuevo RF-08: panel del DAP con el avance de todos los posgrados según la fecha de inicio de su ciclo. Se conservan las alertas de RF-07. |
| 1.4 | 5 dic 2026 | Solo ciclos semestrales; generaciones que inician en enero o agosto (RN-07). Fecha límite 3 semanas antes del inicio (RN-08) y días hábiles según el calendario académico (RN-09). Nuevo RF-09 (historial de generaciones). RNF-01 con sello encadenado. |
| 1.4.1 | 5 dic 2026 | Confirmado: 21 días naturales en RN-08; doctorados con ingreso anual y maestrías anual o bienal. |
| 1.5 | 6 dic 2026 | Nuevo RF-10 y RN-10: el DAP revisa el formato (no el contenido) de cada programa subido; ajustes en RF-02, RF-03, RF-04 y RNF-01. Confirmado: la carga se envía solo con todos los formatos aprobados. |
| 1.6 | 6 dic 2026 | Formato vigente DO-DR-FO-20 act. 01 (pie de página del Word). Nuevo RF-11: catálogo de formatos vigentes administrado por el DAP, con aviso a coordinadores. RF-10 detecta el formato por el pie de página y rechaza en el acto uno obsoleto. |
| 1.7 | 6 dic 2026 | Confirmado: solo programas en PDF (el sistema lee el pie de página del PDF) y los programas aprobados con un formato anterior siguen válidos. Un PDF sin código de SGC en el pie se rechaza en el acto. |

## 8. Preguntas abiertas

* ¿Qué maestrías abren generación cada año y cuáles cada 2 años?
* ¿Hasta qué año se migra el historial de cargas anteriores?
* ¿Las materias modulares con varios profesores entran al piloto?
* ¿La regla del 60 % de cursos por PTC o la falta de programa deben impedir el envío, o solo alertar?
* ¿El listado de alumnos (ID, nombre y correo) se anexa en el sistema?
* ¿En qué momento se pediría actualizar todos los programas aprobados al formato vigente (por ejemplo, al inicio de cada generación)?
