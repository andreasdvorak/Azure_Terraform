variable "organization_url" {
  description = "URL of the existing Azure DevOps organization."
  type        = string

  validation {
    condition     = length(trimspace(var.organization_url)) > 0
    error_message = "The organization URL must not be empty."
  }
}

variable "project_name" {
  description = "Name of the Azure DevOps project to create."
  type        = string

  validation {
    condition     = length(trimspace(var.project_name)) > 0
    error_message = "The project name must not be empty."
  }
}

variable "project_description" {
  description = "Description of the Azure DevOps project."
  type        = string
  default     = "Managed by Terraform"
}

variable "repository_names" {
  description = "Names of additional empty Git repositories to create in the project."
  type        = set(string)
  default     = []

  validation {
    condition     = alltrue([for name in var.repository_names : length(trimspace(name)) > 0])
    error_message = "Repository names must not be empty."
  }
}
