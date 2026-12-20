output "project_ids" {
  description = "Azure DevOps project IDs, keyed by the project keys from the projects variable."
  value       = { for key, project in azuredevops_project.this : key => project.id }
}

output "project_names" {
  description = "Azure DevOps project names, keyed by the project keys from the projects variable."
  value       = { for key, project in azuredevops_project.this : key => project.name }
}

output "repository_remote_urls" {
  description = "HTTPS clone URLs of managed repositories, keyed by project key and repository name."
  value       = { for key, repository in azuredevops_git_repository.this : key => repository.remote_url }
}
