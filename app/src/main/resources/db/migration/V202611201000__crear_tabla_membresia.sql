-- Membresia: se activa cuando Mercado Pago aprueba el pago.
CREATE TABLE suscripciones.membresia (
    id       BIGSERIAL   PRIMARY KEY,
    socio_id BIGINT      NOT NULL REFERENCES suscripciones.socio (id),
    plan_id  BIGINT      NOT NULL REFERENCES suscripciones.plan (id),
    inicio   DATE        NOT NULL,
    fin      DATE        NOT NULL,
    CHECK (fin > inicio)
);

CREATE INDEX membresia_socio_idx ON suscripciones.membresia (socio_id, fin);