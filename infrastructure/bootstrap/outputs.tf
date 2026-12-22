output "resource_group_name" {
  value = azurerm_resource_group.tfstate.name
}

output "storage_account_name" {
  value = azurerm_storage_account.tfstate.name
}

output "container_name" {
  value = azurerm_storage_container.tfstate.name
}

output "github_client_ids" {
  value = {
    for key, identity in azurerm_user_assigned_identity.github :
    key => identity.client_id
  }
}