package pe.championsgym.api.pagos;

import java.math.BigDecimal;
import java.time.OffsetDateTime;

import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(schema = "pagos", name = "pago")
public class Pago {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    private Long socioId;
    private Long planId;
    private BigDecimal monto;

    @Enumerated(EnumType.STRING)
    private EstadoPago estado;

    private String preferenciaId;
    private String mpPagoId;
    private OffsetDateTime creadoEn;
    private OffsetDateTime actualizadoEn;

    protected Pago() {
    }

    public Pago(Long socioId, Long planId, BigDecimal monto) {
        this.socioId = socioId;
        this.planId = planId;
        this.monto = monto;
        this.estado = EstadoPago.PENDIENTE;
        this.creadoEn = OffsetDateTime.now();
        this.actualizadoEn = this.creadoEn;
    }

    public void asignarPreferencia(String preferenciaId) {
        this.preferenciaId = preferenciaId;
    }

    public boolean estaCerrado() {
        return estado != EstadoPago.PENDIENTE;
    }

    public void aprobar(String mpPagoId) {
        cerrar(EstadoPago.APROBADO, mpPagoId);
    }

    public void rechazar(String mpPagoId) {
        cerrar(EstadoPago.RECHAZADO, mpPagoId);
    }

    private void cerrar(EstadoPago nuevo, String mpPagoId) {
        this.estado = nuevo;
        this.mpPagoId = mpPagoId;
        this.actualizadoEn = OffsetDateTime.now();
    }

    public Long getId() {
        return id;
    }

    public Long getSocioId() {
        return socioId;
    }

    public Long getPlanId() {
        return planId;
    }

    public BigDecimal getMonto() {
        return monto;
    }

    public EstadoPago getEstado() {
        return estado;
    }
}
