resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name_suffix}"
  location = var.location
  tags     = local.tags
}

module "networking" {
  source = "../../modules/networking"

  name                = "vnet-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location

  address_space                   = ["10.0.0.0/16"]
  container_apps_subnet_prefix    = "10.0.2.0/24"
  private_endpoints_subnet_prefix = "10.0.1.0/27"

  tags = local.tags
}

module "identity" {
  source = "../../modules/identity"

  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  identity_names      = local.identity_names
  tags                = local.tags
}

module "registry" {
  source = "../../modules/registry"

  name                = var.acr_name
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location
  tags                = local.tags

  repository_principals = {
    for key, repository in local.services :
    key => {
      principal_id = module.identity.identities[key].principal_id
      repository   = repository
    }
  }
}

module "database" {
  source = "../../modules/database"

  name                = "psqldb-${local.name_suffix}"
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location

  sku_name = var.postgresql_sku

  database_names = [
    "products_db",
    "orders_db",
    "inventory_db"
  ]

  private_endpoint_subnet_id = module.networking.private_endpoints_subnet_id
  private_dns_zone_id        = module.networking.postgresql_private_dns_zone_id

  entra_admin         = var.postgresql_admin
  bootstrap_public_ip = var.db_bootstrap_ip

  tags = local.tags
}

module "messaging" {
  source = "../../modules/messaging"

  name                = "sb-${local.name_suffix}"
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name

  sender_principal_id = module.identity.identities["order"].principal_id

  receiver_principal_id = module.identity.identities["notification"].principal_id

  tags = local.tags
}

module "storage" {
  source = "../../modules/storage"

  name                = var.storage_account_name
  resource_group_name = azurerm_resource_group.this.name
  location            = var.location

  notification_principal_id = module.identity.identities["notification"].principal_id

  tags = local.tags
}

module "container_app_environment" {
  source = "../../modules/container-app-environment"

  name                = "cae-orderflow-dev"
  workspace_name      = "law-orderflow-dev"
  location            = var.location
  resource_group_name = azurerm_resource_group.this.name

  infrastructure_subnet_id = module.networking.container_apps_subnet_id

  tags = local.tags
}

module "functions" {
  source = "../../modules/functions"

  name              = "func-orderflow-invoice-dev"
  plan_name         = "asp-orderflow-invoice-dev"
  host_storage_name = "storderflowfuncdev"
  insights_name     = "appi-orderflow-invoice-dev"

  location            = var.location
  resource_group_name = azurerm_resource_group.this.name

  app_settings = {
    STORAGE_ACCOUNT_URL = module.storage.blob_endpoint
    INPUT_CONTAINER     = "invoice-requests"
    OUTPUT_CONTAINER    = "invoices"
  }

  log_analytics_workspace_id = module.container_app_environment.log_analytics_workspace_id
  invoice_storage_account_id = module.storage.id

  tags = local.tags
}