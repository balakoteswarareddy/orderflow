resource "azurerm_container_app" "this" {
  name                         = var.app.name
  container_app_environment_id = var.environment_id
  resource_group_name          = var.resource_group_name

  revision_mode         = "Single"
  workload_profile_name = "Consumption"

  identity {
    type         = "UserAssigned"
    identity_ids = [var.identity_id]
  }

  registry {
    server   = var.registry_server
    identity = var.identity_id
  }

  dynamic "ingress" {
    for_each = var.app.ingress == null ? [] : [var.app.ingress]

    content {
      external_enabled           = ingress.value.external
      target_port                = ingress.value.port
      transport                  = ingress.value.transport
      allow_insecure_connections = false

      exposed_port = ingress.value.transport == "tcp" ? ingress.value.port : null

      traffic_weight {
        latest_revision = true
        percentage      = 100
      }

      dynamic "ip_security_restriction" {
        for_each = ingress.value.allowed_ip_cidr == null ? [] : [ingress.value.allowed_ip_cidr]

        content {
          name             = "AllowedClient"
          action           = "Allow"
          ip_address_range = ip_security_restriction.value
        }
      }
    }
  }

  template {
    min_replicas = var.app.min_replicas
    max_replicas = var.app.max_replicas

    container {
      name   = var.app.name
      image  = var.app.image
      cpu    = var.app.cpu
      memory = var.app.memory

      dynamic "env" {
        for_each = var.app.env

        content {
          name  = env.key
          value = env.value
        }
      }

      dynamic "startup_probe" {
        for_each = var.app.probe == null ? [] : [var.app.probe]

        content {
          port                    = startup_probe.value.port
          transport               = startup_probe.value.transport
          path                    = startup_probe.value.health_path
          interval_seconds        = 10
          timeout                 = 5
          failure_count_threshold = 12
        }
      }

      dynamic "liveness_probe" {
        for_each = var.app.probe == null ? [] : [var.app.probe]

        content {
          port                    = liveness_probe.value.port
          transport               = liveness_probe.value.transport
          path                    = liveness_probe.value.health_path
          interval_seconds        = 15
          timeout                 = 5
          failure_count_threshold = 3
        }
      }

      dynamic "readiness_probe" {
        for_each = var.app.probe == null ? [] : [var.app.probe]

        content {
          port                    = readiness_probe.value.port
          transport               = readiness_probe.value.transport
          path                    = readiness_probe.value.readiness_path
          interval_seconds        = 10
          timeout                 = 5
          failure_count_threshold = 3
        }
      }
    }

    dynamic "custom_scale_rule" {
      for_each = var.app.servicebus_scale == null ? [] : [var.app.servicebus_scale]

      content {
        name             = "servicebus-scaler"
        custom_rule_type = "azure-servicebus"
        identity_id      = var.identity_id

        metadata = {
          namespace    = custom_scale_rule.value.namespace_name
          queueName    = custom_scale_rule.value.queue_name
          messageCount = custom_scale_rule.value.message_count
        }
      }
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].container[0].image
    ]
  }

  tags = var.tags
}