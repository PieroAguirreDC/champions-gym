package pe.championsgym.api.aforo;

import java.time.LocalDateTime;

public record ReservaRespuesta(Long id, Long sedeId, String sede, LocalDateTime fechaHora) {

    static ReservaRespuesta de(Reserva reserva, Sede sede) {
        return new ReservaRespuesta(reserva.getId(), sede.getId(), sede.getNombre(), reserva.getFechaHora());
    }
}