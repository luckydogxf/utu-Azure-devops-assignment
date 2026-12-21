provider "azurerm" {
  features {}

  subscription_id = var.subscription_id
  environment     = var.azure_environment

  resource_provider_registrations = "core"
  resource_providers_to_register = [
    "Microsoft.ContainerService",
    "Microsoft.ContainerRegistry",
    "Microsoft.Authorization",
    "Microsoft.ManagedIdentity",
    "Microsoft.Network",
    "Microsoft.Compute"
  ]
}
