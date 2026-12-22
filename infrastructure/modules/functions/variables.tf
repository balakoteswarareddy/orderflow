variable "name" {
  type = string
}

variable "plan_name" {
  type = string
}

variable "host_storage_name" {
  type = string
}

variable "insights_name" {
  type = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "log_analytics_workspace_id" {
  type = string
}

variable "invoice_storage_account_id" {
  type = string
}

variable "app_settings" {
  type    = map(string)
  default = {}
}

variable "tags" {
  type    = map(string)
  default = {}
}