variable "organization_url" {
  description = "URL of the existing Azure DevOps organization."
  type        = string

  validation {
    condition     = length(trimspace(var.organization_url)) > 0
    error_message = "The organization URL must not be empty."
  }
}

variable "projects" {
  description = "Azure DevOps projects to manage, keyed by stable Terraform identifiers."
  type = map(object({
    name               = string
    description        = string
    visibility         = string
    version_control    = string
    work_item_template = string
    repositories       = set(string)
  }))

  validation {
    condition = length(var.projects) > 0 && alltrue([
      for key, project in var.projects :
      length(trimspace(key)) > 0 &&
      length(trimspace(project.name)) > 0 &&
      contains(["private", "public"], project.visibility) &&
      contains(["Git", "Tfvc"], project.version_control) &&
      length(trimspace(project.work_item_template)) > 0 &&
      alltrue([
        for repository_name in project.repositories :
        length(trimspace(repository_name)) > 0
      ])
    ])
    error_message = "Each project must have a key, name, supported visibility/version control, a work item template, and non-empty repository names."
  }

  validation {
    condition = length(distinct([
      for project in values(var.projects) : lower(trimspace(project.name))
    ])) == length(var.projects)
    error_message = "Project names must be unique, ignoring case."
  }
}
