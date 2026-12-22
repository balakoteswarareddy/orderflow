terraform {
  backend "azurerm" {
    resource_group_name  = "rg-orderflow-tfstate"
    storage_account_name = "storderflowtf"
    container_name       = "tfstate"
    key                  = "dev/orderflow.tfstate"

    use_azuread_auth = true
  }
}