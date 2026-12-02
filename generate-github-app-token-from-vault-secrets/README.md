# generate-github-app-token-from-vault-secrets

This composite GitHub Action (GHA) is intended to be used by Camunda teams to generate a GitHub token from GitHub App secrets (ID & Private Key) stored in Vault.

## Usage

This composite GHA can be used in any repository.

### Inputs
| Input name                          | Description                                                            |
|-------------------------------------|------------------------------------------------------------------------|
| github-app-id-vault-key             | The key of the Vault secret storing the ID of the GitHub App            |
| github-app-id-vault-path            | The path of the Vault secret storing the ID of the GitHub App           |
| github-app-private-key-vault-key    | The key of the Vault secret storing the private key of the GitHub App   |
| github-app-private-key-vault-path   | The path of the Vault secret storing the private key of the GitHub App  |
| vault-auth-method                   | The method to use to authenticate with Vault: `approle` or `jwt` (*)    |
| vault-auth-role-id                  | Deprecated. The Role Id for (Vault) App Role authentication (required when `vault-auth-method=approle`) |
| vault-auth-secret-id                | Deprecated. The Secret Id for (Vault) App Role authentication (required when `vault-auth-method=approle`) |
| vault-auth-jwt-path                 | The auth backend path for (Vault) JWT authentication (required when `vault-auth-method=jwt`) |
| vault-auth-jwt-role                 | The role for (Vault) JWT authentication (required when `vault-auth-method=jwt`) |
| vault-auth-jwt-audience             | The GitHub OIDC audience for (Vault) JWT authentication (required when `vault-auth-method=jwt`) |
| vault-url                           | The URL for the Vault endpoint                                          |
| skip-token-revoke                   | If truthy, the token will not be revoked when the current job is complete (optional) |
| owner                               | The owner of the GitHub App installation (defaults to current repository owner, optional). |
| repositories                        | Comma or newline-separated list of repositories for which the GitHub app token will be valid for(defaults to current repository if owner is unset, optional). If you want to generate a token that has access to all repositories of the owner, set this to `!all` and explicitely set an `owner`. |
| read-only                           | If `true`, the token can only read repository contents (`contents: read`), even when the GitHub App has more permissions. If `false` (default), the token has every permission granted to the GitHub App (optional). Set `true` when the job only checks out or reads repositories. |

> (*) Supports GitHub OIDC/JWT (`vault-auth-method=jwt`) and the deprecated App Role (`vault-auth-method=approle`) authentication, which emits a warning annotation and will be removed ([team-infrastructure#1076](https://github.com/camunda/team-infrastructure/issues/1076)). When using `jwt`, the calling job must grant `id-token: write` permission so GitHub can mint the OIDC token.

### Outputs
| Output name      | Description                       |
|------------------|-----------------------------------|
| token            | The generated GitHub token        |
| installation-id  | GitHub App installation ID        |
| app-slug         | GitHub App slug                   |

### Workflow Example

```yaml
---
name: example
on:
  pull_request:
jobs:
  configure-pr:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      id-token: write  # mint GitHub OIDC token for Vault JWT auth
    steps:
    - uses: camunda/infra-global-github-actions/generate-github-app-token-from-vault-secrets@<sha> # <family>-X.Y.Z
      with:
        github-app-id-vault-key: THE_KEY_NAME_OF_THE_VAULT_SECRET_STORING_THE_APP_ID
        github-app-id-vault-path: the/path/of/the/vault/secret/storing/the/app/id
        github-app-private-key-vault-key: THE_KEY_NAME_OF_THE_VAULT_SECRET_STORING_THE_APP_PRIVATE_KEY
        github-app-private-key-vault-path: the/path/of/the/vault/secret/storing/the/app/private/key
        vault-auth-method: jwt
        vault-auth-jwt-path: ${{ secrets.VAULT_JWT_PATH }}
        vault-auth-jwt-role: ${{ secrets.VAULT_JWT_ROLE }}
        vault-auth-jwt-audience: ${{ secrets.VAULT_JWT_AUDIENCE }}
        vault-url: ${{ secrets.VAULT_ADDR }}
        skip-token-revoke: false  # Optional, defaults to false if omitted
        owner: ${{ github.repository_owner }}  # Optional, defaults to current repository owner
        repositories: ${{ github.repository }}  # Optional, defaults to current repository
```

#### 🚫 Deprecated: AppRole authentication

AppRole emits a warning annotation and will be removed ([team-infrastructure#1076](https://github.com/camunda/team-infrastructure/issues/1076)).

```yaml
---
name: example
on:
  pull_request:
jobs:
  configure-pr:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      id-token: write  # mint GitHub OIDC token for Vault JWT auth
    steps:
    - uses: camunda/infra-global-github-actions/generate-github-app-token-from-vault-secrets@<sha> # <family>-X.Y.Z
      with:
        github-app-id-vault-key: THE_KEY_NAME_OF_THE_VAULT_SECRET_STORING_THE_APP_ID
        github-app-id-vault-path: the/path/of/the/vault/secret/storing/the/app/id
        github-app-private-key-vault-key: THE_KEY_NAME_OF_THE_VAULT_SECRET_STORING_THE_APP_PRIVATE_KEY
        github-app-private-key-vault-path: the/path/of/the/vault/secret/storing/the/app/private/key
        vault-auth-method: jwt
        vault-auth-jwt-path: ${{ secrets.VAULT_JWT_PATH }}
        vault-auth-jwt-role: ${{ secrets.VAULT_JWT_ROLE }}
        vault-auth-jwt-audience: ${{ secrets.VAULT_JWT_AUDIENCE }}
        vault-url: ${{ secrets.VAULT_ADDR }}
        skip-token-revoke: false  # Optional, defaults to false if omitted
        owner: ${{ github.repository_owner }}  # Optional, defaults to current repository owner
        repositories: ${{ github.repository }}  # Optional, defaults to current repository
```

### Token Generation

The generated token is created using the [create-github-app-token](https://github.com/actions/create-github-app-token/) action. For more details on how the token is generated and its use, please refer to the documentation of the create-github-app-token action.
