package pe.championsgym.api.suscripciones;

import java.time.LocalDate;

public record MembresiaRespuesta(String plan, LocalDate inicio, LocalDate fin) {
}