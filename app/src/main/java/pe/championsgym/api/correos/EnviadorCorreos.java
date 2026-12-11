package pe.championsgym.api.correos;

import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
public class EnviadorCorreos {

    static final int MAXIMO_POR_SEGUNDO = 14;
    static final int MAXIMO_INTENTOS = 5;
    private static final Logger log = LoggerFactory.getLogger(EnviadorCorreos.class);

    private final CorreoPendienteRepository correos;
    private final ProveedorCorreo proveedor;

    public EnviadorCorreos(CorreoPendienteRepository correos, ProveedorCorreo proveedor) {
        this.correos = correos;
        this.proveedor = proveedor;
    }

    @Scheduled(fixedDelay = 1000)
    @Transactional
    public void enviarPendientes() {
        if (!correos.tomarTurno()) {
            return;
        }
        long inicio = System.currentTimeMillis();
        if (enviarLote() > 0) {
            esperar(1000 - (System.currentTimeMillis() - inicio));
        }
    }

    int enviarLote() {
        List<CorreoPendiente> lote = correos.siguientes(MAXIMO_POR_SEGUNDO);
        for (CorreoPendiente correo : lote) {
            try {
                proveedor.enviar(correo.getDestinatario(), correo.getAsunto(), correo.getCuerpo());
                correo.marcarEnviado();
                log.info("CORREO_ENVIADO correoId={}", correo.getId());
            } catch (RuntimeException e) {
                correo.registrarFallo(MAXIMO_INTENTOS);
                log.warn("CORREO_FALLIDO correoId={} intento={} error={}", correo.getId(), correo.getIntentos(), e.getMessage());
            }
        }
        return lote.size();
    }

    private static void esperar(long milisegundos) {
        if (milisegundos <= 0) {
            return;
        }
        try {
            Thread.sleep(milisegundos);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }
}