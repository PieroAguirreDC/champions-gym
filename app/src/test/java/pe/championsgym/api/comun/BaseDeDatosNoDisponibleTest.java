package pe.championsgym.api.comun;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.transaction.CannotCreateTransactionException;

import pe.championsgym.api.aforo.AforoService;
import pe.championsgym.api.aforo.SedeController;

@WebMvcTest(SedeController.class)
class BaseDeDatosNoDisponibleTest {

    @Autowired
    private MockMvc mvc;

    @MockitoBean
    private AforoService servicio;

    @Test
    void sinBaseDeDatosResponde503() throws Exception {
        when(servicio.listarSedes()).thenThrow(new CannotCreateTransactionException("Could not open JPA EntityManager"));

        mvc.perform(get("/sedes"))
                .andExpect(status().isServiceUnavailable())
                .andExpect(header().string("Retry-After", "60"))
                .andExpect(jsonPath("$.mensaje").value("Servicio no disponible, intenta en unos minutos"));
    }
}