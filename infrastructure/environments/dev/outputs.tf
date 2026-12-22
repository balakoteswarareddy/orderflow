output "frontend_url" {
  value = "https://${module.frontend_app.fqdn}"
}

output "container_app_names" {
  value = [
    module.independent_apps["product"].name,
    module.independent_apps["inventory"].name,
    module.independent_apps["notification"].name,
    module.order_app.name,
    module.frontend_app.name
  ]
}