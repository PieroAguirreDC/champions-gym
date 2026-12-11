package pe.championsgym.api.pagos;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.event.ApplicationEvents;
import org.springframework.test.context.event.RecordApplicationEvents;
import org.springframework.transaction.annotation.Transactional;

import pe.championsgym.api.comun.eventos.PagoAprobado;
import pe.championsgym.api.pagos.PasarelaPagos.PagoExterno;
import pe.championsgym.api.pagos.PasarelaPagos.Preferencia;
import pe.championsgym.api.suscripciones.MembresiaService;
import pe.championsgym.api.suscripciones.RegistroSocio;
import pe.championsgym.api.suscripciones.SocioService;

// Contra PostgreSQL, con Mercado Pago simulado. Al terminar se deshacen los cambios.
@SpringBootTest
@Transactional
@RecordApplicationEvents
class PagosIntegracionTest {

    @Autowired
    private PagoService pagos;

    @Autowired
    private SocioService socios;

    @Autowired
    private MembresiaService membresias;

    @Autowired
    private ApplicationEvents eventos;

    @MockitoBean
    private PasarelaPagos pasarela;

    @Test
    void unPagoAprobadoSeRegistraUnaSolaVez() {
        Long socioId = socios.registrar(new RegistroSocio("Luis Rojas", "luis" + System.nanoTime() + "@correo.com",
                String.format("%08d", Math.floorMod(System.nanoTime(), 100_000_000L)), "clave12345")).id();
        when(pasarela.crearPreferencia(anyLong(), anyString(), any())).thenReturn(new Preferencia("pref-1", "https://mp/pagar"));

        InicioPago inicio = pagos.iniciar(socioId, 1L);
        when(pasarela.consultarPago("999")).thenReturn(new PagoExterno("999", "approved", inicio.pagoId()));

        // Mercado Pago avisa dos veces el mismo pago.
        pagos.procesarAviso("999");
        pagos.procesarAviso("999");

        assertThat(pagos.consultar(socioId, inicio.pagoId()).estado()).isEqualTo(EstadoPago.APROBADO);
        assertThat(membresias.vigente(socioId).plan()).isEqualTo("Mensual");
        assertThat(eventos.stream(PagoAprobado.class)).hasSize(1);
    }
}