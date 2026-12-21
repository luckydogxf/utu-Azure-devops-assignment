locals {
  environment = terraform.workspace

  common_tags = {
    project     = "utu-cloud-devops"
    environment = local.environment
    managed_by  = "terraform"
  }

  resource_group_name = "${var.prefix}-${local.environment}-rg"
}
