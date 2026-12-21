output "resource_group_name" {
  value = azurerm_resource_group.this.name
}

output "aks_name" {
  value = module.aks.name
}

output "acr_name" {
  value = module.acr.name
}

output "acr_login_server" {
  value = module.acr.login_server
}

output "aks_vnet_name" {
  value = module.networking.aks_vnet_name
}

output "shared_vnet_name" {
  value = module.networking.shared_vnet_name
}

output "aks_subnet_id" {
  value = module.networking.aks_subnet_id
}

output "connectivity_test_vm_private_ip" {
  value = var.enable_connectivity_test_vm ? module.connectivity_test_vm[0].private_ip : null
}
