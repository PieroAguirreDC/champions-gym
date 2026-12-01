package pe.championsgym.api.aforo;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import jakarta.persistence.LockModeType;

public interface SedeRepository extends JpaRepository<Sede, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select s from Sede s where s.id = :id")
    Optional<Sede> bloquear(@Param("id") Long id);
}