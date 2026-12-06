-- =====================================================================
-- Borrador de esquema: almacén de eventos con sello encadenado
-- Sistema de Gestión y Aprobación de Carga Académica de Posgrado
-- PostgreSQL 15 o superior. Propuesta inicial, aún no es el diseño final.
-- =====================================================================
CREATE EXTENSION IF NOT EXISTS pgcrypto;          -- digest() para SHA-256

CREATE SCHEMA IF NOT EXISTS cargas;
SET search_path = cargas;

-- ---------------------------------------------------------------------
-- 1. Almacén de eventos (fuente de verdad, solo se agrega)
-- ---------------------------------------------------------------------
CREATE TABLE eventos (
    secuencia        bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, -- orden global
    agregado_tipo    text        NOT NULL CHECK (agregado_tipo IN ('carga','programa')),
    agregado_id      uuid        NOT NULL,              -- p. ej. la carga
    version          integer     NOT NULL CHECK (version > 0), -- 1, 2, 3… por agregado
    tipo             text        NOT NULL,              -- 'CargaCreada', 'VistoBuenoOtorgado'…
    version_esquema  smallint    NOT NULL DEFAULT 1,    -- versión del formato del payload
    payload          jsonb       NOT NULL,              -- datos propios del evento
    usuario_id       text        NOT NULL,              -- 'sistema' para RF-07
    rol              text        NOT NULL,
    ip_origen        inet,                              -- la pone el servidor
    fecha_hora_utc   timestamptz NOT NULL DEFAULT now(),-- la pone el servidor
    sello_anterior   bytea       NOT NULL,              -- sello del evento previo
    sello            bytea       NOT NULL,              -- SHA-256 de este evento
    UNIQUE (agregado_id, version)                       -- control de concurrencia optimista
);
CREATE INDEX eventos_agregado ON eventos (agregado_id, version);
CREATE INDEX eventos_tipo     ON eventos (tipo, fecha_hora_utc);

