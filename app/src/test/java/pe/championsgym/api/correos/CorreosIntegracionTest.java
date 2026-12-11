package pe.championsgym.api.correos;

import static org.assertj.core.api.Assertions.assertThat;

import java.math.BigDecimal;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.transaction.annotation.Transactional;

import pe.championsgym.api.comun.eventos.PagoAprobado;
import pe.championsgym.api.comun.eventos.SocioRegistrado;

@SpringBootTest
@Transactional
class CorreosIntegracionTest {

    @Autowired
    private ApplicationEventPublisher eventos;

    @Autowired
    private CorreoPendienteRepository correos;

    @Autowired
    private EnviadorCorreos enviador;

    @Test
    void losEventosDejanCorreosQueLuegoSeEnvian() {
        String email = "ana" + System.nanoTime() + "@correo.com";

        eventos.publishEvent(new SocioRegistrado(99L, "Ana", email));
        eventos.publishEvent(new PagoAprobado(5L, 99L, "Ana", email, "Mensual", new BigDecimal("120.00")));

        assertThat(correos.findAll()).filteredOn(c -> c.getDestinatario().equals(email))
                .hasSize(2)
                .allMatch(c -> c.getEstado().equals("PENDIENTE"));

        assertThat(enviador.enviarLote()).isGreaterThanOrEqualTo(2);

        assertThat(correos.findAll()).filteredOn(c -> c.getDestinatario().equals(email))
                .allMatch(c -> c.getEstado().equals("ENVIADO"));
    }

    @Test
    void despuesDeCincoFallosQuedaFallido() {
        CorreoPendiente correo = new CorreoPendiente("x@correo.com", "Asunto", "Cuerpo");
        for (int i = 0; i < EnviadorCorreos.MAXIMO_INTENTOS; i++) {
            correo.registrarFallo(EnviadorCorreos.MAXIMO_INTENTOS);
        }
        assertThat(correo.getEstado()).isEqualTo("FALLIDO");
    }
}