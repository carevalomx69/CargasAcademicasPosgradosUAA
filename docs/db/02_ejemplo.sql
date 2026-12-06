-- Ejemplo: vida de una carga contada como eventos y cómo comprobar la cadena.
SET search_path = cargas;

INSERT INTO eventos (agregado_tipo, agregado_id, version, tipo, payload, usuario_id, rol, ip_origen) VALUES
('carga','6f1c2a6e-0000-4000-8000-000000000001',1,'CargaCreada',
 '{"folio":"CA-EJ27-MITC-G27EJ-S1","posgrado":"MITC","ciclo":"EJ27","generacion":"EJ27","semestre":1,
   "materias":[{"clave":"MITC-101","profesor":"p1","departamento":"SI","academia":"AIS","num_alumnos":9},
               {"clave":"MITC-103","profesor":"p5","departamento":"SE","academia":"ASI","num_alumnos":9}]}',
 'c1','POSG','10.20.5.31'),
('carga','6f1c2a6e-0000-4000-8000-000000000001',2,'CargaEnviada','{}','c1','POSG','10.20.5.31'),
('carga','6f1c2a6e-0000-4000-8000-000000000001',3,'VistoBuenoOtorgado','{"etapa":1,"clave":"p1","observaciones":""}','p1','PROF','10.20.9.12'),
('carga','6f1c2a6e-0000-4000-8000-000000000001',4,'VistoBuenoOtorgado','{"etapa":1,"clave":"p5","observaciones":"De acuerdo"}','p5','PROF','10.20.9.40'),
('carga','6f1c2a6e-0000-4000-8000-000000000001',5,'EtapaAvanzada','{"de":1,"a":2}','sistema','SYS',NULL),
('carga','6f1c2a6e-0000-4000-8000-000000000001',6,'CargaDevuelta','{"de":2,"a":0,"motivo":"Falta el programa de MITC-103"}','a4','ACAD','10.20.7.8');

-- ¿Está íntegra la cadena? (sin filas = sí)
SELECT * FROM verificar_cadena();

-- Estado actual de la carga reproduciendo sus eventos: el último cambio de etapa manda.
SELECT agregado_id,
       count(*)                                                   AS eventos,
       (array_agg(tipo ORDER BY version DESC))[1]                 AS ultimo_evento,
       coalesce((array_agg((payload->>'a')::int ORDER BY version DESC)
                 FILTER (WHERE payload ? 'a'))[1], 1)             AS etapa_actual
FROM eventos WHERE agregado_id = '6f1c2a6e-0000-4000-8000-000000000001'
GROUP BY agregado_id;

-- Intentar corregir "a mano" un evento falla:
-- UPDATE eventos SET payload = '{}' WHERE secuencia = 3;   -- ERROR: solo admite INSERT
