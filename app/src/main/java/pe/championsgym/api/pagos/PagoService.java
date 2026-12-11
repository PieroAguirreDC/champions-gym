package pe.championsgym.api.pagos;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.championsgym.api.comun.ErrorDeNegocio;
import pe.championsgym.api.comun.eventos.PagoAprobado;
import pe.championsgym.api.pagos.PasarelaPagos.PagoExterno;
import pe.championsgym.api.pagos.PasarelaPagos.Preferencia;
import pe.championsgym.api.suscripciones.MembresiaService;
import pe.championsgym.api.suscripciones.PlanRespuesta;
import pe.championsgym.api.suscripciones.SocioRespuesta;
import pe.championsgym.api.suscripciones.SocioService;

@Service
public class PagoService {

    private static final Logger log = LoggerFactory.getLogger(PagoService.class);

    private final PagoRepository pagos;
    private final PasarelaPagos pasarela;
    private final MembresiaService membresias;
    private final SocioService socios;
    private final ApplicationEventPublisher eventos;

    public PagoService(PagoRepository pagos, PasarelaPagos pasarela, MembresiaService membresias,
            SocioService socios, ApplicationEventPublisher eventos) {
        this.pagos = pagos;
        this.pasarela = pasarela;
        this.membresias = membresias;
        this.socios = socios;
        this.eventos = eventos;
    }

    @Transactional
    public InicioPago iniciar(Long socioId, Long planId) {
        PlanRespuesta plan = membresias.buscarPlan(planId);
        Pago pago = pagos.save(new Pago(socioId, plan.id(), plan.precio()));
        Preferencia preferencia = pasarela.crearPreferencia(pago.getId(), "Plan " + plan.nombre() + " - Champion's Gym", plan.precio());
        pago.asignarPreferencia(preferencia.id());
        log.info("PAGO_INICIADO pagoId={} socioId={} plan={}", pago.getId(), socioId, plan.nombre());
        return new InicioPago(pago.getId(), preferencia.urlPago());
    }

    // Aviso (webhook) de Mercado Pago. No se confia en el aviso: se consulta el pago a Mercado Pago.
    // Si el aviso llega repetido, el pago ya esta cerrado y no se hace nada (RNF 3).
    @Transactional
    public void procesarAviso(String idExterno) {
        PagoExterno externo = pasarela.consultarPago(idExterno);
        Pago pago = externo.pagoId() == null ? null : pagos.bloquear(externo.pagoId()).orElse(null);
        if (pago == null) {
            log.warn("PAGO_DESCONOCIDO mpPagoId={}", idExterno);
            return;
        }
        if (pago.estaCerrado()) {
            log.info("PAGO_YA_REGISTRADO pagoId={} mpPagoId={}", pago.getId(), idExterno);
            return;
        }

        switch (externo.estado()) {
            case "approved" -> {
                pago.aprobar(externo.id());
                membresias.activar(pago.getSocioId(), pago.getPlanId());
                SocioRespuesta socio = socios.buscar(pago.getSocioId());
                eventos.publishEvent(new PagoAprobado(pago.getId(), socio.id(), socio.nombre(), socio.email(),
                        membresias.buscarPlan(pago.getPlanId()).nombre(), pago.getMonto()));
                log.info("PAGO_APROBADO pagoId={} mpPagoId={}", pago.getId(), externo.id());
            }
            case "rejected", "cancelled" -> {
                pago.rechazar(externo.id());
                log.info("PAGO_RECHAZADO pagoId={} mpPagoId={}", pago.getId(), externo.id());
            }
            // pending, in_process...: Mercado Pago volvera a avisar cuando cambie.
            default -> log.info("PAGO_EN_PROCESO pagoId={} estado={}", pago.getId(), externo.estado());
        }
    }

    @Transactional(readOnly = true)
    public EstadoDePago consultar(Long socioId, Long pagoId) {
        Pago pago = pagos.findById(pagoId)
                .filter(p -> p.getSocioId().equals(socioId))
                .orElseThrow(() -> ErrorDeNegocio.noEncontrado("Pago no encontrado"));
        return new EstadoDePago(pago.getId(), pago.getEstado(), membresias.buscarPlan(pago.getPlanId()).nombre(), pago.getMonto());
    }
}