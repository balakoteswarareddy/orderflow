locals {
  services = {
    product      = "orderflow-product"
    order        = "orderflow-order"
    inventory    = "orderflow-inventory"
    notification = "orderflow-notification"
    frontend     = "orderflow-frontend"
  }

  identity_names = {
    for key, repository in local.services :
    key => "mi-${var.project_name}-${key}-${var.environment}"
  }

  name_suffix = "${var.project_name}-${var.environment}"

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = "Bala Koteswara Reddy"
  }
}