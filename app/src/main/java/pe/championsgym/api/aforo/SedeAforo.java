package pe.championsgym.api.aforo;

import java.time.LocalDateTime;

public record SedeAforo(Long id, String nombre, String ciudad, LocalDateTime turno,
        int aforoMaximo, long ocupados, long disponibles) {

    static SedeAforo de(Sede sede, LocalDateTime turno, long ocupados) {
        return new SedeAforo(sede.getId(), sede.getNombre(), sede.getCiudad(), turno,
                sede.getAforoMaximo(), ocupados, Math.max(0, sede.getAforoMaximo() - ocupados));
    }
}