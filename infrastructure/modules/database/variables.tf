variable "name" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "database_names" {
  type = set(string)
}

variable "sku_name" {
  type = string
}

variable "private_endpoint_subnet_id" {
  type = string
}

variable "private_dns_zone_id" {
  type = string
}

variable "entra_admin" {
  type = object({
    object_id      = string
    principal_name = string
    tenant_id      = string
  })
}

variable "bootstrap_public_ip" {
  type    = string
  default = null
}

variable "tags" {
  type = map(string)
}
