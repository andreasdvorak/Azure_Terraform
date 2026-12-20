# Azure DevOps

This stack manages multiple projects in an existing Azure DevOps organization.
Each project can have its own settings and additional Git repositories. It
does not create the organization, pipelines, service connections, or other
project resources.

## Requirements and authentication

- Terraform 1.17.3 (this stack pins the Terraform CLI to this exact version)
- An existing Azure DevOps organization
- An Azure DevOps account with organization-owner privileges
- An Azure DevOps PAT with the minimum scopes required by the provider:
  **Project and team (read, write, and manage)** (`vso.project_manage`),
  **Work items (read)** (`vso.work`), and **Code (read, write, and manage)**
  (`vso.code_manage`) when creating repositories

## Create a Personal Access Token

1. Sign in to `https://dev.azure.com/<organization>` using the account that
   will own the token. Complete any invitation or first-time organization setup.
2. Open **User settings** (gear icon) > **Personal access tokens** > **New
   Token**.
3. Give the token a descriptive name, select this organization only, and set
   an expiration date.
4. Choose **Custom defined** scopes. Select **Project and team (read, write,
   and manage)** (`vso.project_manage`) and **Work items (read)** (`vso.work`).
   To create repositories, also select **Code (read, write, and manage)**
   (`vso.code_manage`). These scopes grant project/team management and
   repository management access. The token can't grant permissions that the
   account itself doesn't have.
5. Select **Create** and copy the token immediately; Azure DevOps won't show
   its value again.

If PAT creation is blocked by organization policy, ask an organization
administrator to review the PAT policy or create an approved token. See
[Microsoft's PAT documentation](https://learn.microsoft.com/en-us/azure/devops/organizations/accounts/use-personal-access-tokens-to-authenticate?view=azure-devops).
If these scope names are not listed after choosing **Custom defined**, the
organization may restrict PAT scopes; ask its administrator rather than
choosing a broader unrelated scope.

Set the organization URL and project map in `variables.tfvars`. The map key is
a stable Terraform identifier; each object defines one project's settings and
repositories. For example:

```hcl
organization_url = "https://dev.azure.com/<organization>"

projects = {
  application = {
    name               = "application"
    description        = "Application project"
    visibility         = "private"
    version_control    = "Git"
    work_item_template = "Agile"
    repositories       = ["app", "infrastructure"]
  }

  shared = {
    name               = "shared"
    description        = "Shared tooling"
    visibility         = "private"
    version_control    = "Git"
    work_item_template = "Basic"
    repositories       = []
  }
}
```

Add or remove entries in `projects` to manage the project set. `repositories`
may be an empty list when no additional repositories are required. Each
configured repository is initialized as a clean Git repository. This file is
ignored by Git. Do not list a repository that already exists unless you import
it into Terraform state first.

Supported values for `visibility` are `private` and `public`;
`version_control` accepts `Git` or `Tfvc`. The work item template can be
`Agile`, `Basic`, `CMMI`, `Scrum`, or a custom template already available in
the organization.

Set the Personal Access Token as an environment variable, not in `variables.tfvars` or another
Terraform file. For an interactive Bash session, for example:

```sh
read -rsp "Azure DevOps PAT: " AZDO_PERSONAL_ACCESS_TOKEN
export AZDO_PERSONAL_ACCESS_TOKEN
printf '\n'
```

If Azure DevOps reports that the identity has not been materialized, sign in
to the organization URL from `variables.tfvars` in a browser using the same
account that owns the PAT. Complete any invitation or first-time organization
setup, then create a new PAT for that account and retry. Confirm that the
account belongs to the organization and has the required permissions.

Do not commit the PAT, put it in a `.tfvars` file, or pass it as a command-line
argument. Unset it when finished:

```sh
unset AZDO_PERSONAL_ACCESS_TOKEN
```

## Create a project

Run commands from this directory:

```sh
terraform version
terraform init
terraform fmt -check
terraform validate
terraform plan -var-file="variables.tfvars"
terraform apply -var-file="variables.tfvars"
```

The `terraform version` output must show `Terraform v1.17.3`. If it shows a
different version, install or select Terraform 1.17.3 before continuing.

Review the plan before applying. Applying creates the projects and repositories
configured in `variables.tfvars`. Destroying this stack deletes all projects
and repositories managed by this state.

Terraform uses local state by default. Keep `terraform.tfstate` private and
back it up; do not commit it. For shared or production use, configure a secured
remote backend before managing the project as a team.
The state file is generated by Terraform; do not use it to configure input
variables or edit it manually.

The `project_ids` and `project_names` outputs are maps keyed by the project
identifiers. The `repository_remote_urls` output is keyed by
`<project-key>/<repository-name>`.

To manage a project that already exists, import it instead of creating a
duplicate:

```sh
terraform import -var-file="variables.tfvars" \
  'azuredevops_project.this["first-terraform-project"]' \
  "<project-name-or-project-guid>"
```
