
module "ecr" {
  source = "../modules/ecr"

  project_name    = var.project_name
  repository_name = var.repository_name

  scan_on_push = var.scan_on_push

  encryption_type = "AES256"

  enable_lifecycle_policy = true

  untagged_image_retention_days = (
    var.untagged_image_retention_days
  )

  tags = {
    Owner     = var.owner
    Component = "ContainerRegistry"
  }
}

