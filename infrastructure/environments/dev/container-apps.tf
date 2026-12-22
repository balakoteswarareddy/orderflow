locals {
  common_database_env = {
    DB_AUTH_MODE = "managed-identity"
    DB_HOST      = module.database.fqdn
    DB_PORT      = "5432"
    DB_SSLMODE   = "verify-full"
  }

  common_servicebus_env = {
    SERVICEBUS_AUTH_MODE = "managed-identity"
    SERVICEBUS_NAMESPACE = module.messaging.namespace_fqdn
    SERVICEBUS_QUEUE     = module.messaging.queue_name
  }

  registry_server = module.registry.login_server
  aca_domain      = module.container_app_environment.default_domain
}

locals {
  independent_apps = {
    product = {
      name         = "product-service"
      image        = "${local.registry_server}/orderflow-product:${var.initial_image_tag}"
      cpu          = 0.25
      memory       = "0.5Gi"
      min_replicas = 1
      max_replicas = 2

      env = merge(local.common_database_env, {
        DB_NAME         = "products_db"
        DB_USER         = module.identity.identities["product"].name
        AZURE_CLIENT_ID = module.identity.identities["product"].client_id
      })

      ingress = {
        external  = false
        port      = 8001
        transport = "auto"
      }

      probe = {
        port           = 8001
        transport      = "HTTP"
        health_path    = "/health"
        readiness_path = "/ready"
      }
    }

    inventory = {
      name         = "inventory-service"
      image        = "${local.registry_server}/orderflow-inventory:${var.initial_image_tag}"
      cpu          = 0.25
      memory       = "0.5Gi"
      min_replicas = 1
      max_replicas = 2

      env = merge(local.common_database_env, {
        DB_NAME         = "inventory_db"
        DB_USER         = module.identity.identities["inventory"].name
        AZURE_CLIENT_ID = module.identity.identities["inventory"].client_id
        GRPC_PORT       = "50051"
      })

      ingress = {
        external  = false
        port      = 50051
        transport = "tcp"
      }

      probe = {
        port      = 50051
        transport = "TCP"
      }
    }

    notification = {
      name         = "notification-worker"
      image        = "${local.registry_server}/orderflow-notification:${var.initial_image_tag}"
      cpu          = 0.25
      memory       = "0.5Gi"
      min_replicas = 0
      max_replicas = 2

      env = merge(local.common_servicebus_env, {
        AZURE_CLIENT_ID     = module.identity.identities["notification"].client_id
        STORAGE_ACCOUNT_URL = module.storage.blob_endpoint
        STORAGE_CONTAINER   = "invoice-requests"
      })

      servicebus_scale = {
        namespace_name = module.messaging.namespace_name
        queue_name     = module.messaging.queue_name
        message_count  = "1"
      }
    }
  }
}

module "independent_apps" {
  for_each = local.independent_apps
  source   = "../../modules/container-app"

  resource_group_name = azurerm_resource_group.this.name
  environment_id      = module.container_app_environment.id
  registry_server     = local.registry_server
  identity_id         = module.identity.identities[each.key].id

  app  = each.value
  tags = azurerm_resource_group.this.tags
}

module "order_app" {
  source = "../../modules/container-app"

  resource_group_name = azurerm_resource_group.this.name
  environment_id      = module.container_app_environment.id
  registry_server     = local.registry_server
  identity_id         = module.identity.identities["order"].id

  app = {
    name         = "order-service"
    image        = "${local.registry_server}/orderflow-order:${var.initial_image_tag}"
    cpu          = 0.25
    memory       = "0.5Gi"
    min_replicas = 1
    max_replicas = 2

    env = merge(
      local.common_database_env,
      local.common_servicebus_env,
      {
        DB_NAME                   = "orders_db"
        DB_USER                   = module.identity.identities["order"].name
        AZURE_CLIENT_ID           = module.identity.identities["order"].client_id
        PRODUCT_SERVICE_URL       = "https://product-service.internal.${local.aca_domain}"
        INVENTORY_SERVICE_ADDRESS = "inventory-service:50051"
      }
    )

    ingress = {
      external  = false
      port      = 8002
      transport = "auto"
    }

    probe = {
      port           = 8002
      transport      = "HTTP"
      health_path    = "/health"
      readiness_path = "/ready"
    }
  }

  tags = azurerm_resource_group.this.tags

  depends_on = [module.independent_apps]
}

module "frontend_app" {
  source = "../../modules/container-app"

  resource_group_name = azurerm_resource_group.this.name
  environment_id      = module.container_app_environment.id
  registry_server     = local.registry_server
  identity_id         = module.identity.identities["frontend"].id

  app = {
    name         = "frontend"
    image        = "${local.registry_server}/orderflow-frontend:${var.initial_image_tag}"
    cpu          = 0.25
    memory       = "0.5Gi"
    min_replicas = 1
    max_replicas = 2

    env = {
      ACA_DOMAIN = local.aca_domain
    }

    ingress = {
      external        = true
      port            = 8080
      transport       = "auto"
      allowed_ip_cidr = var.frontend_allowed_ip_cidr
    }

    probe = {
      port           = 8080
      transport      = "HTTP"
      health_path    = "/health"
      readiness_path = "/health"
    }
  }

  tags = azurerm_resource_group.this.tags

  depends_on = [
    module.independent_apps,
    module.order_app
  ]
}