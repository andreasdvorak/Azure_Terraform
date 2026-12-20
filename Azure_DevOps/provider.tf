terraform {
  required_version = "= 1.17.3"

  required_providers {
    azuredevops = {
      source  = "microsoft/azuredevops"
      version = "= 1.16.0"
    }
  }
}

provider "azuredevops" {
  org_service_url = var.organization_url
}
