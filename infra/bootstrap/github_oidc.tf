# Fase 2: GitHub Actions entra a AWS SIN claves guardadas (OIDC + roles de IAM).
variable "github_repo" {
  description = "dueno/repositorio en GitHub, con las mayusculas exactas."
  type        = string
  default     = "PieroAguirreDC/champions-gym"
}

variable "github_owner_id" {
  description = "ID numerico del dueno en GitHub (claim sub del token OIDC)."
  type        = string
  default     = "202340599"
}

variable "github_repo_id" {
  description = "ID numerico del repositorio en GitHub (claim sub del token OIDC)."
  type        = string
  default     = "1452017542"
}

locals {
  # GitHub agrega los IDs inmutables al claim sub: repo:dueno@id/repo@id:evento
  github_repo_subject = "repo:${split("/", var.github_repo)[0]}@${var.github_owner_id}/${split("/", var.github_repo)[1]}@${var.github_repo_id}"
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# ---------- Rol "deploy": solo main y el entorno "produccion" (con aprobacion) ----------
data "aws_iam_policy_document" "deploy_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "${local.github_repo_subject}:environment:produccion", # deploy y apagar, despues de la aprobacion
        "${local.github_repo_subject}:ref:refs/heads/main",    # rollback
      ]
    }
  }
}

resource "aws_iam_role" "github_deploy" {
  name               = "${var.project}-github-deploy"
  assume_role_policy = data.aws_iam_policy_document.deploy_trust.json
}

resource "aws_iam_role_policy_attachment" "deploy_poweruser" {
  role       = aws_iam_role.github_deploy.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

# PowerUser no incluye IAM: solo se le deja manejar los roles de la app (champions-gym-prod-*).
resource "aws_iam_role_policy" "deploy_iam" {
  name = "roles-de-la-app"
  role = aws_iam_role.github_deploy.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "RolesDeLaApp"
        Effect = "Allow"
        Action = [
          "iam:CreateRole", "iam:DeleteRole", "iam:GetRole", "iam:UpdateRole",
          "iam:TagRole", "iam:UntagRole", "iam:UpdateAssumeRolePolicy",
          "iam:PutRolePolicy", "iam:GetRolePolicy", "iam:DeleteRolePolicy", "iam:ListRolePolicies",
          "iam:AttachRolePolicy", "iam:DetachRolePolicy", "iam:ListAttachedRolePolicies",
          "iam:ListInstanceProfilesForRole", "iam:PassRole",
        ]
        Resource = "arn:aws:iam::${local.account_id}:role/${var.project}-prod-*"
      },
      {
        Sid    = "LeerPoliticas"
        Effect = "Allow"
        Action = ["iam:GetPolicy", "iam:GetPolicyVersion"]
        Resource = [
          "arn:aws:iam::aws:policy/*",
          "arn:aws:iam::${local.account_id}:policy/*",
        ]
      },
    ]
  })
}

# ---------- Rol "plan": solo lectura; lo usan los pull requests, el plan del deploy y la revision diaria ----------
data "aws_iam_policy_document" "plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "${local.github_repo_subject}:pull_request",
        "${local.github_repo_subject}:ref:refs/heads/main",
      ]
    }
  }
}

resource "aws_iam_role" "github_plan" {
  name               = "${var.project}-github-plan"
  assume_role_policy = data.aws_iam_policy_document.plan_trust.json
}

resource "aws_iam_role_policy_attachment" "plan_readonly" {
  role       = aws_iam_role.github_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# Van a GitHub: Settings -> Secrets and variables -> Actions -> Variables.
output "github_deploy_role_arn" {
  value = aws_iam_role.github_deploy.arn
}

output "github_plan_role_arn" {
  value = aws_iam_role.github_plan.arn
}