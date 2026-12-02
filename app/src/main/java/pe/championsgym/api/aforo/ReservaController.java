package pe.championsgym.api.aforo;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import pe.championsgym.api.comun.SesionSocio;

@RestController
@RequestMapping("/reservas")
public class ReservaController {

    private final AforoService servicio;

    public ReservaController(AforoService servicio) {
        this.servicio = servicio;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ReservaRespuesta reservar(@Valid @RequestBody NuevaReserva datos, HttpServletRequest request) {
        return servicio.reservar(SesionSocio.socioActual(request), datos);
    }

    @GetMapping("/mias")
    public List<ReservaRespuesta> mias(HttpServletRequest request) {
        return servicio.misReservas(SesionSocio.socioActual(request));
    }
}