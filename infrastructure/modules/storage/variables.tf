variable "name" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "notification_principal_id" {
  type = string
}

variable "tags" {
  type = map(string)
}