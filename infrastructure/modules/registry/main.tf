resource "azurerm_container_registry" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location

  sku                           = "Basic"
  admin_enabled                 = false
  public_network_access_enabled = true

  role_assignment_mode = "AbacRepositoryPermissions"

  tags = var.tags
}

resource "azurerm_role_assignment" "repository_reader" {
  for_each = var.repository_principals

  scope = azurerm_container_registry.this.id

  role_definition_name = "Container Registry Repository Reader"
  principal_id         = each.value.principal_id
  principal_type       = "ServicePrincipal"

  skip_service_principal_aad_check = true

  condition_version = "2.0"

  condition = <<-EOT
    (
      (
        !(ActionMatches{'Microsoft.ContainerRegistry/registries/repositories/content/read'})
        AND
        !(ActionMatches{'Microsoft.ContainerRegistry/registries/repositories/metadata/read'})
      )
      OR
      (
        @Request[Microsoft.ContainerRegistry/registries/repositories:name] StringEqualsIgnoreCase '${each.value.repository}'
      )
    )
  EOT
}