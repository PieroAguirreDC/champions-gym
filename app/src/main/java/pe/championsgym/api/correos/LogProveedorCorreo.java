package pe.championsgym.api.correos;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

@Component
@ConditionalOnProperty(name = "app.correo.proveedor", havingValue = "log", matchIfMissing = true)
public class LogProveedorCorreo implements ProveedorCorreo {

    private static final Logger log = LoggerFactory.getLogger(LogProveedorCorreo.class);

    @Override
    public void enviar(String destinatario, String asunto, String cuerpo) {
        log.info("CORREO_SIMULADO para={} asunto={}", destinatario, asunto);
    }
}