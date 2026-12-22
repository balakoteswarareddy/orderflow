variable "enable_topic_lab" {
  type    = bool
  default = false
}

resource "azurerm_servicebus_topic" "events" {
  count = var.enable_topic_lab ? 1 : 0

  name         = "order-events"
  namespace_id = azurerm_servicebus_namespace.this.id
}

resource "azurerm_servicebus_subscription" "this" {
  for_each = var.enable_topic_lab ? toset([
    "notifications",
    "billing",
    "analytics"
  ]) : toset([])

  name               = each.value
  topic_id           = azurerm_servicebus_topic.events[0].id
  max_delivery_count = 3
}

resource "azurerm_servicebus_subscription_rule" "billing" {
  count = var.enable_topic_lab ? 1 : 0

  name            = "HighValueOrders"
  subscription_id = azurerm_servicebus_subscription.this["billing"].id
  filter_type     = "SqlFilter"
  sql_filter      = "order_total >= 2000"
}