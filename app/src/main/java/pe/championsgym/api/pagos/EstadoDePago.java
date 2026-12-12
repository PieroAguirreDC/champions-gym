package pe.championsgym.api.pagos;

import java.math.BigDecimal;

public record EstadoDePago(Long id, EstadoPago estado, String plan, BigDecimal monto) {
}