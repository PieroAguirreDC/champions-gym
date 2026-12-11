package pe.championsgym.api.correos;

// Puerto de salida: en AWS lo implementa SES; en local y en las pruebas, el log.
public interface ProveedorCorreo {

    void enviar(String destinatario, String asunto, String cuerpo);
}