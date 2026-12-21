resource "azurerm_resource_group" "this" {
  name     = local.resource_group_name
  location = var.location
  tags     = local.common_tags
}

module "networking" {
  source = "./modules/networking"

  prefix              = "${var.prefix}-${local.environment}"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.common_tags
}

module "acr" {
  source = "./modules/acr"

  name                = var.acr_name
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  tags                = local.common_tags
}

module "aks" {
  source = "./modules/aks"

  name                = "${var.prefix}-${local.environment}-aks"
  dns_prefix          = "${var.prefix}-${local.environment}-dns"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  subnet_id           = module.networking.aks_subnet_id
  node_count          = var.aks_node_count
  vm_size             = var.aks_vm_size
  tags                = local.common_tags
}

resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = module.acr.id
  role_definition_name = "AcrPull"
  principal_id         = module.aks.kubelet_identity_object_id
}

resource "azurerm_role_assignment" "github_acr_push" {
  count                = var.github_actions_object_id == "" ? 0 : 1
  scope                = module.acr.id
  role_definition_name = "AcrPush"
  principal_id         = var.github_actions_object_id
}

resource "azurerm_role_assignment" "github_aks_cluster_user" {
  count                = var.github_actions_object_id == "" ? 0 : 1
  scope                = module.aks.id
  role_definition_name = "Azure Kubernetes Service Cluster User Role"
  principal_id         = var.github_actions_object_id
}

resource "azurerm_role_assignment" "github_aks_rbac_writer" {
  count                = var.github_actions_object_id == "" ? 0 : 1
  scope                = module.aks.id
  role_definition_name = "Azure Kubernetes Service RBAC Writer"
  principal_id         = var.github_actions_object_id
}

module "connectivity_test_vm" {
  count  = var.enable_connectivity_test_vm ? 1 : 0
  source = "./modules/connectivity-test-vm"

  name                = "${var.prefix}-${local.environment}-nettest"
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  subnet_id           = module.networking.shared_subnet_id
  aks_subnet_cidr     = "10.10.1.0/24"
  admin_cidr          = var.admin_cidr
  ssh_public_key      = var.ssh_public_key
  tags                = local.common_tags
}
