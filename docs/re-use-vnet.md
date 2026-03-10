[← Back to *DEPLOYMENT* guide](DeploymentGuide.md)

# Using an Existing Virtual Network
This template **requires** an existing Virtual Network and subnets. It does not create a new VNet. Follow these steps to configure your deployment:
---
### 1. Go to Azure Portal
Go to https://portal.azure.com

### 2. Locate Your Virtual Network
In the search bar at the top, type "Virtual networks" and open the VNet you want to use.

### 3. Copy Resource IDs
From the VNet **Overview** page, copy the VNet resource ID.

From **Subnets**, open and copy the resource IDs for:
- AKS subnet (used by cluster nodes)
- Private Endpoints subnet (used by private endpoints — must have `privateEndpointNetworkPolicies` set to `Disabled`)

### 4. Set VNet and Subnet IDs in Your Environment
Run the following commands in your terminal:

```bash
azd env set AZURE_ENV_EXISTING_VNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>'
azd env set AZURE_ENV_EXISTING_AKS_SUBNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<aks-subnet-name>'
azd env set AZURE_ENV_EXISTING_PEPS_SUBNET_RESOURCE_ID '/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.Network/virtualNetworks/<vnet-name>/subnets/<private-endpoints-subnet-name>'
```

### 5. Validate Subnet Configuration
Before deployment, verify these requirements in the existing VNet:
- Subnet IDs are from the same VNet.
- The private endpoints subnet has private endpoint network policies disabled.
- The AKS subnet has enough free IP addresses for node scale-out.

Run the preflight script to validate IDs and required networking settings:

```powershell
.\Deployment\validate-existing-vnet.ps1
```

The script automatically reads values from your active `azd` environment when available.

### 6. Continue Deployment
Proceed with the next steps in the [deployment guide](DeploymentGuide.md).
