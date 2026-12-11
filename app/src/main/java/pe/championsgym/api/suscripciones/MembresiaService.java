package pe.championsgym.api.suscripciones;

import java.time.LocalDate;
import java.time.ZoneId;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.championsgym.api.comun.ErrorDeNegocio;

// Lo que el modulo suscripciones ofrece a otros modulos (pagos lo usa).
@Service
public class MembresiaService {

    private static final ZoneId LIMA = ZoneId.of("America/Lima");

    private final MembresiaRepository membresias;
    private final PlanRepository planes;

    public MembresiaService(MembresiaRepository membresias, PlanRepository planes) {
        this.membresias = membresias;
        this.planes = planes;
    }

    @Transactional(readOnly = true)
    public PlanRespuesta buscarPlan(Long planId) {
        return planes.findById(planId).map(PlanRespuesta::de)
                .orElseThrow(() -> ErrorDeNegocio.noEncontrado("Plan no encontrado"));
    }

    // Si ya tiene una membresia vigente, la nueva empieza cuando termina la actual.
    @Transactional
    public void activar(Long socioId, Long planId) {
        Plan plan = planes.findById(planId).orElseThrow(() -> ErrorDeNegocio.noEncontrado("Plan no encontrado"));
        LocalDate hoy = LocalDate.now(LIMA);
        LocalDate inicio = membresias.findFirstBySocioIdAndFinGreaterThanEqualOrderByFinDesc(socioId, hoy)
                .map(actual -> actual.getFin().plusDays(1))
                .orElse(hoy);
        membresias.save(new Membresia(socioId, planId, inicio, inicio.plusMonths(plan.getMeses())));
    }

    @Transactional(readOnly = true)
    public MembresiaRespuesta vigente(Long socioId) {
        Membresia membresia = membresias.findFirstBySocioIdAndFinGreaterThanEqualOrderByFinDesc(socioId, LocalDate.now(LIMA))
                .orElseThrow(() -> ErrorDeNegocio.noEncontrado("No tienes una membresia vigente"));
        return new MembresiaRespuesta(buscarPlan(membresia.getPlanId()).nombre(), membresia.getInicio(), membresia.getFin());
    }
}