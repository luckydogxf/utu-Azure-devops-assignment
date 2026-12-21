variable "subscription_id" {
  description = "Target Azure subscription ID."
  type        = string
}

variable "azure_environment" {
  description = "AzureRM cloud environment: public or china."
  type        = string
  default     = "china"

  validation {
    condition     = contains(["public", "china"], var.azure_environment)
    error_message = "azure_environment must be public or china."
  }
}

variable "location" {
  description = "Azure region."
  type        = string
  default     = "chinanorth2"
}

variable "prefix" {
  description = "Short resource naming prefix."
  type        = string
  default     = "utu-devops"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,18}$", var.prefix))
    error_message = "prefix must be 3-18 lowercase letters, numbers, or hyphens."
  }
}

variable "acr_name" {
  description = "Globally unique ACR name: 5-50 alphanumeric characters."
  type        = string

  validation {
    condition     = can(regex("^[a-zA-Z0-9]{5,50}$", var.acr_name))
    error_message = "acr_name must be 5-50 alphanumeric characters with no hyphens."
  }
}

variable "aks_node_count" {
  type        = number
  description = "AKS system node count."
  default     = 2
}

variable "aks_vm_size" {
  type        = string
  description = "Non-burstable AKS system node VM SKU."
  default     = "Standard_D2s_v5"
}

variable "enable_connectivity_test_vm" {
  description = "Create a small VM in the shared VNet to test private peering data-plane connectivity."
  type        = bool
  default     = false
}

variable "admin_cidr" {
  description = "Your trusted public IP CIDR for SSH to the optional test VM, e.g. 203.0.113.10/32."
  type        = string
  default     = ""
}

variable "ssh_public_key" {
  description = "SSH public key for the optional connectivity test VM."
  type        = string
  default     = ""
  sensitive   = true
}

variable "github_actions_object_id" {
  description = "Optional Microsoft Entra service principal object ID for GitHub Actions role assignments."
  type        = string
  default     = ""
}
