resource "azurerm_servicebus_namespace" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"

  local_auth_enabled            = false
  public_network_access_enabled = true
  minimum_tls_version           = "1.2"

  tags = var.tags
}

resource "azurerm_servicebus_queue" "notifications" {
  name         = "order-notifications"
  namespace_id = azurerm_servicebus_namespace.this.id

  lock_duration                        = "PT1M"
  max_delivery_count                   = 3
  default_message_ttl                  = "P1D"
  dead_lettering_on_message_expiration = true

  requires_duplicate_detection            = true
  duplicate_detection_history_time_window = "PT10M"
}

resource "azurerm_role_assignment" "sender" {
  scope                = azurerm_servicebus_queue.notifications.id
  role_definition_name = "Azure Service Bus Data Sender"
  principal_id         = var.sender_principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "receiver" {
  scope                = azurerm_servicebus_queue.notifications.id
  role_definition_name = "Azure Service Bus Data Receiver"
  principal_id         = var.receiver_principal_id
  principal_type       = "ServicePrincipal"
}
