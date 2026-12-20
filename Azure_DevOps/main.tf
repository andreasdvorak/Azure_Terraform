resource "azuredevops_project" "this" {
  name               = var.project_name
  description        = var.project_description
  visibility         = "private"
  version_control    = "Git"
  work_item_template = "Agile"
}

resource "azuredevops_git_repository" "this" {
  for_each   = var.repository_names
  project_id = azuredevops_project.this.id
  name       = each.value

  initialization {
    init_type = "Clean"
  }
}
