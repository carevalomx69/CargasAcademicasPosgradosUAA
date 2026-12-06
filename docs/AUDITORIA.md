# Estrategia de auditoría (RNF-01)

Cómo cubre el sistema la pista de auditoría inmutable, qué demuestra ya el prototipo y qué falta para producción.

## Qué se registra

Cada acción genera un registro con `usuario_id`, `rol`, `accion`, `estado_anterior`, `estado_nuevo`, `comentarios`, `fecha_hora_utc` e `ip_origen`:

- creación, edición y envío de la carga;
- vistos buenos, aprobaciones, rechazos y su motivo;
- carga y descarga de programas del repositorio;
- exportaciones de Control Escolar (CSV y PDF);
- recordatorios y escalamientos automáticos (usuario `sistema`).

## Cuatro capas de protección (producción)

1. **La aplicación no puede modificar la bitácora.** La tabla `auditoria` se escribe solo con `INSERT`. El usuario de base de datos de la aplicación no tiene permisos `UPDATE` ni `DELETE` (`REVOKE`), y un *trigger* rechaza cualquier intento aunque alguien los otorgue por error.
2. **Sello encadenado.** Cada registro guarda `sello = SHA-256(sello_anterior + contenido)`. Si alguien con acceso directo a la base de datos modifica o borra un registro, la cadena se rompe desde ese punto y la verificación lo señala.
3. **Datos que el usuario no controla.** La fecha y hora (UTC) y la IP de origen las toma el servidor de la petición, no el navegador. El usuario y el rol salen de la sesión autenticada (institucional), no de un selector.
4. **Separación de funciones y resguardo.** Control Interno tiene un rol de solo lectura. El último sello de cada día se guarda fuera de la base de datos (correo a Control Interno o un repositorio aparte), así que reescribir toda la cadena también se detectaría. Se respalda con la política de retención institucional.

## Qué demuestra el prototipo

- Toda acción del flujo queda registrada con los campos de RNF-01 y una columna `sello`.
- La vista **Auditoría** (Control Interno y DAP) no permite editar ni borrar.
- El panel **Integridad de la bitácora** recalcula la cadena en cada consulta. Con **Prueba de detección** se altera un registro sin recalcular su sello, y el sistema señala exactamente cuál fue.
- Tiempos de respuesta por etapa, calculados con los mismos registros.

## Límites del prototipo

- Los datos viven en el `localStorage` del navegador: cualquiera puede borrarlos. La inmutabilidad real depende de las capas 1 a 4 en el servidor.
- El sello usa una función hash rápida de JavaScript, no SHA-256.
- La IP es simulada y no hay inicio de sesión.

## Siguiente paso: event sourcing

La propuesta para producción que combina el sello encadenado con un almacén de eventos está en [EVENT_SOURCING.md](EVENT_SOURCING.md), con el borrador de tablas en [db/](db/).
