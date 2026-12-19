terraform {
  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "= 3.10.0"
    }

    azurerm = {
      source  = "hashicorp/azurerm"
      version = "= 5.16.0"
    }

    http = {
      source  = "hashicorp/http"
      version = "= 3.6.3"
    }

    local = {
      source  = "hashicorp/local"
      version = "= 2.9.1"
    }

    random = {
      source  = "hashicorp/random"
      version = "= 3.9.1"
    }

    tls = {
      source  = "hashicorp/tls"
      version = "= 4.4.2"
    }
  }

  # Defination that the terraform state file is in Azure
  backend "azurerm" {
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id
  client_id       = var.client_id
  client_secret   = var.client_secret
  features {}
}
