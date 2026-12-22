resource "azurerm_storage_account" "this" {
  name                     = var.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  shared_access_key_enabled       = false
  allow_nested_items_to_be_public = false
  public_network_access           = "Enabled"

  tags = var.tags
}

resource "azurerm_storage_container" "this" {
  for_each = toset([
    "invoice-requests",
    "invoices"
  ])

  name                  = each.value
  storage_account_id    = azurerm_storage_account.this.id
  container_access_type = "private"
}

resource "azurerm_role_assignment" "notification_writer" {
  scope = azurerm_storage_container.this["invoice-requests"].id

  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.notification_principal_id
  principal_type       = "ServicePrincipal"
}