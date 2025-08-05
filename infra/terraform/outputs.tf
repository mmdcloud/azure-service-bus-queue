# Output values
output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.main.name
}

output "producer_function_app_name" {
  description = "Name of the producer function app"
  value       = azurerm_linux_function_app.producer.name
}

output "consumer_function_app_name" {
  description = "Name of the consumer function app"
  value       = azurerm_linux_function_app.consumer.name
}

output "service_bus_namespace_name" {
  description = "Name of the Service Bus namespace"
  value       = azurerm_servicebus_namespace.main.name
}

output "service_bus_queue_name" {
  description = "Name of the Service Bus queue"
  value       = azurerm_servicebus_queue.main.name
}

output "service_bus_connection_string" {
  description = "Service Bus connection string"
  value       = azurerm_servicebus_namespace.main.default_primary_connection_string
  sensitive   = true
}

output "producer_function_app_url" {
  description = "URL of the producer function app"
  value       = "https://${azurerm_linux_function_app.producer.default_hostname}"
}

output "consumer_function_app_url" {
  description = "URL of the consumer function app"
  value       = "https://${azurerm_linux_function_app.consumer.default_hostname}"
}