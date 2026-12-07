package pe.championsgym.api.aforo;

import java.time.LocalDateTime;
import java.time.OffsetDateTime;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(schema = "aforo", name = "reserva")
public class Reserva {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long sedeId;
    private Long socioId;
    private LocalDateTime fechaHora;
    private OffsetDateTime creadaEn;

    protected Reserva() {
    }

    public Reserva(Long sedeId, Long socioId, LocalDateTime fechaHora) {
        this.sedeId = sedeId;
        this.socioId = socioId;
        this.fechaHora = fechaHora;
        this.creadaEn = OffsetDateTime.now();
    }

    public Long getId() {
        return id;
    }

    public Long getSedeId() {
        return sedeId;
    }

    public Long getSocioId() {
        return socioId;
    }

    public LocalDateTime getFechaHora() {
        return fechaHora;
    }
}