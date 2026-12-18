# UTU Cloud Infrastructure & DevOps Assignment

A modular Terraform + Flask + Docker + AKS + GitHub Actions reference implementation.

## Design

- Terraform modules: networking, ACR, AKS, optional connectivity test VM.
- Environment configuration: `terraform/environments/*.tfvars`.
- Terraform CLI workspaces: `dev`, `test`, `prod`.
- Azure Storage remote state (bootstrap separately).
- Separate GitHub Actions workflows for infrastructure and application delivery.
- Azure China is the example target; Azure Global is also configurable.

> This is a deployment template, not a guarantee that every SKU is available in every subscription/region.
> Verify quota, regional SKU availability, Azure China service availability, and your organization's policies before applying.

## Repository layout

```text
.
├── app/
├── k8s/
├── scripts/
├── terraform/
│   ├── environments/
│   ├── modules/
│   │   ├── networking/
│   │   ├── acr/
│   │   ├── aks/
│   │   └── connectivity-test-vm/
│   ├── backend/
│   └── *.tf
└── .github/workflows/
```

## 1. Prerequisites

- Azure subscription and permissions to create resource groups, networking, AKS, ACR, role assignments, and a Storage Account for Terraform state.
- Azure CLI, Terraform >= 1.6, Docker, kubectl.
- A globally unique ACR name (5–50 lowercase alphanumeric characters).
- For GitHub deployment: a Microsoft Entra application/service principal and the required role assignments.

For Azure China:
```bash
az cloud set --name AzureChinaCloud
az login
az account set --subscription "<SUBSCRIPTION_ID>"
```

For Azure Global:
```bash
az cloud set --name AzureCloud
az login
az account set --subscription "<SUBSCRIPTION_ID>"
```

## 2. Bootstrap remote Terraform state

The state storage account must exist before Terraform can initialize its remote backend. Run:

```bash
# Azure China
./scripts/bootstrap-state.sh china <STATE_RESOURCE_GROUP> <STATE_STORAGE_ACCOUNT> <LOCATION>

# Azure Global
./scripts/bootstrap-state.sh public <STATE_RESOURCE_GROUP> <STATE_STORAGE_ACCOUNT> <LOCATION>
```

Example:
```bash
./scripts/bootstrap-state.sh china utu-tfstate-rg ututfstate2026 chinanorth2
```

Storage account names must be globally unique, 3–24 lowercase letters/numbers. The script creates a private blob container named `tfstate`.

Then copy the relevant backend example:
```bash
cp terraform/backend/china.hcl.example terraform/backend.hcl
```

Edit `terraform/backend.hcl` with the actual storage account and resource group values. Do not commit `backend.hcl`; it is ignored by `.gitignore`.

Initialize:
```bash
cd terraform
terraform init -backend-config=backend.hcl
```

The AzureRM backend uses Azure CLI authentication by default when running locally. For CI, use an identity with appropriate data-plane access to the blob container (for example, Storage Blob Data Contributor) and configure the backend authentication method according to your organization.

## 3. Configure environment and workspace

Edit the relevant file:
- `environments/china-dev.tfvars`
- `environments/china-test.tfvars`
- `environments/china-prod.tfvars`
- `environments/global-dev.tfvars`

Set at least:
- `subscription_id`
- `prefix`
- `acr_name` (globally unique)
- `admin_cidr` if enabling the optional test VM
- `github_actions_object_id` (Entra service principal **object ID**, not client ID) if Terraform should create GitHub deployment role assignments.

Workspace and tfvars should match:
```bash
terraform workspace new dev   # first time only
terraform workspace select dev
terraform plan -var-file=environments/china-dev.tfvars
terraform apply -var-file=environments/china-dev.tfvars
```

For another environment:
```bash
terraform workspace new test
terraform workspace select test
terraform plan -var-file=environments/china-test.tfvars
```

Use one workspace per environment consistently. Do not use workspaces as a security boundary between teams or subscriptions; use separate state storage/accounts or backend keys for stronger isolation.

## 4. Terraform validation

```bash
terraform fmt -recursive
terraform validate
terraform plan -var-file=environments/china-dev.tfvars
```

The default dev configuration leaves the connectivity VM disabled to avoid unnecessary cost. To test the data plane, set `enable_connectivity_test_vm = true`, provide `admin_cidr` and an SSH public key, then apply.

## 5. Verify infrastructure and VNet peering

```bash
./scripts/verify-infrastructure.sh <RESOURCE_GROUP> <AKS_VNET_NAME> <SHARED_VNET_NAME>
```

Both peering directions should show `Connected`.

If the test VM is enabled, obtain its private IP:
```bash
terraform output -raw connectivity_test_vm_private_ip
```

From an AKS pod, test the VM's HTTP endpoint (port 8080):
```bash
kubectl run netcheck --rm -it --restart=Never \
  --image=curlimages/curl -- \
  curl --connect-timeout 5 "http://<TEST_VM_PRIVATE_IP>:8080/"
```

