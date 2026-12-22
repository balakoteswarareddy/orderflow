variable "location" {
  type    = string
  default = "malaysiawest"
}

variable "resource_group_name" {
  type    = string
  default = "rg-orderflow-tfstate"
}

variable "storage_account_name" {
  type = string
}

variable "tags" {
  type = map(string)

  default = {
    "Project"     = "Orderflow"
    "Environment" = "shared"
    "ManagedBy"   = "Terraform"
    "Owner"       = "Bala Koteswara Reddy"
  }
}

variable "automation_acr_name" {
  type = string
}

variable "automation_tfstate_storage_name" {
  type = string
}