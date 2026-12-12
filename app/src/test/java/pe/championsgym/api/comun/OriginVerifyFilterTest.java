package pe.championsgym.api.comun;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;

class OriginVerifyFilterTest {

    private final OriginVerifyFilter filtro = new OriginVerifyFilter("secreto-de-prueba");

    @Test
    void dejaPasarLoQueVieneDeCloudFront() throws Exception {
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/api/sedes");
        request.addHeader(OriginVerifyFilter.HEADER, "secreto-de-prueba");
        MockHttpServletResponse response = new MockHttpServletResponse();

        filtro.doFilter(request, response, new MockFilterChain());

        assertThat(response.getStatus()).isEqualTo(200);
    }

    @Test
    void bloqueaLaLlamadaDirectaAApiGateway() throws Exception {
        MockHttpServletResponse response = new MockHttpServletResponse();

        filtro.doFilter(new MockHttpServletRequest("GET", "/api/sedes"), response, new MockFilterChain());

        assertThat(response.getStatus()).isEqualTo(403);
    }

    @Test
    void elHealthCheckDeEcsNoNecesitaElHeader() throws Exception {
        MockHttpServletRequest request = new MockHttpServletRequest("GET", "/api/actuator/health/liveness");
        request.setContextPath("/api");
        MockHttpServletResponse response = new MockHttpServletResponse();

        filtro.doFilter(request, response, new MockFilterChain());

        assertThat(response.getStatus()).isEqualTo(200);
    }
}