package pe.championsgym.api.correos;

import java.util.List;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface CorreoPendienteRepository extends JpaRepository<CorreoPendiente, Long> {

    @Query(value = "SELECT pg_try_advisory_xact_lock(4242)", nativeQuery = true)
    boolean tomarTurno();

    @Query(value = """
            SELECT * FROM correos.correo_pendiente
            WHERE estado = 'PENDIENTE'
            ORDER BY id
            LIMIT :limite
            FOR UPDATE SKIP LOCKED
            """, nativeQuery = true)
    List<CorreoPendiente> siguientes(@Param("limite") int limite);
}