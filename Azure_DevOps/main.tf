locals {
  project_repositories = {
    for repository in flatten([
      for project_key, project in var.projects : [
        for repository_name in project.repositories : {
          key         = "${project_key}/${repository_name}"
          project_key = project_key
          name        = repository_name
        }
      ]
    ]) : repository.key => repository
  }
}

resource "azuredevops_project" "this" {
  for_each = var.projects

  name               = each.value.name
  description        = each.value.description
  visibility         = each.value.visibility
  version_control    = each.value.version_control
  work_item_template = each.value.work_item_template
}

resource "azuredevops_git_repository" "this" {
  for_each   = local.project_repositories
  project_id = azuredevops_project.this[each.value.project_key].id
  name       = each.value.name

  initialization {
    init_type = "Clean"
  }
}
