variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "identity_names" {
  type = map(string)
}

variable "tags" {
  type = map(string)
}