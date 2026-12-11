package pe.championsgym.api.suscripciones;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.servlet.http.HttpServletRequest;
import pe.championsgym.api.comun.SesionSocio;

@RestController
public class MembresiaController {

    private final MembresiaService servicio;

    public MembresiaController(MembresiaService servicio) {
        this.servicio = servicio;
    }

    // GET /api/membresias/mia: plan y fechas de la membresia del socio logueado.
    @GetMapping("/membresias/mia")
    public MembresiaRespuesta mia(HttpServletRequest request) {
        return servicio.vigente(SesionSocio.socioActual(request));
    }
}