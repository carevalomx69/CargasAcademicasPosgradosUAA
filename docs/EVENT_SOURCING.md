# Event sourcing y la bitácora de auditoría

**En corto:** sí se relacionan, pero no son lo mismo. El prototipo usa una **bitácora de auditoría** al lado de un estado que se sobrescribe. **Event sourcing** va más lejos: los eventos *son* el estado. Si llevamos la carga académica a event sourcing y sellamos cada evento en cadena, la auditoría de RNF-01 deja de ser un registro aparte y se vuelve la fuente de verdad. Este documento explica la diferencia, propone el diseño y deja un borrador de esquema probado en PostgreSQL ([db/01_eventos.sql](db/01_eventos.sql) y [db/02_ejemplo.sql](db/02_ejemplo.sql)).

Es una propuesta inicial: el diseño de la base de datos aún no está cerrado.

## 1. ¿Qué hace hoy el prototipo?

| Pregunta | Prototipo actual | Event sourcing |
| :--- | :--- | :--- |
| ¿Dónde vive el estado de una carga? | En un objeto que se modifica (`c.e = 3`, `c.vbp[profesor] = fecha`) | En la lista de eventos de esa carga; el estado se **calcula** al reproducirlos |
| ¿Qué es la bitácora? | Un registro **paralelo**: se escribe junto con el cambio, pero nadie la lee para saber el estado | La **única** fuente de verdad |
| Si bitácora y estado no coinciden | Gana el estado, y la diferencia pasa inadvertida | No puede pasar: el estado sale de los eventos |
| ¿Puedo saber cómo estaba una carga el 10 de diciembre? | Solo leyendo la bitácora a mano | Sí: reproduzco los eventos hasta esa fecha |
| Sello encadenado | Sí, sobre la bitácora | Sí, sobre los eventos mismos |

Este patrón se llama **audit log** (o *audit trail*). Con el sello encadenado ya detecta alteraciones, pero la bitácora puede quedar incompleta: si una función cambia el estado y olvida llamar a `log()`, el cambio no queda registrado. En event sourcing eso no ocurre, porque un cambio que no es un evento simplemente no existe.

Lo que el prototipo **sí** tiene de event sourcing:
- Los registros solo se agregan; nunca se editan ni se borran.
- Los tiempos de respuesta por etapa de la vista Auditoría se calculan **reproduciendo** la bitácora (es una proyección).
- Las aprobaciones se modelan como hechos con nombre (`Visto bueno de profesor`, `Rechazo y devolución`).

## 2. Las piezas del patrón aplicadas a la carga académica

```
 Comando                 Agregado "Carga"                  Almacén de eventos          Proyecciones
 (lo que pide alguien)   (aplica las reglas de negocio)    (solo se agrega, sellado)    (vistas de lectura)

 "Aprobar carga X"  ──►  ¿es su turno? (RN-02)        ──►  #41 VistoBuenoOtorgado  ──►  Bandeja de cada rol
                         ¿falta alguien? (RN-05)            #42 EtapaAvanzada           Panel del DAP (RF-08)
                         decide qué eventos generar                                     Control Escolar (RF-06)
                                                                                        Tiempos por etapa
```

- **Comando:** una intención que puede rechazarse (`AprobarCarga`, `DevolverCarga`).
- **Agregado:** la carga. Reconstruye su estado con sus eventos, valida las reglas (RN-01 a RN-09) y, si todo está bien, emite eventos nuevos.
- **Evento:** un hecho en pasado que ya no se discute (`CargaDevuelta`). Lleva quién, cuándo, desde dónde y los datos del hecho.
- **Proyección:** una tabla pensada para leer rápido (la bandeja, el panel del DAP). Se puede borrar y reconstruir desde cero reproduciendo los eventos.

### Catálogo de eventos propuesto

| Evento | Quién lo genera | Datos (`payload`) |
| :--- | :--- | :--- |
| `CargaCreada` | Coord. de Posgrado | folio, posgrado, ciclo, generación, semestre, materias |
| `CargaEditada` | Coord. de Posgrado | materias o justificación nuevas (solo en Borrador) |
| `CargaEnviada` | Coord. de Posgrado | — |
| `VistoBuenoOtorgado` | Profesor, Coord. de Academia, Jefe | etapa, clave (profesor, academia o departamento), observaciones |
| `EtapaAvanzada` | Sistema, cuando ya aprobaron todos | de, a |
| `CargaAprobada` | DAP | observaciones |
| `CargaDevuelta` | Cualquier aprobador en turno | de, a, motivo (RN-04) |
| `RecordatorioEnviado` / `CargaEscalada` | Sistema (RF-07) | horas hábiles sin acción, destinatarios |
| `ProgramaSubido` | Coord. de Posgrado | materia, ciclo, profesor, archivo, versión 1 (queda en revisión de formato) |
| `ProgramaCorregido` | Coord. de Posgrado | nueva versión del archivo tras un rechazo |
| `FormatoProgramaAprobado` | DAP (RF-10) | versión, lista de verificación marcada |
| `FormatoProgramaRechazado` | DAP (RF-10) | versión, observaciones obligatorias |
| `SubidaRechazadaPorFormatoObsoleto` | Sistema (RF-10) | archivo, pie de página leído, formato vigente |
| `FormatoVigenteActualizado` | DAP (RF-11) | código, actualización anterior y nueva, emisión |
| `ProgramaDescargado` / `ExportacionRealizada` | Cualquier rol | qué y en qué formato |

Los nombres van en pasado y en lenguaje del proceso, no de la base de datos: `CargaDevuelta`, no `UpdateEstado`.

