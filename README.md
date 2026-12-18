# Cargas Académicas de Posgrado: prototipo (Fase 1, piloto)

Prototipo navegable para digitalizar la captura, la aprobación multinivel y la consulta de la carga académica semestral de posgrado, que hoy se hace con hojas de cálculo (formato DO-PL-FO-04) y oficios.

Los requerimientos están en [docs/SRS.md](docs/SRS.md) (versión 1.7).

## Ejecutarlo con Docker

```bash
docker compose up --build -d
```

Abre http://localhost:8080. Para detenerlo: `docker compose down`.

Sin Compose:

```bash
docker build -t cargas-academicas-prototipo .
docker run -d --rm -p 8080:80 cargas-academicas-prototipo
```

Sin Docker basta con abrir `app/index.html` en un navegador.

## Cómo probarlo

Usa el selector **Ver como** de la parte superior para entrar con cualquiera de los roles de ejemplo:

| Rol | Qué puede hacer |
| :--- | :--- |
| Coordinador de Posgrado | Sube programas al repositorio, captura la carga de cada generación activa y la envía al flujo. Consulta el historial de generaciones. |
| Coordinador de Academia | Uno por área académica; aprueba las materias de su academia antes de que la carga pase a los jefes. |
| Profesor | Da visto bueno a su materia. |
| Jefe de Departamento | Aprueba que su profesor imparta la materia asignada. |
| Secretario de Investigación, Decano | Aprueban por centro académico. |
| DAP | Panel de avance de los 26 posgrados contra la fecha límite (3 semanas antes del inicio de clases), historial de generaciones, visto bueno final y alertas de inactividad (48 y 72 h hábiles). |
| Control Escolar | Consulta las cargas aprobadas y exporta CSV o el formato en PDF. |
| Control Interno | Bitácora con sello encadenado, verificación de integridad y tiempos de respuesta por etapa. |

La vista **Supuestos y preguntas** lista lo confirmado, lo supuesto y lo que falta definir.

## Limitaciones del prototipo

- Es una sola página HTML con JavaScript, sin servidor ni base de datos. Los datos se guardan en el `localStorage` de cada navegador y se pueden restablecer desde **Supuestos y preguntas**.
- No hay autenticación: el selector de rol sustituye el inicio de sesión.
- El correo, la carga de archivos, el PDF y las descargas están simulados.
- Los usuarios y las claves de materia son ficticios. Las cuatro materias del primer semestre de la MITC toman encabezado, objetivo y unidades de los programas de ejemplo; el resto del contenido es ilustrativo.

## Estructura

```
app/index.html       prototipo completo
docs/SRS.md          especificación de requerimientos (v1.7)
docs/AUDITORIA.md    estrategia de auditoría (RNF-01)
docs/TRAZABILIDAD_REQUERIMIENTOS.md  evolución del SRS y registro para el caso de estudio
docs/EVENT_SOURCING.md propuesta de event sourcing + sello encadenado
docs/db/             borrador SQL (PostgreSQL 16) del almacén de eventos
Dockerfile           imagen nginx que sirve app/
nginx.conf           configuración del servidor
docker-compose.yml   arranque local en el puerto 8080
```