-- Texto canónico que se sella: cualquier cambio en un campo cambia el sello.
CREATE FUNCTION contenido_canonico(e eventos) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
  SELECT concat_ws('|',
    encode(e.sello_anterior,'hex'), e.secuencia, e.agregado_tipo, e.agregado_id,
    e.version, e.tipo, e.version_esquema, e.payload::text, e.usuario_id, e.rol,
    coalesce(host(e.ip_origen),''),
    to_char(e.fecha_hora_utc AT TIME ZONE 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'))
$$;

-- Al insertar: el servidor fija la hora, toma el sello anterior y calcula el nuevo.
CREATE FUNCTION sellar_evento() RETURNS trigger
LANGUAGE plpgsql AS $$
DECLARE previo bytea;
BEGIN
  PERFORM pg_advisory_xact_lock(hashtext('cargas.eventos'));   -- un eslabón a la vez
  SELECT sello INTO previo FROM cargas.eventos ORDER BY secuencia DESC LIMIT 1;
  NEW.fecha_hora_utc := now();
  NEW.sello_anterior := coalesce(previo, '\x00'::bytea);
  NEW.sello := public.digest(cargas.contenido_canonico(NEW), 'sha256');
  RETURN NEW;
END $$;
CREATE TRIGGER eventos_sellar BEFORE INSERT ON eventos
  FOR EACH ROW EXECUTE FUNCTION sellar_evento();

-- Nadie modifica ni borra eventos, ni siquiera con permisos de más.
CREATE FUNCTION prohibir_cambios() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'La tabla eventos solo admite INSERT (RNF-01)';
END $$;
CREATE TRIGGER eventos_sin_update BEFORE UPDATE OR DELETE ON eventos
  FOR EACH ROW EXECUTE FUNCTION prohibir_cambios();
CREATE TRIGGER eventos_sin_truncate BEFORE TRUNCATE ON eventos
  FOR EACH STATEMENT EXECUTE FUNCTION prohibir_cambios();

-- Verificación: devuelve el primer evento cuyo sello no cuadra (vacío = íntegra).
CREATE FUNCTION verificar_cadena()
RETURNS TABLE (secuencia bigint, motivo text)
LANGUAGE plpgsql STABLE AS $$
DECLARE e cargas.eventos; previo bytea := '\x00'::bytea;
BEGIN
  FOR e IN SELECT * FROM cargas.eventos ORDER BY eventos.secuencia LOOP
    IF e.sello_anterior <> previo THEN
      secuencia := e.secuencia; motivo := 'falta o se reordenó un evento previo'; RETURN NEXT; RETURN;
    END IF;
    IF e.sello <> public.digest(cargas.contenido_canonico(e),'sha256') THEN
      secuencia := e.secuencia; motivo := 'el contenido no coincide con su sello'; RETURN NEXT; RETURN;
    END IF;
    previo := e.sello;
  END LOOP;
END $$;

-- Ancla diaria: el último sello del día se copia fuera de la base de datos.
CREATE TABLE anclas (
    fecha            date PRIMARY KEY,
    secuencia        bigint NOT NULL REFERENCES eventos,
    sello            bytea  NOT NULL,
    enviado_a        text   NOT NULL          -- p. ej. correo de Control Interno
);

-- ---------------------------------------------------------------------
-- 2. Proyecciones (vistas de lectura, se pueden borrar y reconstruir)
-- ---------------------------------------------------------------------
CREATE TABLE proy_cargas (
    carga_id         uuid PRIMARY KEY,
    folio            text   NOT NULL UNIQUE,
    posgrado_id      text   NOT NULL,
    ciclo            text   NOT NULL,             -- 'EJ27'
    generacion       text   NOT NULL,             -- ciclo de inicio, 'EJ27'
    semestre         smallint NOT NULL,
    estado           smallint NOT NULL,           -- 0 Borrador … 7 Aprobada
    justificacion    text,
    entro_estado_utc timestamptz NOT NULL,        -- para RF-07 y RF-08
    aprobada_utc     timestamptz,
    version          integer NOT NULL,            -- último evento aplicado
    UNIQUE (posgrado_id, ciclo, generacion)
);
CREATE TABLE proy_carga_materias (
    carga_id         uuid REFERENCES proy_cargas ON DELETE CASCADE,
    renglon          smallint,
    clave_materia    text NOT NULL,
    profesor_id      text NOT NULL,
    departamento_id  text NOT NULL,               -- el del profesor (RN-05)
    academia_id      text NOT NULL,
    idioma           text NOT NULL,
    funcion          text NOT NULL,
    tutoral          boolean NOT NULL,
    num_alumnos      smallint NOT NULL,
    PRIMARY KEY (carga_id, renglon)
);
CREATE TABLE proy_vistos_buenos (                 -- aprobaciones paralelas vigentes
    carga_id         uuid REFERENCES proy_cargas ON DELETE CASCADE,
    etapa            smallint NOT NULL,           -- 1 profesores, 2 academias, 3 jefes
    clave            text     NOT NULL,           -- profesor, academia o departamento
    aprobador_id     text     NOT NULL,
    fecha_utc        timestamptz NOT NULL,
    PRIMARY KEY (carga_id, etapa, clave)
);
-- Hasta qué evento llegó cada proyección (para reanudar o reconstruir).
CREATE TABLE proy_programas (                     -- repositorio (RN-06, RF-10)
    programa_id      uuid PRIMARY KEY,             -- = agregado_id de tipo 'programa'
    clave_materia    text NOT NULL,
    ciclo            text NOT NULL,
    profesor_id      text NOT NULL,
    version          smallint NOT NULL,            -- sube con cada ProgramaCorregido
    archivo_url      text NOT NULL,
    estado_formato   text NOT NULL CHECK (estado_formato IN ('en_revision','aprobado','rechazado')),
    observaciones    text,
    revisado_por     text,
    revisado_en      timestamptz,
    UNIQUE (clave_materia, ciclo, profesor_id)
);
CREATE TABLE proy_checkpoint (
    proyeccion       text PRIMARY KEY,
    ultima_secuencia bigint NOT NULL DEFAULT 0
);

-- Instantánea opcional para no reproducir cargas con muchos eventos.
CREATE TABLE instantaneas (
    agregado_id      uuid,
    version          integer,
    estado           jsonb NOT NULL,
    PRIMARY KEY (agregado_id, version)
);

-- ---------------------------------------------------------------------
-- 3. Permisos: la aplicación agrega y lee; Control Interno solo lee.
-- ---------------------------------------------------------------------
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='app_cargas') THEN CREATE ROLE app_cargas; END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='auditor')    THEN CREATE ROLE auditor;    END IF;
END $$;
REVOKE ALL ON ALL TABLES IN SCHEMA cargas FROM PUBLIC;
GRANT USAGE ON SCHEMA cargas TO app_cargas, auditor;
GRANT SELECT, INSERT ON eventos TO app_cargas;
GRANT SELECT, INSERT, UPDATE, DELETE ON proy_cargas, proy_carga_materias, proy_vistos_buenos, proy_programas, proy_checkpoint, instantaneas TO app_cargas;
GRANT SELECT ON ALL TABLES IN SCHEMA cargas TO auditor;
GRANT EXECUTE ON FUNCTION verificar_cadena() TO auditor;
