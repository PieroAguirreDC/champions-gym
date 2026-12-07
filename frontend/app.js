// Web de Champion's Gym. Todo se pide a /api/... en el MISMO dominio:
// CloudFront manda /api/* a API Gateway y el resto a S3 (en local, nginx hace lo mismo).

const MENSAJES = {
  429: "Demasiadas solicitudes, intenta en unos segundos.",   // WAF o API Gateway (RNF 16 y 18)
  503: "Servicio no disponible, intenta en unos minutos.",     // BD cambiando al standby (RNF 13)
};

async function api(ruta, opciones = {}) {
  const respuesta = await fetch("/api" + ruta, {
    credentials: "same-origin",
    headers: { "Content-Type": "application/json" },
    ...opciones,
  });
  const texto = await respuesta.text();
  const datos = texto ? JSON.parse(texto) : null;
  if (!respuesta.ok) {
    throw new Error(MENSAJES[respuesta.status] || (datos && datos.mensaje) || "Ocurrió un error, intenta nuevamente.");
  }
  return datos;
}

// Evita que un texto de la BD se interprete como HTML.
function esc(texto) {
  const div = document.createElement("div");
  div.textContent = texto;
  return div.innerHTML;
}

function avisar(id, mensaje, ok = false) {
  const caja = document.getElementById(id);
  caja.textContent = mensaje;
  caja.classList.toggle("ok", ok);
  caja.hidden = !mensaje;
}

function datosDe(formulario) {
  return Object.fromEntries(new FormData(formulario));
}

const formatoHora = new Intl.DateTimeFormat("es-PE", { dateStyle: "medium", timeStyle: "short" });

// ---------- Inicio: aforo de cada sede ----------
async function cargarAforo() {
  try {
    const sedes = await api("/sedes");
    if (sedes.length) {
      document.getElementById("turno").textContent = "Turno de las " + formatoHora.format(new Date(sedes[0].turno));
    }
    document.getElementById("sedes").innerHTML = sedes.map((s) => {
      const porcentaje = Math.round((s.ocupados / s.aforoMaximo) * 100);
      return `<article class="tarjeta">
          <h3>${esc(s.nombre)}</h3>
          <p class="nota">${esc(s.ciudad)}</p>
          <div class="medidor"><span class="${porcentaje >= 90 ? "lleno" : ""}" style="width:${porcentaje}%"></span></div>
          <p>${s.ocupados} de ${s.aforoMaximo} · <strong>${s.disponibles} libres</strong></p>
        </article>`;
    }).join("");
    avisar("aviso-sedes", "");
  } catch (e) {
    avisar("aviso-sedes", e.message);
  }
}

// ---------- Servicios: planes, inscripcion, ingreso y reservas ----------
async function cargarPlanes() {
  const planes = await api("/planes");
  document.getElementById("planes").innerHTML = planes.map((p) => `
      <article class="tarjeta">
        <h3>${esc(p.nombre)}</h3>
        <p class="precio">S/ ${Number(p.precio).toFixed(2)}</p>
        <p class="nota">${esc(p.descripcion)}</p>
      </article>`).join("");
}

async function cargarSesion() {
  try {
    const socio = await api("/socios/yo");
    document.getElementById("nombre-socio").textContent = socio.nombre;
    document.getElementById("sin-sesion").hidden = true;
    document.getElementById("con-sesion").hidden = false;
    await Promise.all([cargarSedesParaReservar(), cargarMisReservas()]);
  } catch (e) {
    document.getElementById("sin-sesion").hidden = false;
    document.getElementById("con-sesion").hidden = true;
  }
}

async function cargarSedesParaReservar() {
  const sedes = await api("/sedes");
  document.getElementById("select-sedes").innerHTML =
    sedes.map((s) => `<option value="${s.id}">${esc(s.nombre)}</option>`).join("");
}

async function cargarMisReservas() {
  const reservas = await api("/reservas/mias");
  document.getElementById("mis-reservas").innerHTML = reservas.length
    ? reservas.map((r) => `<li>${esc(r.sede)} · ${formatoHora.format(new Date(r.fechaHora))}</li>`).join("")
    : "<li>Aún no tienes reservas.</li>";
}

function iniciarServicios() {
  cargarPlanes().catch((e) => avisar("aviso", e.message));
  cargarSesion();

  document.getElementById("form-registro").addEventListener("submit", async (evento) => {
    evento.preventDefault();
    try {
      await api("/socios", { method: "POST", body: JSON.stringify(datosDe(evento.target)) });
      evento.target.reset();
      avisar("aviso", "Cuenta creada. Ahora ingresa con tu email y contraseña.", true);
    } catch (e) {
      avisar("aviso", e.message);
    }
  });

  document.getElementById("form-login").addEventListener("submit", async (evento) => {
    evento.preventDefault();
    try {
      await api("/auth/login", { method: "POST", body: JSON.stringify(datosDe(evento.target)) });
      evento.target.reset();
      avisar("aviso", "");
      await cargarSesion();
    } catch (e) {
      avisar("aviso", e.message);
    }
  });

  document.getElementById("salir").addEventListener("click", async () => {
    await api("/auth/logout", { method: "POST" });
    await cargarSesion();
  });

  document.getElementById("form-reserva").addEventListener("submit", async (evento) => {
    evento.preventDefault();
    const datos = datosDe(evento.target);
    try {
      // datetime-local da "2026-11-20T18:00" (hora de Peru), justo lo que espera la API.
      await api("/reservas", {
        method: "POST",
        body: JSON.stringify({ sedeId: Number(datos.sedeId), fechaHora: datos.fechaHora }),
      });
      avisar("aviso", "Reserva confirmada.", true);
      await cargarMisReservas();
    } catch (e) {
      avisar("aviso", e.message);
    }
  });
}

// ---------- Arranque ----------
api("/version")
  .then((v) => { document.getElementById("version").textContent = "versión " + v.version.substring(0, 7); })
  .catch(() => {});

if (document.body.dataset.pagina === "inicio") {
  cargarAforo();
  setInterval(cargarAforo, 30000); // se actualiza cada 30 segundos
}
if (document.body.dataset.pagina === "servicios") {
  iniciarServicios();
}