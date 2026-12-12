# Variables de entorno y secretos extra que recibe el contenedor de la API (los usa ecs.tf).
# Cada integrante edita SOLO su bloque; asi dos pull requests en paralelo no chocan.
# Secretos: NOMBRE = ARN de un parametro SecureString de SSM (nunca el valor).

# ---------- Fabrizio ----------
locals {
  app_env_fabrizio     = {}
  app_secrets_fabrizio = {}
}

# ---------- Piero ----------
locals {
  app_env_piero = {
    APP_URL_PUBLICA = local.url_publica # Mercado Pago regresa al socio y envia el webhook a esta URL
  }
  app_secrets_piero = {
    # Token de Mercado Pago: lo guarda Fabrizio en SSM (paso F3.1), nunca va en el codigo.
    MERCADOPAGO_ACCESS_TOKEN = "arn:aws:ssm:${var.aws_region}:${local.account_id}:parameter/${var.project}/${var.env}/mercadopago/access-token"
    # Secreto X-Origin-Verify que CloudFront agrega a cada peticion (lo crea el modulo frontend).
    APP_ORIGIN_VERIFY = module.frontend.origin_verify_ssm_arn
  }
}

# ---------- Joaquin ----------
locals {
  app_env_joaquin = {
    APP_CORREO_PROVEEDOR = "ses" # en local es "log": el correo solo se escribe en el log
    APP_CORREO_REMITENTE = var.correo_remitente
  }
  app_secrets_joaquin = {}
}