The VM allows TCP/8080 from the AKS node subnet. NSGs, custom routes, firewalls, and host-level rules can still affect reachability.

## 6. Build and run the application locally

```bash
docker build -t utu-sample-app:local ./app
docker run --rm -p 8080:8080 utu-sample-app:local
curl http://localhost:8080/health
```

## 7. GitHub Actions setup

Create repository variables:
- `AZURE_ENVIRONMENT`: `AzureChinaCloud` or `AzureCloud`
- `AZURE_AUTH_MODE`: `OIDC` or `SP`
- `AZURE_SUBSCRIPTION_ID`
- `AZURE_TENANT_ID`
- `AZURE_CLIENT_ID`
- `ACR_NAME`
- `ACR_LOGIN_SERVER` (China: `<name>.azurecr.cn`; Global: `<name>.azurecr.io`)
- `RESOURCE_GROUP`
- `AKS_CLUSTER`
- `AZURE_OIDC_AUDIENCE` only if your cloud/tenant federation configuration requires a non-default audience.

For OIDC, create a Federated Credential that exactly matches the GitHub repository and branch/environment subject. Store `AZURE_CLIENT_ID` as a repository variable. Do not create a client secret for OIDC.

For the Service Principal fallback, create repository secret `AZURE_CREDENTIALS` containing the JSON expected by `azure/login`:
```json
{
  "clientId": "...",
  "clientSecret": "...",
  "subscriptionId": "...",
  "tenantId": "...",
  "activeDirectoryEndpointUrl": "https://login.partner.microsoftonline.cn/",
  "resourceManagerEndpointUrl": "https://management.chinacloudapi.cn/"
}
```
For Azure Global, use the corresponding public-cloud endpoints or omit optional endpoint fields as appropriate. Protect and rotate this secret; never commit it.

Required Azure role assignments for the GitHub deployment identity:
- `AcrPush` on the ACR.
- `Azure Kubernetes Service Cluster User Role` on the AKS resource (to retrieve user credentials).
- `Azure Kubernetes Service RBAC Writer` on the AKS resource (for namespace-scoped or cluster-scoped Kubernetes writes as appropriate).

The AKS kubelet identity separately receives `AcrPull` on ACR. Do not confuse the GitHub identity with the kubelet identity.

If using Terraform to create GitHub role assignments, set `github_actions_object_id` to the service principal's **object ID**. Role assignments can take time to propagate.

### OIDC and Azure China

Use OIDC where the exact cloud, tenant, GitHub subject, and audience configuration has been tested end-to-end. Do not assume a public-cloud OIDC audience is correct for every sovereign cloud setup. If federation cannot be made to work in the target tenant, use the documented SP-secret fallback temporarily, with rotation and least privilege.

The application workflow supports both modes. For OIDC, configure the audience only when required by the federation setup.

## 8. Application pipeline

`.github/workflows/app-deploy.yml`:
- Lints Python.
- Builds and pushes an immutable image tagged with the Git commit SHA.
- Retrieves AKS credentials.
- Applies Kubernetes manifests and waits for rollout completion.

The AKS API endpoint must be reachable from the GitHub-hosted runner. If the cluster is private, use a self-hosted runner with network connectivity to the cluster.

## 9. Infrastructure pipeline

`.github/workflows/terraform.yml` runs `fmt`, `validate`, and `plan` on pull requests. Apply is manual (`workflow_dispatch`) and should be protected with GitHub Environments/approvals in production.

Configure GitHub variables for:
- `TF_WORKSPACE`
- `TF_VAR_subscription_id`
- `TF_VAR_prefix`
- `TF_VAR_location`
- `TF_VAR_azure_environment`
- `TF_VAR_acr_name`
- `TF_VAR_github_actions_object_id` (optional)
- `TF_VAR_enable_connectivity_test_vm` (optional)

Also configure remote backend values as repository variables or a protected environment. The workflow expects:
- `TF_STATE_RESOURCE_GROUP`
- `TF_STATE_STORAGE_ACCOUNT`
- `TF_STATE_CONTAINER` (normally `tfstate`)
- `TF_STATE_KEY` (for example `utu.tfstate`)

The workflow configures the backend for Azure AD data-plane authentication (`use_azuread_auth = true`). Grant the CI identity **Storage Blob Data Contributor** on the state container/storage account.

For a real deployment, use a dedicated infrastructure identity with role assignment permissions and blob data-plane access. Keep infrastructure and application identities separate where practical.

## 10. Cleanup

After capturing evidence:
```bash
cd terraform
terraform workspace select dev
terraform destroy -var-file=environments/china-dev.tfvars
```

Do not delete the state storage account until all workspaces/states have been safely archived or removed.

## Evidence to submit

1. Terraform plan/apply output.
2. Both VNet peering directions showing `Connected`.
3. AKS nodes and application pods in `Running` / `Ready`.
4. Service endpoint and `/health` response.
5. GitHub Actions successful build/push/deploy run.
6. Optional: curl from an AKS pod to the private test VM IP.
