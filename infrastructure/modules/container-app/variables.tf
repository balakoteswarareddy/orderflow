variable "resource_group_name" {
  type = string
}

variable "environment_id" {
  type = string
}

variable "registry_server" {
  type = string
}

variable "identity_id" {
  type = string
}

variable "app" {
  type = object({
    name         = string
    image        = string
    cpu          = number
    memory       = string
    min_replicas = number
    max_replicas = number

    env = optional(map(string), {})

    ingress = optional(object({
      external        = bool
      port            = number
      transport       = string
      allowed_ip_cidr = optional(string)
    }))

    probe = optional(object({
      port           = number
      transport      = string
      health_path    = optional(string)
      readiness_path = optional(string)
    }))

    servicebus_scale = optional(object({
      namespace_name = string
      queue_name     = string
      message_count  = string
    }))
  })
}

variable "tags" {
  type    = map(string)
  default = {}
}