package pe.championsgym.api.suscripciones;

import jakarta.validation.constraints.NotBlank;

public record Credenciales(
        @NotBlank(message = "es obligatorio") String email,
        @NotBlank(message = "es obligatoria") String password) {
}