package pe.championsgym.api.aforo;

import java.time.LocalDateTime;
import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ReservaRepository extends JpaRepository<Reserva, Long> {

    long countBySedeIdAndFechaHora(Long sedeId, LocalDateTime fechaHora);

    boolean existsBySocioIdAndFechaHora(Long socioId, LocalDateTime fechaHora);

    List<Reserva> findBySocioIdAndFechaHoraGreaterThanEqualOrderByFechaHora(Long socioId, LocalDateTime desde);

    @Query("select r.sedeId as sedeId, count(r) as ocupados from Reserva r where r.fechaHora = :turno group by r.sedeId")
    List<OcupacionSede> contarPorSede(@Param("turno") LocalDateTime turno);
}