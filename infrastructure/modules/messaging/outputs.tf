output "namespace_name" {
  value = azurerm_servicebus_namespace.this.name
}

output "namespace_fqdn" {
  value = "${azurerm_servicebus_namespace.this.name}.servicebus.windows.net"
}

output "queue_name" {
  value = azurerm_servicebus_queue.notifications.name
}

output "queue_id" {
  value = azurerm_servicebus_queue.notifications.id
}