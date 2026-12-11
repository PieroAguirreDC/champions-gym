-- Modulo pagos: cada intento de pago con Mercado Pago.
CREATE SCHEMA IF NOT EXISTS pagos;

CREATE TABLE pagos.pago (
    id             BIGSERIAL     PRIMARY KEY,
    socio_id       BIGINT        NOT NULL,  -- modulo suscripciones
    plan_id        BIGINT        NOT NULL,  -- modulo suscripciones
    monto          NUMERIC(8, 2) NOT NULL CHECK (monto > 0),
    estado         VARCHAR(20)   NOT NULL,  -- PENDIENTE, APROBADO, RECHAZADO
    preferencia_id VARCHAR(80),
    mp_pago_id     VARCHAR(40)   UNIQUE,    -- RNF 3: un pago de Mercado Pago se registra una sola vez
    creado_en      TIMESTAMPTZ   NOT NULL DEFAULT now(),
    actualizado_en TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE INDEX pago_socio_idx ON pagos.pago (socio_id);