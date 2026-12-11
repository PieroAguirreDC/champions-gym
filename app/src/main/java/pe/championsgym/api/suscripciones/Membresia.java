package pe.championsgym.api.suscripciones;

import java.time.LocalDate;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(schema = "suscripciones", name = "membresia")
public class Membresia {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long socioId;
    private Long planId;
    private LocalDate inicio;
    private LocalDate fin;

    protected Membresia() {
    }

    public Membresia(Long socioId, Long planId, LocalDate inicio, LocalDate fin) {
        this.socioId = socioId;
        this.planId = planId;
        this.inicio = inicio;
        this.fin = fin;
    }

    public Long getPlanId() {
        return planId;
    }

    public LocalDate getInicio() {
        return inicio;
    }

    public LocalDate getFin() {
        return fin;
    }
}