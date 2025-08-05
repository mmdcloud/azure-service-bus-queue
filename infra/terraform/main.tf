# Resource Group
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Storage Account for Function Apps
resource "azurerm_storage_account" "functions" {
  name                     = "st${replace(var.project_name, "-", "")}${var.environment}${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Random string for unique naming
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Application Insights
resource "azurerm_application_insights" "main" {
  name                = "ai-${var.project_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  application_type    = "web"

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Service Plan for Function Apps
resource "azurerm_service_plan" "main" {
  name                = "sp-${var.project_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  os_type             = "Linux"
  sku_name            = "Y1" # Consumption plan

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Service Bus Namespace
resource "azurerm_servicebus_namespace" "main" {
  name                = "sb-${var.project_name}-${var.environment}-${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Standard"

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Service Bus Queue
resource "azurerm_servicebus_queue" "main" {
  name                  = "message-queue"
  namespace_id          = azurerm_servicebus_namespace.main.id
  partitioning_enabled  = false
  max_size_in_megabytes = 1024
  default_message_ttl   = "PT30M" 
  lock_duration         = "PT1M"  
  max_delivery_count    = 10
}

# Producer Function App
resource "azurerm_linux_function_app" "producer" {
  name                = "func-producer-${var.project_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  storage_account_name       = azurerm_storage_account.functions.name
  storage_account_access_key = azurerm_storage_account.functions.primary_access_key
  service_plan_id            = azurerm_service_plan.main.id

  site_config {
    application_stack {
      python_version = "3.9"
    }
    cors {
      allowed_origins = ["*"]
    }
  }

  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"       = "python"
    "APPINSIGHTS_INSTRUMENTATIONKEY" = azurerm_application_insights.main.instrumentation_key
    "SERVICE_BUS_CONNECTION_STRING"  = azurerm_servicebus_namespace.main.default_primary_connection_string
    "SERVICE_BUS_QUEUE_NAME"         = azurerm_servicebus_queue.main.name
  }

  identity {
    type = "SystemAssigned"
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Role        = "Producer"
  }
}

# Consumer Function App
resource "azurerm_linux_function_app" "consumer" {
  name                = "func-consumer-${var.project_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  storage_account_name       = azurerm_storage_account.functions.name
  storage_account_access_key = azurerm_storage_account.functions.primary_access_key
  service_plan_id            = azurerm_service_plan.main.id

  site_config {
    application_stack {
      python_version = "3.9"
    }
  }

  app_settings = {
    "FUNCTIONS_WORKER_RUNTIME"       = "python"
    "APPINSIGHTS_INSTRUMENTATIONKEY" = azurerm_application_insights.main.instrumentation_key
    "SERVICE_BUS_CONNECTION_STRING"  = azurerm_servicebus_namespace.main.default_primary_connection_string
    "SERVICE_BUS_QUEUE_NAME"         = azurerm_servicebus_queue.main.name
  }

  identity {
    type = "SystemAssigned"
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
    Role        = "Consumer"
  }
}

# IAM Role Assignment - Service Bus Data Sender for Producer
resource "azurerm_role_assignment" "producer_sender" {
  scope                = azurerm_servicebus_namespace.main.id
  role_definition_name = "Azure Service Bus Data Sender"
  principal_id         = azurerm_linux_function_app.producer.identity[0].principal_id
}

# IAM Role Assignment - Service Bus Data Receiver for Consumer
resource "azurerm_role_assignment" "consumer_receiver" {
  scope                = azurerm_servicebus_namespace.main.id
  role_definition_name = "Azure Service Bus Data Receiver"
  principal_id         = azurerm_linux_function_app.consumer.identity[0].principal_id
}

# IAM Role Assignment - Service Bus Data Owner for both (alternative approach)
resource "azurerm_role_assignment" "producer_owner" {
  scope                = azurerm_servicebus_queue.main.id
  role_definition_name = "Azure Service Bus Data Owner"
  principal_id         = azurerm_linux_function_app.producer.identity[0].principal_id
}

resource "azurerm_role_assignment" "consumer_owner" {
  scope                = azurerm_servicebus_queue.main.id
  role_definition_name = "Azure Service Bus Data Owner"
  principal_id         = azurerm_linux_function_app.consumer.identity[0].principal_id
}
