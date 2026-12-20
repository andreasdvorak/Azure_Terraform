# Azure DevOps

This stack creates one project in an existing Azure DevOps organization and can
create additional Git repositories in that project. It does not create the
organization, pipelines, service connections, or other project resources.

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

Set the organization URL, project name, and description in
`variables.tfvars`. The file should contain values for these variables:

```hcl
organization_url    = "https://dev.azure.com/<organization>"
project_name        = "my-terraform-project"
project_description = "Managed by Terraform"
repository_names    = ["app", "infrastructure"]
```

`repository_names` may be an empty list if no additional repositories should be
created. Replace the example values before running Terraform. This file is
ignored by Git. Each named repository is initialized with a clean Git
repository. Do not list a repository that already exists unless you import it
into Terraform state first.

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

Review the plan before applying. Applying creates a project in the configured
organization. Destroying this stack deletes the project and its contents.

Terraform uses local state by default. Keep `terraform.tfstate` private and
back it up; do not commit it. For shared or production use, configure a secured
remote backend before managing the project as a team.

The `repository_remote_urls` output lists HTTPS clone URLs for repositories
managed by this stack.

To manage a project that already exists, import it instead of creating a
duplicate:

```sh
terraform import -var-file="variables.tfvars" \
  azuredevops_project.this "<project-name-or-project-guid>"
```
