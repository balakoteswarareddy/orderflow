variable "name" {
  type = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "repository_principals" {
  type = map(object({
    principal_id = string
    repository   = string
  }))
}

variable "tags" {
  type = map(string)
}