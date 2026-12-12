package pe.championsgym.api.pagos;

import jakarta.validation.constraints.NotNull;

public record SolicitudPago(@NotNull(message = "es obligatorio") Long planId) {
}