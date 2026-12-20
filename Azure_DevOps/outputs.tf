output "project_id" {
  description = "ID of the Azure DevOps project."
  value       = azuredevops_project.this.id
}

output "project_name" {
  description = "Name of the Azure DevOps project."
  value       = azuredevops_project.this.name
}

output "repository_remote_urls" {
  description = "HTTPS clone URLs of the repositories managed by this stack."
  value       = { for name, repository in azuredevops_git_repository.this : name => repository.remote_url }
}
