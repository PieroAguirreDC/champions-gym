package pe.championsgym.api.correos;

import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

import pe.championsgym.api.comun.eventos.PagoAprobado;
import pe.championsgym.api.comun.eventos.SocioRegistrado;

@Component
public class CorreosListener {

    private final CorreoPendienteRepository correos;

    public CorreosListener(CorreoPendienteRepository correos) {
        this.correos = correos;
    }

    @EventListener
    public void bienvenida(SocioRegistrado evento) {
        correos.save(new CorreoPendiente(evento.email(), "Bienvenido a Champion's Gym",
                "Hola " + evento.nombre() + ", tu cuenta ya esta lista. Elige tu plan y reserva tu turno en la web."));
    }

    @EventListener
    public void pagoAprobado(PagoAprobado evento) {
        correos.save(new CorreoPendiente(evento.email(), "Pago confirmado - Plan " + evento.plan(),
                "Hola " + evento.nombre() + ", recibimos tu pago de S/ " + evento.monto()
                        + ". Tu plan " + evento.plan() + " ya esta activo."));
    }
}