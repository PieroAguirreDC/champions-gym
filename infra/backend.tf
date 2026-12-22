# El estado vive en S3 (lo crea infra/bootstrap). El nombre del bucket se pasa aparte, con el numero de cuenta:
#   terraform init -backend-config=envs/prod.backend.hcl -backend-config="bucket=champions-gym-tfstate-<ACCOUNT_ID>"
terraform {
  backend "s3" {}
}
