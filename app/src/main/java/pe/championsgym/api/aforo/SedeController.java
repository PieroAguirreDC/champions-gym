package pe.championsgym.api.aforo;

import java.time.LocalDateTime;
import java.util.List;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/sedes")
public class SedeController {

    private final AforoService servicio;

    public SedeController(AforoService servicio) {
        this.servicio = servicio;
    }

    // GET /api/sedes: sedes con su aforo del turno actual (pagina de inicio).
    @GetMapping
    public List<SedeAforo> listar() {
        return servicio.listarSedes();
    }

    // GET /api/sedes/1/aforo?fechaHora=2026-11-20T18:00:00
    @GetMapping("/{id}/aforo")
    public SedeAforo aforo(@PathVariable Long id,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime fechaHora) {
        return servicio.aforo(id, fechaHora);
    }
}