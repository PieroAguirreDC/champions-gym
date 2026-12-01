CREATE SCHEMA IF NOT EXISTS aforo;

CREATE TABLE aforo.sede (
    id           BIGSERIAL    PRIMARY KEY,
    nombre       VARCHAR(100) NOT NULL UNIQUE,
    ciudad       VARCHAR(60)  NOT NULL,
    aforo_maximo INTEGER      NOT NULL CHECK (aforo_maximo > 0)
);

CREATE TABLE aforo.reserva (
    id         BIGSERIAL   PRIMARY KEY,
    sede_id    BIGINT      NOT NULL REFERENCES aforo.sede (id),
    socio_id   BIGINT      NOT NULL,  
    fecha_hora TIMESTAMP   NOT NULL,  
    creada_en  TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT reserva_socio_turno_unica UNIQUE (socio_id, fecha_hora)
);

--RNF14: contar los ocupados de una sede en un turno usa este indice
CREATE INDEX reserva_sede_turno_idx ON aforo.reserva (sede_id, fecha_hora);

--Aforos de ejemplo
INSERT INTO aforo.sede (nombre, ciudad, aforo_maximo) VALUES
    ('Champion''s Gym Trujillo', 'Trujillo', 120),
    ('Champion''s Gym Chiclayo', 'Chiclayo', 100);