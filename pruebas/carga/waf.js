import http from "k6/http";
import { Counter } from "k6/metrics";

const URL = __ENV.URL;
const bloqueadas = new Counter("bloqueadas_por_waf");

export const options = {
  scenarios: {
    una_ip: {
      executor: "constant-arrival-rate",
      rate: 20,
      timeUnit: "1s",
      duration: "4m",
      preAllocatedVUs: 20,
      maxVUs: 50,
    },
  },
  thresholds: {
    bloqueadas_por_waf: ["count>0"],
  },
};

export default function () {
  const respuesta = http.get(URL + "/index.html");
  if (respuesta.status === 429) {
    bloqueadas.add(1);
  }
}