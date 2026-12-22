# Champion's Gym: suscripciones, pagos y aforo en AWS

Sistema web de Champion's Gym (sedes Trujillo y Chiclayo): los socios se inscriben, pagan su membresía con Mercado Pago, reservan su turno y ven el aforo de cada sede en tiempo real.

Es un **monolito modular** en Spring Boot (Java 21) que corre en **AWS ECS Fargate** y se crea completo con **Terraform**.
Atributos de calidad del proyecto: **Disponibilidad** y **Escalabilidad**.

![Arquitectura](docs/arquitectura.png)

## Cómo viaja una petición

| Qué | Camino |
|---|---|
| Páginas (`/`, `/servicios.html`) | Socio → CloudFront + WAF → S3 |
| API (`/api/...`) | Socio → CloudFront + WAF → API Gateway → VPC Link → ALB interno → tareas Fargate (2 zonas, subredes privadas) → RDS PostgreSQL Multi-AZ |
| Salida de las tareas a internet | NAT Gateway de su zona → Internet Gateway → ECR, CloudWatch, SES y Mercado Pago |
| Aviso de pago (webhook) | Mercado Pago → CloudFront → API Gateway → VPC Link → ALB interno → tareas Fargate |

## Estructura del repositorio

| Carpeta | Qué hay |
|---|---|
| `app/` | API Spring Boot: módulos `suscripciones`, `aforo`, `pagos`, `correos` y `comun` |
| `frontend/` | Landing (inicio y servicios) que se publica en S3 |
| `infra/bootstrap/` | Lo que se crea una sola vez: bucket del estado, ECR, usuarios del equipo y roles de GitHub |
| `infra/modules/` | Módulos de Terraform (red, base de datos, ECS, API Gateway y ALB, web...) |
| `infra/*.tf` | Raíz de Terraform del entorno `prod`: un archivo por componente |
| `qa/` | Configuración del QA local con docker-compose (nunca toca AWS) |
| `pruebas/carga/` | Pruebas de carga con k6 |
| `docs/` | Diagrama de arquitectura y evidencias de los RNF |
| `.github/` | CI/CD con GitHub Actions y revisores |

## Equipo

| Integrante | GitHub | A cargo de |
|---|---|---|
| Fabrizio Montero | @fabriziomontero36-cyber | Cuenta AWS, red, web (S3 + CloudFront), despliegues, rollback, monitoreo y autoescalado |
| Piero Aguirre | @PieroAguirreDC | API base, suscripciones, ECS Fargate, pipeline de despliegue, pagos con Mercado Pago y pruebas de carga |
| Joaquín Portella | @jportellap | RDS, API Gateway, aforo y reservas, CI, correos con SES, logs, WAF y límites de la API |

## Cómo trabajamos

- Ramas: `main` (lo que está en AWS), `develop` (integración), `feat/<tema>` y `fix/<tema>`.
- Commits: `feat(tecnologia): Descripción`, `fix(tecnologia): Descripción` y `docs(readme): Descripción`.
- Todo entra a `develop` por Pull Request con 1 aprobación.

## Versiones

Cada fase termina con una versión en *Releases*: `v0.1.0` (fase 1), `v0.2.0` (fase 2), `v0.3.0` (fase 3) y `v1.0.0` (entrega final).

## QA local (sin AWS)

```bash
docker compose up --build        # web en http://localhost:8081 y API en http://localhost:8080/api
docker compose up -d bd          # solo PostgreSQL, para correr las pruebas
cd app && ./mvnw verify          # pruebas de la API
```

## Despliegue inicial (fase 1)

Lo hace solo Fabrizio, administrador de la cuenta AWS, desde su PC. Desde la fase 2 despliega GitHub Actions.
Necesita AWS CLI con un usuario administrador, Docker y Terraform 1.14.8.

```bash
# 0. Una sola vez: bucket del estado, ECR y usuarios del equipo
cd infra/bootstrap && terraform init && terraform apply && cd ../..

# 1. Imagen de la API: la etiqueta es el SHA del commit
SHA=$(git rev-parse HEAD)
CUENTA=$(aws sts get-caller-identity --query Account --output text)
REGISTRY=$CUENTA.dkr.ecr.sa-east-1.amazonaws.com
aws ecr get-login-password --region sa-east-1 | docker login --username AWS --password-stdin "$REGISTRY"
docker build -t "$REGISTRY/champions-gym-api:$SHA" app
docker push "$REGISTRY/champions-gym-api:$SHA"

# 2. Infraestructura (RDS Multi-AZ y CloudFront tardan entre 20 y 30 minutos)
cd infra
terraform init -backend-config=envs/prod.backend.hcl -backend-config="bucket=champions-gym-tfstate-$CUENTA"
terraform apply -var-file=envs/prod.tfvars -var="image_tag=$SHA"

# 3. Web en S3 y limpieza de la cache de CloudFront
aws s3 sync ../frontend "s3://$(terraform output -raw frontend_bucket)" --delete
MSYS_NO_PATHCONV=1 aws cloudfront create-invalidation --distribution-id "$(terraform output -raw cloudfront_distribution_id)" --paths "/*"

# 4. Prueba: debe responder {"version":"<SHA>"}
curl "$(terraform output -raw cloudfront_url)/api/version"
```

