resource "azurerm_postgresql_flexible_server" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  zone                = "1"

  version  = "18"
  sku_name = var.sku_name

  storage_mb                   = "32768"
  backup_retention_days        = "7"
  geo_redundant_backup_enabled = false

  public_network_access_enabled = var.bootstrap_public_ip != null

  authentication {
    active_directory_auth_enabled = true
    password_auth_enabled         = false
    tenant_id                     = var.entra_admin.tenant_id
  }

  tags = var.tags
}

resource "azurerm_postgresql_flexible_server_active_directory_administrator" "this" {
  server_name         = azurerm_postgresql_flexible_server.this.name
  resource_group_name = var.resource_group_name

  tenant_id      = var.entra_admin.tenant_id
  object_id      = var.entra_admin.object_id
  principal_name = var.entra_admin.principal_name
  principal_type = "User"

  lifecycle {
    ignore_changes  = [principal_name]
    prevent_destroy = true
  }
}

resource "azurerm_postgresql_flexible_server_database" "this" {
  for_each = var.database_names

  name      = each.value
  server_id = azurerm_postgresql_flexible_server.this.id

  charset   = "UTF8"
  collation = "en_US.utf8"
}

resource "azurerm_postgresql_flexible_server_firewall_rule" "this" {
  count = var.bootstrap_public_ip != null ? 1 : 0

  name             = "AllowDeveloperTemporarily"
  server_id        = azurerm_postgresql_flexible_server.this.id
  start_ip_address = var.bootstrap_public_ip
  end_ip_address   = var.bootstrap_public_ip
}

resource "azurerm_private_endpoint" "this" {
  name                = "pe-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "postgresql-connection"
    private_connection_resource_id = azurerm_postgresql_flexible_server.this.id
    is_manual_connection           = false
    subresource_names              = ["postgresqlServer"]
  }
}