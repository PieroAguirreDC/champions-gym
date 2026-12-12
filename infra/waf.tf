module "waf" {
  source = "./modules/waf"

  providers = {
    aws = aws.us_east_1 # el WAF de CloudFront solo existe en us-east-1
  }

  project = var.project
  env     = var.env
}