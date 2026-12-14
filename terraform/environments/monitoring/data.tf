# Discover existing application infrastructure
data "terraform_remote_state" "application" {
  for_each = toset(["dev", "qa", "prod"])

  backend = "s3"

  config = {
    bucket  = "${var.project_name}-tfstate-${var.aws_account_id}-${var.aws_region}"
    key     = "${each.key}/terraform.tfstate"
    region  = var.aws_region
    encrypt = true
  }
}
