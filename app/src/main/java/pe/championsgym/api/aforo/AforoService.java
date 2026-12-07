package pe.championsgym.api.aforo;

import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.championsgym.api.comun.ErrorDeNegocio;

@Service
public class AforoService {

    static final ZoneId LIMA = ZoneId.of("America/Lima");
    private static final Logger log = LoggerFactory.getLogger(AforoService.class);

    private final SedeRepository sedes;
    private final ReservaRepository reservas;

    public AforoService(SedeRepository sedes, ReservaRepository reservas) {
        this.sedes = sedes;
        this.reservas = reservas;
    }

    // Turno actual: la hora en punto de Peru (las tareas Fargate corren en UTC).
    static LocalDateTime turnoActual() {
        return LocalDateTime.now(LIMA).truncatedTo(ChronoUnit.HOURS);
    }

    @Transactional(readOnly = true)
    public List<SedeAforo> listarSedes() {
        LocalDateTime turno = turnoActual();
        Map<Long, Long> ocupados = reservas.contarPorSede(turno).stream()
                .collect(Collectors.toMap(OcupacionSede::getSedeId, OcupacionSede::getOcupados));
        return sedes.findAll(Sort.by("id")).stream()
                .map(sede -> SedeAforo.de(sede, turno, ocupados.getOrDefault(sede.getId(), 0L)))
                .toList();
    }

    @Transactional(readOnly = true)
    public SedeAforo aforo(Long sedeId, LocalDateTime fechaHora) {
        Sede sede = sedes.findById(sedeId).orElseThrow(() -> ErrorDeNegocio.noEncontrado("Sede no encontrada"));
        LocalDateTime turno = fechaHora == null ? turnoActual() : fechaHora.truncatedTo(ChronoUnit.HOURS);
        return SedeAforo.de(sede, turno, reservas.countBySedeIdAndFechaHora(sedeId, turno));
    }

    @Transactional
    public ReservaRespuesta reservar(Long socioId, NuevaReserva datos) {
        LocalDateTime turno = datos.fechaHora().truncatedTo(ChronoUnit.HOURS);
        if (turno.isBefore(turnoActual())) {
            throw ErrorDeNegocio.invalido("Ese horario ya paso");
        }
        if (turno.isAfter(turnoActual().plusDays(7))) {
            throw ErrorDeNegocio.invalido("Solo puedes reservar hasta con 7 dias de anticipacion");
        }

        // Bloquea la sede: dos reservas simultaneas (aunque lleguen a tareas distintas) no pasan el aforo.
        Sede sede = sedes.bloquear(datos.sedeId()).orElseThrow(() -> ErrorDeNegocio.noEncontrado("Sede no encontrada"));
        if (reservas.existsBySocioIdAndFechaHora(socioId, turno)) {
            throw ErrorDeNegocio.conflicto("Ya tienes una reserva en ese horario");
        }
        if (reservas.countBySedeIdAndFechaHora(sede.getId(), turno) >= sede.getAforoMaximo()) {
            throw ErrorDeNegocio.conflicto("Aforo completo en " + sede.getNombre() + " para ese horario");
        }

        Reserva reserva = reservas.save(new Reserva(sede.getId(), socioId, turno));
        log.info("RESERVA_CREADA reservaId={} sedeId={} turno={}", reserva.getId(), sede.getId(), turno);
        return ReservaRespuesta.de(reserva, sede);
    }

    @Transactional(readOnly = true)
    public List<ReservaRespuesta> misReservas(Long socioId) {
        Map<Long, Sede> porId = sedes.findAll().stream().collect(Collectors.toMap(Sede::getId, sede -> sede));
        return reservas.findBySocioIdAndFechaHoraGreaterThanEqualOrderByFechaHora(socioId, turnoActual()).stream()
                .map(reserva -> ReservaRespuesta.de(reserva, porId.get(reserva.getSedeId())))
                .toList();
    }
}