`MSYS_NO_PATHCONV=1` solo hace falta en Git Bash (Windows): evita que convierta `/*` en una ruta de Windows.

## CI/CD (fase 2)

| Workflow | Cuándo corre | Qué hace |
|---|---|---|
| `ci` | En cada pull request a `develop` o `main` | Pruebas de la API con PostgreSQL y build de la imagen; `terraform fmt` y `validate`, Checkov (código y claves), `plan` (solo lectura), Checkov del plan y políticas OPA de `policy/`. Si algo falla, el PR no se une |
| `infracost` | En cada pull request a `develop` o `main` que toca `infra/` | Infracost lee el Terraform y comenta en el PR el costo mensual estimado de AWS y cuánto sube o baja. Solo informa: lo que no se puede pasar, como un tercer NAT Gateway, lo bloquea la política OPA `costos.rego` |
| `deploy` | Al unir a `main` (o con *Run workflow*) | Plan revisado con Checkov y OPA; **espera la aprobación** del entorno `produccion`; imagen a ECR, aplica ese plan (actualiza el servicio ECS), web a S3 y espera a que responda la versión nueva |
| `rollback` | Manual | Vuelve el servicio ECS a la definición de tarea anterior (RNF 9) |
| `apagar` | Manual, escribiendo `APAGAR` y con aprobación | `terraform destroy` de todo `infra/` (el bootstrap y ECR se quedan) |
| `drift` | Lunes a viernes, 8 a. m. | Compara AWS con el código y falla si alguien cambió algo a mano |

**Seguridad y costo en el pipeline:** Checkov revisa el código de Terraform y el plan en el `ci` y otra vez en el `deploy`, y bloquea si encuentra un problema de seguridad. Infracost estima el costo mensual en cada pull request y solo informa.

GitHub Actions entra a AWS con roles de IAM por OIDC, sin claves de AWS guardadas en GitHub:
- `champions-gym-github-deploy`: solo el entorno `produccion` (deploy y apagar, ya aprobados) y el rollback desde `main`.
- `champions-gym-github-plan`: solo lectura; pull requests, plan del deploy y drift.

Variables del repositorio (*Settings → Secrets and variables → Actions → Variables*): `AWS_REGION`, `AWS_DEPLOY_ROLE_ARN`, `AWS_PLAN_ROLE_ARN`, `ECR_REPOSITORY` y, desde la fase 3, `CORREO_REMITENTE` (y `CORREO_ALERTAS` si quieren alarmas por correo). Ningún correo se escribe en el repositorio.
Secreto del repositorio (*Settings → Secrets and variables → Actions → Secrets*): `INFRACOST_CLI_AUTHENTICATION_TOKEN`, el token del CLI de Infracost.

Encender después de apagar: *Actions → deploy → Run workflow* y aprobar (tarda unos 30 minutos).

## Pagos, correos y monitoreo (fase 3)

- **Mercado Pago (Checkout Pro):** la API crea el pago y el socio paga en Mercado Pago. Mercado Pago avisa por webhook a `/api/pagos/webhook` (entra por CloudFront); la API consulta el pago y lo registra una sola vez. El token está en SSM (`/champions-gym/prod/mercadopago/access-token`), nunca en el código.
- **Correos con Amazon SES:** bienvenida al inscribirse y confirmación de pago. Primero se guardan en la tabla `correos.correo_pendiente` y luego se envían, hasta 14 por segundo entre todas las tareas.
- **Monitoreo en CloudWatch:** dashboard `champions-gym-prod-monitoreo` y alarmas de errores 5xx, API lenta, CPU y espacio de RDS, base de datos no disponible y muchos logins fallidos. Los logs de la API, de API Gateway y de RDS se guardan 30 días.

## Pruebas y evidencias (fase 4)

| RNF | Responsable | Evidencias |
|---|---|---|
| 1 al 6 | Piero | [docs/evidencias/rnf-01-06.md](docs/evidencias/rnf-01-06.md) |
| 7 al 12 | Fabrizio | [docs/evidencias/rnf-07-12.md](docs/evidencias/rnf-07-12.md) |
| 13 al 18 | Joaquín | [docs/evidencias/rnf-13-18.md](docs/evidencias/rnf-13-18.md) |

Pruebas de carga: *Actions → carga → Run workflow*, con `estatico`, `aforo`, `limite` o `waf` y la URL de CloudFront.
`estatico`, `aforo` y `limite` se corren antes de conectar el WAF, porque el WAF bloquea a la IP que hace la prueba.

## Costos y apagado

Todo encendido en sa-east-1 cuesta alrededor de US$ 0,18 por hora (US$ 0,14 sin standby), más el WAF (unos US$ 7 al mes).
Cuando no estén probando: *Actions → apagar → Run workflow* y escribir `APAGAR`. Apagar borra también la base de datos y los logs: tomen antes las capturas.
