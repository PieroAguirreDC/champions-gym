package pe.championsgym.api.suscripciones;

import java.time.LocalDate;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;

public interface MembresiaRepository extends JpaRepository<Membresia, Long> {

    // La membresia que termina mas tarde y sigue vigente.
    Optional<Membresia> findFirstBySocioIdAndFinGreaterThanEqualOrderByFinDesc(Long socioId, LocalDate hoy);
}