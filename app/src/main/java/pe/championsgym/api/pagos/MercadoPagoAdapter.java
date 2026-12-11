package pe.championsgym.api.pagos;

import java.math.BigDecimal;
import java.net.http.HttpClient;
import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.function.Supplier;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.HttpServerErrorException;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;

import pe.championsgym.api.comun.ErrorDeNegocio;

// Adaptador de Mercado Pago (API REST). Sale a internet por el Internet Gateway.
@Component
public class MercadoPagoAdapter implements PasarelaPagos {

    private static final Logger log = LoggerFactory.getLogger(MercadoPagoAdapter.class);
    private static final int INTENTOS = 3;

    private final RestClient http;
    private final String accessToken;
    private final String urlPublica;

    @Autowired
    public MercadoPagoAdapter(@Value("${mercadopago.access-token:}") String accessToken,
            @Value("${mercadopago.url-api:https://api.mercadopago.com}") String urlApi,
            @Value("${app.url-publica:http://localhost:8081}") String urlPublica) {
        this(RestClient.builder().requestFactory(fabricaConTiempos()), accessToken, urlApi, urlPublica);
    }

    // Constructor para las pruebas (reciben un builder con un servidor simulado).
    MercadoPagoAdapter(RestClient.Builder builder, String accessToken, String urlApi, String urlPublica) {
        this.http = builder.baseUrl(urlApi).defaultHeader("Authorization", "Bearer " + accessToken).build();
        this.accessToken = accessToken;
        this.urlPublica = urlPublica;
    }

    @Override
    public Preferencia crearPreferencia(Long pagoId, String descripcion, BigDecimal monto) {
        verificarToken();
        String retorno = urlPublica + "/pago.html?pagoId=" + pagoId;
        Map<String, Object> cuerpo = Map.of(
                "items", List.of(Map.of("title", descripcion, "quantity", 1, "unit_price", monto, "currency_id", "PEN")),
                "external_reference", String.valueOf(pagoId),
                "notification_url", urlPublica + "/api/pagos/webhook",
                "back_urls", Map.of("success", retorno, "failure", retorno, "pending", retorno),
                "auto_return", "approved");

        PreferenciaMp respuesta = conReintentos("crear-preferencia", () -> http.post()
                .uri("/checkout/preferences")
                .header("X-Idempotency-Key", "pago-" + pagoId) // si se reintenta, Mercado Pago no la duplica
                .body(cuerpo)
                .retrieve()
                .body(PreferenciaMp.class));
        return new Preferencia(respuesta.id(), respuesta.initPoint());
    }

    @Override
    public PagoExterno consultarPago(String idExterno) {
        verificarToken();
        PagoMp pago = conReintentos("consultar-pago", () -> http.get()
                .uri("/v1/payments/{id}", idExterno)
                .retrieve()
                .body(PagoMp.class));
        return new PagoExterno(String.valueOf(pago.id()), pago.status(), aNumero(pago.externalReference()));
    }

    // RNF 3: si Mercado Pago falla (5xx, 429 o sin conexion) se reintenta 3 veces antes de rendirse.
    private <T> T conReintentos(String operacion, Supplier<T> llamada) {
        for (int intento = 1;; intento++) {
            try {
                return llamada.get();
            } catch (HttpServerErrorException | HttpClientErrorException.TooManyRequests | ResourceAccessException e) {
                if (intento == INTENTOS) {
                    log.error("MERCADOPAGO_ERROR operacion={} intentos={} error={}", operacion, intento, e.getMessage());
                    throw new ErrorDeNegocio(HttpStatus.SERVICE_UNAVAILABLE, "La pasarela de pagos no responde, intenta en unos minutos");
                }
                log.warn("MERCADOPAGO_REINTENTO operacion={} intento={}", operacion, intento);
                esperar(500L * intento);
            }
        }
    }

    private void verificarToken() {
        if (accessToken.isBlank()) {
            throw new ErrorDeNegocio(HttpStatus.SERVICE_UNAVAILABLE, "Los pagos no estan configurados");
        }
    }

    private static Long aNumero(String texto) {
        try {
            return Long.valueOf(texto);
        } catch (NumberFormatException | NullPointerException e) {
            return null;
        }
    }

    private static void esperar(long milisegundos) {
        try {
            Thread.sleep(milisegundos);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }

    private static JdkClientHttpRequestFactory fabricaConTiempos() {
        JdkClientHttpRequestFactory fabrica = new JdkClientHttpRequestFactory(
                HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(3)).build());
        fabrica.setReadTimeout(Duration.ofSeconds(10));
        return fabrica;
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    record PreferenciaMp(String id, @JsonProperty("init_point") String initPoint) {
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    record PagoMp(Long id, String status, @JsonProperty("external_reference") String externalReference) {
    }
}