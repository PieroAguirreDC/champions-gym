# El bucket se pasa aparte porque su nombre incluye el numero de cuenta (output "account_id" de infra/bootstrap):
#   -backend-config="bucket=champions-gym-tfstate-<ACCOUNT_ID>"
key          = "champions-gym/prod/terraform.tfstate"
region       = "sa-east-1"
encrypt      = true
use_lockfile = true
