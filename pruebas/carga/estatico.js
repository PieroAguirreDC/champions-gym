// RNF 12: 1 000 peticiones por minuto a la web (S3 + CloudFront) durante 15 minutos,
// con 99 % o mas de respuestas correctas.
import http from "k6/http";
import { check } from "k6";

const URL = __ENV.URL;
const PAGINAS = ["/", "/servicios.html", "/estilos.css", "/app.js"];

export const options = {
  scenarios: {
    web: {
      executor: "constant-arrival-rate",
      rate: 1000,
      timeUnit: "1m",
      duration: "15m",
      preAllocatedVUs: 20,
      maxVUs: 100,
    },
  },
  thresholds: {
    http_req_failed: ["rate<0.01"], // 99 % o mas sin error
    http_req_duration: ["p(95)<200"], // la web responde en menos de 200 ms
  },
};

export default function () {
  const pagina = PAGINAS[Math.floor(Math.random() * PAGINAS.length)];
  const respuesta = http.get(URL + pagina);
  check(respuesta, { "responde 200": (r) => r.status === 200 });
}