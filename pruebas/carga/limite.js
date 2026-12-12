import http from "k6/http";
import { Counter } from "k6/metrics";

const URL = __ENV.URL;
const limitadas = new Counter("limitadas_por_api_gateway");

export const options = {
  scenarios: {
    sobre_el_limite: {
      executor: "constant-arrival-rate",
      rate: 800, 
      timeUnit: "1s",
      duration: "1m",
      preAllocatedVUs: 300,
      maxVUs: 1000,
    },
  },
  thresholds: {
    limitadas_por_api_gateway: ["count>0"], 
  },
};

export default function () {
  const respuesta = http.get(URL + "/api/sedes");
  if (respuesta.status === 429) {
    limitadas.add(1);
  }
}