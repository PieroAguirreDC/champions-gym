package pe.championsgym.api.pagos;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.jsonPath;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withServerError;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

import java.math.BigDecimal;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

import pe.championsgym.api.pagos.PasarelaPagos.PagoExterno;
import pe.championsgym.api.pagos.PasarelaPagos.Preferencia;

// Mercado Pago simulado: no se llama a internet.
class MercadoPagoAdapterTest {

    private MockRestServiceServer mercadoPago;
    private MercadoPagoAdapter adaptador;

    @BeforeEach
    void preparar() {
        RestClient.Builder builder = RestClient.builder();
        mercadoPago = MockRestServiceServer.bindTo(builder).build();
        adaptador = new MercadoPagoAdapter(builder, "TEST-token", "https://api.mercadopago.com", "https://gym.example");
    }

    @Test
    void creaLaPreferenciaConElWebhookDeCloudFront() {
        mercadoPago.expect(requestTo("https://api.mercadopago.com/checkout/preferences"))
                .andExpect(method(HttpMethod.POST))
                .andExpect(header("Authorization", "Bearer TEST-token"))
                .andExpect(jsonPath("$.external_reference").value("15"))
                .andExpect(jsonPath("$.notification_url").value("https://gym.example/api/pagos/webhook"))
                .andRespond(withSuccess("""
                        {"id": "pref-1", "init_point": "https://www.mercadopago.com.pe/checkout/v1/redirect?pref_id=pref-1"}
                        """, MediaType.APPLICATION_JSON));

        Preferencia preferencia = adaptador.crearPreferencia(15L, "Plan Mensual", new BigDecimal("120.00"));

        assertThat(preferencia.id()).isEqualTo("pref-1");
        assertThat(preferencia.urlPago()).contains("pref_id=pref-1");
        mercadoPago.verify();
    }

    @Test
    void reintentaSiMercadoPagoFalla() {
        mercadoPago.expect(requestTo("https://api.mercadopago.com/v1/payments/999")).andRespond(withServerError());
        mercadoPago.expect(requestTo("https://api.mercadopago.com/v1/payments/999"))
                .andRespond(withSuccess("""
                        {"id": 999, "status": "approved", "external_reference": "15", "otro_campo": true}
                        """, MediaType.APPLICATION_JSON));

        PagoExterno pago = adaptador.consultarPago("999");

        assertThat(pago.estado()).isEqualTo("approved");
        assertThat(pago.pagoId()).isEqualTo(15L);
        mercadoPago.verify();
    }
}