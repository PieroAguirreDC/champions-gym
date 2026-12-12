package pe.championsgym.api.comun;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

// Solo se entra por CloudFront (y su WAF): CloudFront agrega el header secreto X-Origin-Verify.
// Si alguien llama directo a la URL de API Gateway, recibe 403.
@Component
@Order(Ordered.HIGHEST_PRECEDENCE)
public class OriginVerifyFilter extends OncePerRequestFilter {

    static final String HEADER = "X-Origin-Verify";

    private final byte[] secreto;

    public OriginVerifyFilter(@Value("${app.origin-verify:}") String secreto) {
        this.secreto = secreto.getBytes(StandardCharsets.UTF_8);
    }

    // Sin secreto (local y pruebas) no se filtra. El health check de ECS (/actuator) entra directo a la tarea.
    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return secreto.length == 0 || request.getRequestURI().startsWith(request.getContextPath() + "/actuator");
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain cadena)
            throws ServletException, IOException {
        String recibido = request.getHeader(HEADER);
        if (recibido != null && MessageDigest.isEqual(recibido.getBytes(StandardCharsets.UTF_8), secreto)) {
            cadena.doFilter(request, response);
            return;
        }
        response.setStatus(HttpServletResponse.SC_FORBIDDEN);
        response.setContentType("application/json");
        response.getWriter().write("{\"mensaje\": \"Acceso solo a traves de la web del gimnasio\"}");
    }
}