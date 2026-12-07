package pe.championsgym.api.aforo;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDateTime;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import pe.championsgym.api.comun.ErrorDeNegocio;
import pe.championsgym.api.comun.SesionSocio;

@WebMvcTest(ReservaController.class)
class ReservaControllerTest {

    private static final String CUERPO = """
            {"sedeId": 1, "fechaHora": "2026-11-20T18:00:00"}
            """;

    @Autowired
    private MockMvc mvc;

    @MockitoBean
    private AforoService servicio;

    @Test
    void reservaConSesion() throws Exception {
        when(servicio.reservar(eq(7L), any()))
                .thenReturn(new ReservaRespuesta(1L, 1L, "Champion's Gym Trujillo", LocalDateTime.of(2026, 11, 20, 18, 0)));

        mvc.perform(post("/reservas").sessionAttr(SesionSocio.ATRIBUTO, 7L)
                .contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.sede").value("Champion's Gym Trujillo"));
    }

    @Test
    void aforoCompletoResponde409() throws Exception {
        when(servicio.reservar(eq(7L), any())).thenThrow(ErrorDeNegocio.conflicto("Aforo completo"));

        mvc.perform(post("/reservas").sessionAttr(SesionSocio.ATRIBUTO, 7L)
                .contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.mensaje").value("Aforo completo"));
    }

    @Test
    void sinSesionResponde401() throws Exception {
        mvc.perform(post("/reservas").contentType(MediaType.APPLICATION_JSON).content(CUERPO))
                .andExpect(status().isUnauthorized());
    }
}