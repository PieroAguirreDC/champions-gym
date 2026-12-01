package pe.championsgym.api.aforo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.LocalDateTime;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;

import pe.championsgym.api.comun.ErrorDeNegocio;

@SpringBootTest
@Transactional
class AforoServiceIntegracionTest {

    @Autowired
    private AforoService servicio;

    @Autowired
    private JdbcTemplate jdbc;

    @Test
    void listaLasDosSedes() {
        assertThat(servicio.listarSedes()).extracting(SedeAforo::ciudad).contains("Trujillo", "Chiclayo");
    }

    @Test
    void noPermiteSuperarElAforo() {
        Long sedeId = jdbc.queryForObject(
                "INSERT INTO aforo.sede (nombre, ciudad, aforo_maximo) VALUES ('Sede de prueba', 'Prueba', 1) RETURNING id",
                Long.class);
        LocalDateTime turno = AforoService.turnoActual().plusHours(2);

        servicio.reservar(1001L, new NuevaReserva(sedeId, turno));

        assertThatThrownBy(() -> servicio.reservar(1002L, new NuevaReserva(sedeId, turno)))
                .isInstanceOf(ErrorDeNegocio.class)
                .hasMessageContaining("Aforo completo");
        assertThat(servicio.aforo(sedeId, turno).disponibles()).isZero();
    }

    @Test
    void noPermiteReservarEnElPasado() {
        assertThatThrownBy(() -> servicio.reservar(1001L, new NuevaReserva(1L, AforoService.turnoActual().minusHours(1))))
                .isInstanceOf(ErrorDeNegocio.class)
                .hasMessage("Ese horario ya paso");
    }
}