## 3. Event sourcing + sello encadenado

Cada evento guarda `sello = SHA-256(sello_anterior + contenido)`. Así se combinan dos garantías:

1. **Event sourcing** asegura que no hay cambio de estado sin evento.
2. **El sello encadenado** asegura que ningún evento se alteró, se borró ni se reordenó después.

En el borrador de esquema lo hace la propia base de datos:

- Un *trigger* `BEFORE INSERT` pone la hora del servidor, toma el sello del último evento y calcula el nuevo. La aplicación no puede inventar ni la hora ni el sello.
- Otro *trigger* rechaza `UPDATE`, `DELETE` y `TRUNCATE`, aunque alguien otorgue esos permisos por error.
- `verificar_cadena()` recorre todos los eventos y devuelve el primero que no cuadra.
- La tabla `anclas` guarda el último sello de cada día para enviarlo fuera de la base de datos. Así, reescribir toda la cadena también se detectaría.

**Lo probé en PostgreSQL 16** con [db/02_ejemplo.sql](db/02_ejemplo.sql):

- Inserté 6 eventos de una carga y la cadena salió íntegra.
- Un `UPDATE` normal falló con el mensaje "La tabla eventos solo admite INSERT (RNF-01)".
- Luego simulé a un administrador que desactiva los *triggers* (`session_replication_role = replica`) y cambia un comentario. `verificar_cadena()` respondió: *evento 3: el contenido no coincide con su sello*.

Ese último caso es justo para lo que sirve el sello: los permisos protegen contra la aplicación, el sello protege contra quien administra la base de datos.

## 4. Borrador de tablas

| Tabla | Para qué | ¿Se puede reconstruir? |
| :--- | :--- | :--- |
| `eventos` | Fuente de verdad: todos los hechos con su sello | No: es el original |
| `anclas` | Último sello de cada día, resguardado fuera | No |
| `proy_cargas` | Estado actual de cada carga (bandejas, panel DAP, RF-07) | Sí |
| `proy_carga_materias` | Materias, profesor, departamento y academia de cada carga | Sí |
| `proy_vistos_buenos` | Aprobaciones paralelas vigentes (profesores, academias, jefes) | Sí |
| `proy_programas` | Repositorio: versión vigente y estado de formato de cada programa (RF-10) | Sí |
| `proy_checkpoint` | Último evento aplicado por cada proyección | Sí |
| `instantaneas` | Estado de una carga en cierta versión, para no reproducir todo | Sí (opcional) |

Columnas clave de `eventos`: `secuencia` (orden global), `agregado_id` + `version` (orden dentro de la carga, con restricción única para evitar que dos personas aprueben la misma versión al mismo tiempo), `tipo`, `version_esquema`, `payload` (JSONB), `usuario_id`, `rol`, `ip_origen`, `fecha_hora_utc`, `sello_anterior` y `sello`. Todas las columnas de RNF-01 están ahí. `estado_anterior` y `estado_nuevo` viajan en el `payload` de los eventos de cambio de etapa.

Quedan fuera del event sourcing, como tablas normales con su propia auditoría: los catálogos (posgrados, materias, usuarios, academias, departamentos) y el calendario escolar (ciclos y días inhábiles). Cambian poco, y su historia no se usa para decidir el flujo.

## 5. Ventajas y costos (para discutir en el taller)

**Ventajas en este caso real**
- La auditoría es completa por construcción; no depende de que el programador recuerde registrar.
- Se puede responder "¿cómo estaba la carga el día X?" y "¿quién la tenía cuando venció la fecha límite?".
- Las vistas nuevas (por ejemplo, un reporte de Control Interno por centro) se construyen reproduciendo los eventos ya guardados, incluso de semestres pasados.
- Los tiempos de respuesta por etapa (RF-08) salen directo de los eventos.

**Costos**
- **Más piezas:** comandos, agregado, eventos y proyecciones, en lugar de un `UPDATE`.
- **Consistencia eventual:** si las proyecciones se actualizan aparte, la bandeja puede tardar un instante en reflejar una aprobación. Aquí conviene actualizarlas en la misma transacción, porque el volumen es bajo (unas 55 cargas por ciclo).
- **Los errores no se borran, se compensan:** una aprobación equivocada se corrige con un evento nuevo (`CargaDevuelta`), nunca editando el anterior. Es exactamente lo que pide la auditoría, pero hay que explicarlo a los usuarios.
- **Evolución del formato:** si cambia el `payload` de un evento, hay que versionarlo (`version_esquema`) y saber leer las versiones viejas.

**Recomendación:** usar event sourcing solo para el agregado **Carga** (y el repositorio de programas), con proyecciones actualizadas en la misma transacción y el sello encadenado en la base de datos. El resto del sistema queda como CRUD normal. Es un uso acotado del patrón, que da la mayor parte del beneficio con poca complejidad.

## 6. Ejercicios sugeridos para el taller

1. Ejecutar `db/01_eventos.sql` y `db/02_ejemplo.sql` en un PostgreSQL local y observar `verificar_cadena()`.
2. Alterar un evento con `session_replication_role = replica` y explicar por qué los permisos no bastan.
3. Escribir la proyección `proy_cargas`: una función que lea los eventos desde `proy_checkpoint` y actualice la tabla.
4. Agregar un evento nuevo (por ejemplo, `ProfesorSustituido`) sin romper las proyecciones existentes.
5. Responder con una consulta: ¿qué cargas estaban en "Jefes Depto" el 10 de diciembre de 2026?
