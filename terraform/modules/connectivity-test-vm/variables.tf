variable "name" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "subnet_id" { type = string }
variable "aks_subnet_cidr" { type = string }
variable "admin_cidr" { type = string }
variable "ssh_public_key" { type = string }
variable "tags" { type = map(string) }
