package pe.championsgym.api.correos;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

import software.amazon.awssdk.services.sesv2.SesV2Client;

@Component
@ConditionalOnProperty(name = "app.correo.proveedor", havingValue = "ses")
public class SesProveedorCorreo implements ProveedorCorreo {

    private final SesV2Client ses = SesV2Client.create(); 
    private final String remitente;

    public SesProveedorCorreo(@Value("${app.correo.remitente}") String remitente) {
        this.remitente = remitente;
    }

    @Override
    public void enviar(String destinatario, String asunto, String cuerpo) {
        ses.sendEmail(correo -> correo
                .fromEmailAddress(remitente)
                .destination(d -> d.toAddresses(destinatario))
                .content(c -> c.simple(m -> m
                        .subject(s -> s.data(asunto).charset("UTF-8"))
                        .body(b -> b.text(t -> t.data(cuerpo).charset("UTF-8"))))));
    }
}