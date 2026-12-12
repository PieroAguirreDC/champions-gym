package pe.championsgym.api.correos;

import java.time.OffsetDateTime;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(schema = "correos", name = "correo_pendiente")
public class CorreoPendiente {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private String destinatario;
    private String asunto;
    private String cuerpo;
    private String estado;
    private Integer intentos;
    private OffsetDateTime creadoEn;
    private OffsetDateTime enviadoEn;

    protected CorreoPendiente() {
    }

    public CorreoPendiente(String destinatario, String asunto, String cuerpo) {
        this.destinatario = destinatario;
        this.asunto = asunto;
        this.cuerpo = cuerpo;
        this.estado = "PENDIENTE";
        this.intentos = 0;
        this.creadoEn = OffsetDateTime.now();
    }

    public void marcarEnviado() {
        this.estado = "ENVIADO";
        this.intentos++;
        this.enviadoEn = OffsetDateTime.now();
    }

    public void registrarFallo(int maximoIntentos) {
        this.intentos++;
        if (intentos >= maximoIntentos) {
            this.estado = "FALLIDO";
        }
    }

    public Long getId() {
        return id;
    }

    public String getDestinatario() {
        return destinatario;
    }

    public String getAsunto() {
        return asunto;
    }

    public String getCuerpo() {
        return cuerpo;
    }

    public String getEstado() {
        return estado;
    }

    public Integer getIntentos() {
        return intentos;
    }
}