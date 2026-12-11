CREATE SCHEMA IF NOT EXISTS correos;

CREATE TABLE correos.correo_pendiente (
    id           BIGSERIAL     PRIMARY KEY,
    destinatario VARCHAR(160)  NOT NULL,
    asunto       VARCHAR(160)  NOT NULL,
    cuerpo       VARCHAR(4000) NOT NULL,
    estado       VARCHAR(20)   NOT NULL,  -- PENDIENTE, ENVIADO, FALLIDO
    intentos     INTEGER       NOT NULL DEFAULT 0,
    creado_en    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    enviado_en   TIMESTAMPTZ
);

CREATE INDEX correo_pendiente_estado_idx ON correos.correo_pendiente (estado, id);