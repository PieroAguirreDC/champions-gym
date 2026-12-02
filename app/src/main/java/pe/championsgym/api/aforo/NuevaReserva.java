package pe.championsgym.api.aforo;

import java.time.LocalDateTime;

import jakarta.validation.constraints.NotNull;

public record NuevaReserva(
        @NotNull(message = "es obligatoria") Long sedeId,
        @NotNull(message = "es obligatoria") LocalDateTime fechaHora) {
}