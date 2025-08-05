# Variables
variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-functions-servicebus"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "East US"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "python-messaging"
}