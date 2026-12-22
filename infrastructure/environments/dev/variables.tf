variable "project_name" {
  type    = string
  default = "orderflow"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "location" {
  type    = string
  default = "malaysiawest"
}

variable "acr_name" {
  type    = string
  default = "acrorderflowdev"
}

variable "postgresql_admin" {
  type = object({
    object_id      = string
    principal_name = string
    tenant_id      = string
  })
}

variable "db_bootstrap_ip" {
  type    = string
  default = null
}

variable "postgresql_sku" {
  type    = string
  default = "B_Standard_B1ms"
}

variable "storage_account_name" {
  type    = string
  default = "storderflowdev"
}

variable "initial_image_tag" {
  type = string
}

variable "frontend_allowed_ip_cidr" {
  type      = string
  sensitive = true
}