output "aks_subnet_id" { value = azurerm_subnet.aks.id }
output "shared_subnet_id" { value = azurerm_subnet.shared.id }
output "aks_vnet_name" { value = azurerm_virtual_network.aks.name }
output "shared_vnet_name" { value = azurerm_virtual_network.shared.name }
