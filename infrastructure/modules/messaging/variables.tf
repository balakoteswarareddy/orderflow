variable "name" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "sender_principal_id" {
  type = string
}

variable "receiver_principal_id" {
  type = string
}

variable "tags" {
  type = map(string)
}