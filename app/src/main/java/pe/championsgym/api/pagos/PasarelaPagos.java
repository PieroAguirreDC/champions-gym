package pe.championsgym.api.pagos;

import java.math.BigDecimal;

// Puerto (arquitectura hexagonal): el modulo pagos no sabe que pasarela hay detras.
// Hoy el adaptador es MercadoPagoAdapter; cambiar de pasarela = escribir otro adaptador.
public interface PasarelaPagos {

    Preferencia crearPreferencia(Long pagoId, String descripcion, BigDecimal monto);

    PagoExterno consultarPago(String idExterno);

    // urlPago: pagina de la pasarela donde el socio paga.
    record Preferencia(String id, String urlPago) {
    }

    // estado: approved, rejected, pending... ; pagoId: nuestro id (external_reference).
    record PagoExterno(String id, String estado, Long pagoId) {
    }
}