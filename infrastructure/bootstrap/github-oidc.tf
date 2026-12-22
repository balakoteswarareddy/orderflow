data "azurerm_resource_group" "automation" {
  name = "rg-orderflow-tfstate"
}

data "azurerm_resource_group" "orderflow_dev" {
  name = "rg-orderflow-dev"
}

locals {
  github_identities = toset([
    "ci",
    "cd",
    "infra"
  ])
}

resource "azurerm_user_assigned_identity" "github" {
  for_each = local.github_identities

  name                = "mi-orderflow-${each.key}-dev"
  location            = data.azurerm_resource_group.automation.location
  resource_group_name = data.azurerm_resource_group.automation.name
}

resource "azurerm_federated_identity_credential" "github" {
  for_each = local.github_identities

  name = "github-${each.key}-dev"

  user_assigned_identity_id = azurerm_user_assigned_identity.github[each.key].id

  audience = ["api://AzureADTokenExchange"]

  issuer = "https://token.actions.githubusercontent.com"

  subject = "repo:balakoteswarareddy@89468754/orderflow@1483599671:environment:${each.key}-dev"
}

data "azurerm_container_registry" "automation" {
  name                = var.automation_acr_name
  resource_group_name = data.azurerm_resource_group.orderflow_dev.name
}

resource "azurerm_role_assignment" "ci" {
  scope                = data.azurerm_container_registry.automation.id
  role_definition_name = "Container Registry Repository Writer"
  principal_id         = azurerm_user_assigned_identity.github["ci"].principal_id
}

resource "azurerm_role_assignment" "ci_registry_reader" {
  scope                = data.azurerm_container_registry.automation.id
  role_definition_name = "Reader"
  principal_id         = azurerm_user_assigned_identity.github["ci"].principal_id
}

resource "azurerm_role_assignment" "cd_containerapps" {
  scope                = data.azurerm_resource_group.orderflow_dev.id
  role_definition_name = "Container Apps Contributor"
  principal_id         = azurerm_user_assigned_identity.github["cd"].principal_id
}

resource "azurerm_role_assignment" "cd_functions" {
  scope                = "${data.azurerm_resource_group.orderflow_dev.id}/providers/Microsoft.Web/sites/func-orderflow-invoice-dev"
  role_definition_name = "Website Contributor"
  principal_id         = azurerm_user_assigned_identity.github["cd"].principal_id
}

resource "azurerm_role_assignment" "infra" {
  scope                = data.azurerm_resource_group.orderflow_dev.id
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.github["infra"].principal_id
}

resource "azurerm_role_assignment" "infra_rbac" {
  scope                = data.azurerm_resource_group.orderflow_dev.id
  role_definition_name = "Role Based Access Control Administrator"
  principal_id         = azurerm_user_assigned_identity.github["infra"].principal_id
}

resource "azurerm_role_assignment" "infra_storage" {
  scope                = data.azurerm_resource_group.orderflow_dev.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.github["infra"].principal_id
}

resource "azurerm_role_assignment" "infra_state" {
  scope                = "${data.azurerm_resource_group.automation.id}/providers/Microsoft.Storage/storageAccounts/${var.automation_tfstate_storage_name}/blobServices/default/containers/tfstate"
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.github["infra"].principal_id
}