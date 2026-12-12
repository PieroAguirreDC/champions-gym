package pe.championsgym.api.pagos;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import pe.championsgym.api.comun.SesionSocio;

@RestController
@RequestMapping("/pagos")
public class PagoController {

    private final PagoService servicio;

    public PagoController(PagoService servicio) {
        this.servicio = servicio;
    }

    // POST /api/pagos {"planId": 1} -> devuelve la URL de Mercado Pago.
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public InicioPago iniciar(@Valid @RequestBody SolicitudPago solicitud, HttpServletRequest request) {
        return servicio.iniciar(SesionSocio.socioActual(request), solicitud.planId());
    }

    // Webhook: Mercado Pago -> CloudFront -> API Gateway -> esta tarea.
    // Responde 200 cuando ya registro el aviso; si falla (5xx), Mercado Pago reintenta (RNF 3).
    @PostMapping("/webhook")
    public void aviso(@RequestParam(name = "type", required = false) String type,
            @RequestParam(name = "topic", required = false) String topic,
            @RequestParam(name = "data.id", required = false) String dataId,
            @RequestParam(name = "id", required = false) String id,
            @RequestBody(required = false) Map<String, Object> cuerpo) {
        String tipo = type != null ? type : topic != null ? topic : texto(cuerpo, "type");
        String idPago = dataId != null ? dataId : idDelCuerpo(cuerpo) != null ? idDelCuerpo(cuerpo) : id;
        if ("payment".equals(tipo) && idPago != null) {
            servicio.procesarAviso(idPago);
        }
    }

    @GetMapping("/{id}")
    public EstadoDePago consultar(@PathVariable Long id, HttpServletRequest request) {
        return servicio.consultar(SesionSocio.socioActual(request), id);
    }

    private static String texto(Map<String, Object> cuerpo, String campo) {
        return cuerpo == null || cuerpo.get(campo) == null ? null : String.valueOf(cuerpo.get(campo));
    }

    private static String idDelCuerpo(Map<String, Object> cuerpo) {
        return cuerpo != null && cuerpo.get("data") instanceof Map<?, ?> data && data.get("id") != null
                ? String.valueOf(data.get("id"))
                : null;
    }
}