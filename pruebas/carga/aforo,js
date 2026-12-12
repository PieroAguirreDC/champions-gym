// RNF 14: consultas de aforo subiendo hasta 500 peticiones por segundo;
// el 95 % debe responder en menos de 1,5 s. Dura 11 minutos: da tiempo a que
// el autoescalado agregue tareas (RNF 10 y 11, se ve en ECS y en el dashboard).
import http from "k6/http";
import { check } from "k6";

const URL = __ENV.URL;

export const options = {
  scenarios: {
    aforo: {
      executor: "ramping-arrival-rate",
      startRate: 50,
      timeUnit: "1s",
      preAllocatedVUs: 200,
      maxVUs: 1000,
      stages: [
        { target: 500, duration: "2m" }, // sube hasta 500 por segundo
        { target: 500, duration: "8m" }, // se mantiene
        { target: 0, duration: "1m" },
      ],
    },
  },
  thresholds: {
    http_req_failed: ["rate<0.01"],
    http_req_duration: ["p(95)<1500"],
  },
};

export default function () {
  const ruta = Math.random() < 0.5 ? "/api/sedes" : "/api/sedes/1/aforo";
  const respuesta = http.get(URL + ruta);
  check(respuesta, { "responde 200": (r) => r.status === 200 });
}