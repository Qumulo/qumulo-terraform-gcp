<!-- BEGIN_TF_DOCS -->

<a target="_blank" href="https://qumulo.com/"><img src="./images/qumulo-scale-anywhere-logo.webp" style="width:150px;height:53px;"></a>

# Deploying Cloud Native Qumulo (CNQ) on GCP with Terraform [![Latest Release](https://img.shields.io/github/release/qumulo/qumulo-terraform-gcp.svg)](https://github.com/qumulo/qumulo-terraform-gcp/releases)
This repository contains Terraform which deploys GCS buckets and a CNQ cluster with 3 or more instances on GCP.
NOTE: as of version 3.0 this Terraform uses the Qumulo GCP Provider.  This greatly simplifies Terraform operations and makes compute elasticity changes even more elegant.  To learn more about the provider read the [provider docs](https://qumulo.github.io/terraform-provider-qumulo-cloud/).

## Configure Terraform backend.tf
This Terraform defaults to store state on GCS.  As such the ./backend.tf must both be configured with the GCS bucket you choose to store state in.
Note you can't put variables in the backend.tf config, which is why this note is here. If you call this Terraform as a module the backend.tf will be ignored.

## Getting Started with Cloud Native Qumulo (CNQ)
For an overview of CNQ, its reference architecture, and limits, see [How Cloud Native Qumulo Works](https://docs.qumulo.com/cloud-native-gcp-administrator-guide/getting-started/how-cloud-native-qumulo-works.html) and for prerequisites and detailed instructions, see [Deploying Cloud Native Qumulo on GCP with Terraform](https://docs.qumulo.com/cloud-native-gcp-administrator-guide/getting-started/terraform.html) on the Documentation Portal.

Qumulo Core >= 7.11.0 is required for this Terraform

> ✅ **Tip:** For help with deployment, configuration, updates, scaling out your cluster, and best practices for high performance, [message us on Slack](https://docs.qumulo.com/contacting-qumulo-care-team.html).


---

### Standard Deployment Example

```hcl
module "cloud_native_qumulo" {
  source = "git::https://github.com/Qumulo/qumulo-terraform-gcp.git?ref=v3.0"
  # *********** GCP Variables ***********
  #-----------REQUIRED-------------------
  deployment_name    = "my-deployment-name"
  availability_zones = ["us-west1-a"]
  machine_type       = "z3-highmem-8-highlssd"
  project_id         = "my-project-id"
  region             = "us-west1"
  subnetwork         = "my-subnetwork-name"

  #------------OPTIONAL------------------
  allow_cidrs               = null
  kms_key_name              = null
  node_image                = null
  node_image_family         = null
  node_image_project        = null
  provisioner_image         = null
  provisioner_image_family  = null
  provisioner_image_project = null
  provisioner_machine_type  = null
  service_account_email     = null
  labels = {
    owner      = "owners-name"
    department = "owners-department"
    purpose    = "owners-purpose"
  }

  # ***** Qumulo Cluster Variables ******
  #-----------REQUIRED-------------------
  admin_pwd_or_secrets_name       = "projects/<project_id>/secrets/<secret_id>"
  cluster_name                    = "CNQ-GCP"
  cluster_product_type            = "HOT"
  deletion_protection             = true
  nexus_api_token_or_secrets_name = "projects/<project_id>/secrets/<secret_id>"
  node_count                      = 3

  #------------OPTIONAL------------------
  cluster_stall_window_minutes  = 20
  cluster_version               = null
  floating_ip_count             = 12
  node_replacement_when_changed = null
  provider_timeout_minutes      = 30
  soft_capacity_limit_tb        = null
}

output "outputs_cloud_native_qumulo" {
  value = module.cloud_native_qumulo
}
```

## NeuralSearch (optional)

NeuralSearch is a Qumulo appliance that indexes the files on your cluster and serves a search UI. This module deploys it as a single GCE VM in the cluster VPC. It is off by default. The module uses the `qumulo_neuralsearch_gcp` provider resource, which requires Qumulo provider 1.4.36 or later.

### Enable NeuralSearch

Set these variables in `terraform.tfvars` or in your module block.

```hcl
ns_provision     = true
ns_allow_cidrs   = null # CIDR blocks allowed to reach the UI on TCP 443. Null allows the cluster VPC CIDR.
ns_instance_type = null # Null uses the provider default (n2d-standard-16).
```

Deletion protection follows `deletion_protection` for the Qumulo Cluster.

### Networking requirements

- The appliance subnet needs outbound HTTPS (for example through a NAT gateway) to `qumulo-neuralsearch.s3.us-west-2.amazonaws.com`, `get.docker.com`, `download.docker.com`, `public.ecr.aws`, the Ubuntu package mirrors`. If any are blocked, the apply waits until `provider_timeout_minutes` expires.
- The appliance must reach the cluster on TCP 8000 and NFS. The default `allow_cidrs` covers this because the VPC CIDR is always included. If you bring your own cluster security group with `cluster_security_group_id`, add these rules yourself.
- The UI listens on TCP 443 at the appliance private IP. Add peered VPC, VPN, or Direct Connect ranges to `neuralsearch_allow_cidrs` to reach it from outside the VPC.

### First-boot wizard

1. Open the `neuralsearch_ui_url` output in a browser. Expect a self-signed certificate warning.
2. Enter either a floating IP or the DNS name of your cluster.
3. Sign in with a cluster account that holds the Administrators or Observers role.

### Access the appliance

The appliance has no public IP. Open a shell through the GCP Console with the `neuralsearch_instance_id` output.

### Limitations

The `qumulo_neuralsearch_gcp` resource does not support `terraform import`.

---

## NeuralProtect (Optional)

Deploys a Qumulo NeuralProtect appliance alongside an existing Qumulo cluster on GCP.

### Bootstrap and network prerequisites

First-boot bootstrap always runs `apt-get update` and `dist-upgrade` from the cloud provider's Ubuntu archive mirrors. Bootstrap tools (`curl`, `gnupg`, and cloud-specific extras) and Docker (>= 20.10, `docker-ce` or `docker.io`) are installed only when missing; pre-baked images that already include them skip those apt steps. When Docker is not already on the VM image, bootstrap tries `docker.io` from those mirrors first and falls back to Docker CE from the **Nexus artifacts proxy** (`<nexus-api>/artifacts/docker/`) when public apt is blocked.

The Elastio `.deb` is fetched from the **Nexus artifacts proxy** for your Qumulo Nexus environment (for example `https://api.nexus.qumulo.com/artifacts/elastio/...`). The provider resolves `package_url` from that proxy when omitted. Explicit `package_url` values must be served from that proxy path unless `bootstrap_allow_public_internet` is set; public URLs (for example direct object-store links) are rejected at plan time when locked down.

The Threat Detection VM needs outbound HTTPS to your Qumulo Nexus API (artifacts proxy, fleet-service license channel, and appliance registration) and to your cloud provider APIs.

Custom or hardened images must include `curl`, `gnupg`, and `python3` (installed from apt by default). Bootstrap reads the cluster bearer from the dedicated TD Secrets Manager secret via the instance profile. Missing Elastio package dependencies may be satisfied from the image's Ubuntu apt sources during `dpkg` install.

### Example Usage

```hcl
np_deletion_protection = true
np_instance_type       = "n4d-standard-16"
np_provision           = true
```
### Accessing the NeuralProtect Dashboard

The NeuralProtect dashboard and configuration options are accessed via Qumulo Nexus.  Select your cluster and then choose the Threat Detection Tab.

### Accessing the NeuralProtect VM

The TD VM has no public IP and no inbound rules from the Internet. Operators reach it via GCP Console via SSH. 

### Deletion Protection

Set `np_deletion_protection = true` to protect the appliance VM instance with termination protection. Deleting a protected appliance is a deliberate two-step: set `np_deletion_protection = false`, run `terraform apply`, then run `terraform destroy`. Running destroy without the intermediate apply is refused, because the gate reads the prior state.

**Replacement interaction:** most of this resource's attributes (for example `os_disk_size_gb`) force replacement, and a replacement starts with a delete — so any replace-triggering change on a protected appliance is refused by the same gate. It takes **two separate applies**: first apply `deletion_protection = false` alone, then apply the replacing change. Combining both in one apply still fails because the replacement's delete reads the prior (protected) state. `create_before_destroy` does not avoid this: appliance resource names are deterministic from the cluster UUID, so a replacement instance cannot coexist with the protected one. This is intentional — a protected appliance cannot be silently recreated.

---

## Terraform Documentation

> ℹ️ **Note:** This repository uses documentation generated with Terraform-Docs.

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11.0 |
| <a name="requirement_google"></a> [google](#requirement\_google) | 8.8.1 |
| <a name="requirement_null"></a> [null](#requirement\_null) | >= 3.1 |
| <a name="requirement_qumulo"></a> [qumulo](#requirement\_qumulo) | >= 1.4.39 |
| <a name="requirement_random"></a> [random](#requirement\_random) | >= 3.1 |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_admin_pwd_or_secrets_name"></a> [admin\_pwd\_or\_secrets\_name](#input\_admin\_pwd\_or\_secrets\_name) | Provide either a plaintext administrator password or an GCP Secrets name. | `string` | n/a | yes |
| <a name="input_allow_cidrs"></a> [allow\_cidrs](#input\_allow\_cidrs) | OPTIONAL: CIDR blocks allowed to access the cluster | `list(string)` | `null` | no |
| <a name="input_availability_zones"></a> [availability\_zones](#input\_availability\_zones) | GCP AZs for the Qumulo GCE VMs.  Specify a single AZ or three unique AZs in the region for a multi-AZ cluster. | `list(string)` | n/a | yes |
| <a name="input_bucket_name_prefix"></a> [bucket\_name\_prefix](#input\_bucket\_name\_prefix) | OPTIONAL: User defined string to pre-pend to the bucket names. | `string` | `null` | no |
| <a name="input_cluster_dns_name"></a> [cluster\_dns\_name](#input\_cluster\_dns\_name) | OPTIONAL: DNS Name for the cluster.  Leave null to automatically pickup the QDNS or NLB DNS name. | `string` | `null` | no |
| <a name="input_cluster_fqdn"></a> [cluster\_fqdn](#input\_cluster\_fqdn) | OPTIONAL: Fully qualified domain name for Qumulo DNS | `string` | `null` | no |
| <a name="input_cluster_name"></a> [cluster\_name](#input\_cluster\_name) | Cluster name (2-15 alphanumeric characters). Used as a prefix for GCP resources created for this cluster. | `string` | n/a | yes |
| <a name="input_cluster_product_type"></a> [cluster\_product\_type](#input\_cluster\_product\_type) | Cluster storage product type (immutable after creation). HOT: Optimized for frequently accessed data. COLD: Optimized for archival/infrequently accessed data. | `string` | n/a | yes |
| <a name="input_cluster_stall_window_minutes"></a> [cluster\_stall\_window\_minutes](#input\_cluster\_stall\_window\_minutes) | OPTIONAL: The time after which Terraform will abondon the provider deployment if the Qumulo cluster is not progressing with the deployment. In minutes. | `number` | `20` | no |
| <a name="input_cluster_version"></a> [cluster\_version](#input\_cluster\_version) | OPTIONAL: Qumulo software version. Defaults to latest. Immutable after creation. Upgrade version via cluster UI/API. | `string` | `null` | no |
| <a name="input_deletion_protection"></a> [deletion\_protection](#input\_deletion\_protection) | Enables GCE Termination protection and prevents Terraform from destroying non-empty GCS Buckets | `bool` | `true` | no |
| <a name="input_deployment_name"></a> [deployment\_name](#input\_deployment\_name) | Cluster name (2-15 alphanumeric characters). Used as a prefix for GCP resources created for this cluster. | `string` | n/a | yes |
| <a name="input_floating_ip_count"></a> [floating\_ip\_count](#input\_floating\_ip\_count) | OPTIONAL: Number of floating IPs. Must be 0, or between 3 and 100. NOT applicable with multi-AZ deployments. | `number` | `12` | no |
| <a name="input_kms_key_name"></a> [kms\_key\_name](#input\_kms\_key\_name) | OPTIONAL: KMS key name for encrypting GCP services like Persistent Disk and GCS (immutable after creation). Qumulo encrypts all data independent of GCP default or KMS keys. | `string` | `null` | no |
| <a name="input_labels"></a> [labels](#input\_labels) | OPTIONAL: Labels to apply to all GCP resources created for this cluster. | `map(string)` | `null` | no |
| <a name="input_machine_type"></a> [machine\_type](#input\_machine\_type) | GCE machine type for the cluster. Prefer z3-highmem.  Supported families include n2-highmem, n2d-highmem, or z3-highmem. | `string` | n/a | yes |
| <a name="input_nexus_api_token_or_secrets_name"></a> [nexus\_api\_token\_or\_secrets\_name](#input\_nexus\_api\_token\_or\_secrets\_name) | Provide either a plaintext Nexus API token or an GCP Secrets Name for the token. | `string` | n/a | yes |
| <a name="input_node_count"></a> [node\_count](#input\_node\_count) | Number of nodes in the cluster. Valid values: 1 (single node), or 3-24. 1 and 4 not allowed for multi-AZ. | `number` | n/a | yes |
| <a name="input_node_hooks_files"></a> [node\_hooks\_files](#input\_node\_hooks\_files) | OPTIONAL: Pre and post userdata hooks files for Cluster Nodes. | `map(string)` | `null` | no |
| <a name="input_node_image"></a> [node\_image](#input\_node\_image) | OPTIONAL: Pinned image for cluster nodes (partial form, e.g. projects/PROJECT/global/images/IMAGE). Takes precedence over node\_image\_project / node\_image\_family when both are set. | `string` | `null` | no |
| <a name="input_node_image_family"></a> [node\_image\_family](#input\_node\_image\_family) | OPTIONAL: Image family for cluster nodes. Set to an empty string or omit to fall back to ubuntu-2404-lts-amd64 at deploy time. | `string` | `null` | no |
| <a name="input_node_image_project"></a> [node\_image\_project](#input\_node\_image\_project) | OPTIONAL: GCP project containing the cluster node image family. Set to an empty string or omit to fall back to ubuntu-os-cloud at deploy time. | `string` | `null` | no |
| <a name="input_node_replacement_when_changed"></a> [node\_replacement\_when\_changed](#input\_node\_replacement\_when\_changed) | OPTIONAL: Changing the random string will trigger a node replacement with the same GCE instance type. A typical use case would be to put in yyyy-mm-dd that you trigger a replace. | `string` | `null` | no |
| <a name="input_np_deletion_protection"></a> [np\_deletion\_protection](#input\_np\_deletion\_protection) | OPTIONAL: Causes Terraform to throw an error upon destroy for the NeuralProtect resource.  Safegaurd your NeuralProtect instance.  Set to false to destroy. | `bool` | `true` | no |
| <a name="input_np_machine_type"></a> [np\_machine\_type](#input\_np\_machine\_type) | OPTIONAL: NeuralProtect GCE machine type. | `string` | `null` | no |
| <a name="input_np_provision"></a> [np\_provision](#input\_np\_provision) | OPTIOINAL: true/false to enable deployment of NeuralProtect. | `bool` | `false` | no |
| <a name="input_ns_allow_cidrs"></a> [ns\_allow\_cidrs](#input\_ns\_allow\_cidrs) | OPTIONAL: CIDR blocks allowed to reach the NeuralSearch UI on TCP 443. Defaults to the cluster VPC CIDR. Add peered VPC, VPN, or Direct Connect ranges here. | `list(string)` | `null` | no |
| <a name="input_ns_machine_type"></a> [ns\_machine\_type](#input\_ns\_machine\_type) | OPTIONAL: NeuralSearch GCE machine type. Null uses the provider default (n2d-standard-16). | `string` | `null` | no |
| <a name="input_ns_provision"></a> [ns\_provision](#input\_ns\_provision) | OPTIONAL: true/false to enable deployment of the NeuralSearch appliance. | `bool` | `false` | no |
| <a name="input_project_id"></a> [project\_id](#input\_project\_id) | GCP project id | `string` | n/a | yes |
| <a name="input_provider_timeout_minutes"></a> [provider\_timeout\_minutes](#input\_provider\_timeout\_minutes) | The total time after which Terraform will abondon the provider deployment of the Qumulo cluster and timeout. In minutes. | `number` | `30` | no |
| <a name="input_provisioner_hooks_files"></a> [provisioner\_hooks\_files](#input\_provisioner\_hooks\_files) | OPTIONAL: Pre and post userdata hooks files for the provisioner. | `map(string)` | `null` | no |
| <a name="input_provisioner_image"></a> [provisioner\_image](#input\_provisioner\_image) | OPTIONAL: Pinned image for the provisioner VM (partial form, e.g. projects/PROJECT/global/images/IMAGE). Takes precedence over node\_image\_project / node\_image\_family when both are set. | `string` | `null` | no |
| <a name="input_provisioner_image_family"></a> [provisioner\_image\_family](#input\_provisioner\_image\_family) | OPTIONAL: Image family for provisioner VM. Set to an empty string or omit to fall back to ubuntu-2404-lts-amd64 at deploy time. | `string` | `null` | no |
| <a name="input_provisioner_image_project"></a> [provisioner\_image\_project](#input\_provisioner\_image\_project) | OPTIONAL: GCP project containing the provisioner VM family. Set to an empty string or omit to fall back to ubuntu-os-cloud at deploy time. | `string` | `null` | no |
| <a name="input_provisioner_machine_type"></a> [provisioner\_machine\_type](#input\_provisioner\_machine\_type) | OPTIONAL: Machine type for the provisioner VM. Falls back to e2-standard-4 at deploy time when omitted. | `string` | `null` | no |
| <a name="input_region"></a> [region](#input\_region) | GCP region for deployment | `string` | n/a | yes |
| <a name="input_service_account_email"></a> [service\_account\_email](#input\_service\_account\_email) | OPTIONAL: Pre-existing service account email for cluster nodes. A service account is created if omitted. Cannot be changed after the cluster is created. | `string` | `null` | no |
| <a name="input_soft_capacity_limit_tb"></a> [soft\_capacity\_limit\_tb](#input\_soft\_capacity\_limit\_tb) | OPTIONAL: Cluster soft capacity limit in TB (50 to 50000). Default is 2000TB per VM at first quorum formation. Can be increased to add storage, but cannot be decreased.  It's like a quota, unused capacity is not billed. | `number` | `null` | no |
| <a name="input_subnetwork"></a> [subnetwork](#input\_subnetwork) | Subnet for the deployment | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_applied_wrapper_version"></a> [applied\_wrapper\_version](#output\_applied\_wrapper\_version) | The version of the Qumulo Terraform Wrapper applied. |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | Name of the Qumulo cluster |
| <a name="output_cluster_soft_capacity_limit_tb"></a> [cluster\_soft\_capacity\_limit\_tb](#output\_cluster\_soft\_capacity\_limit\_tb) | Total capacity the cluster may consume.  Only used capacity is billed. |
| <a name="output_cluster_uuid"></a> [cluster\_uuid](#output\_cluster\_uuid) | UUID of the Qumulo cluster |
| <a name="output_deployment_unique_name"></a> [deployment\_unique\_name](#output\_deployment\_unique\_name) | Unique deployment identifier |
| <a name="output_endpoint_ips"></a> [endpoint\_ips](#output\_endpoint\_ips) | Client-facing IPs. Floating IPs if configured, otherwise primary IPs. |
| <a name="output_endpoints"></a> [endpoints](#output\_endpoints) | Connection endpoints for various protocols |
| <a name="output_neuralprotect_private_ip"></a> [neuralprotect\_private\_ip](#output\_neuralprotect\_private\_ip) | IP address for the NeuralProtect appliance. |
| <a name="output_neuralsearch_private_ip"></a> [neuralsearch\_private\_ip](#output\_neuralsearch\_private\_ip) | Private IP address of the NeuralSearch appliance. Null when NeuralSearch is not provisioned. |
| <a name="output_neuralsearch_ui_url"></a> [neuralsearch\_ui\_url](#output\_neuralsearch\_ui\_url) | URL of the NeuralSearch web UI. Null when NeuralSearch is not provisioned. |
| <a name="output_primary_ips"></a> [primary\_ips](#output\_primary\_ips) | Per-node primary IPs. Use these directly when no floating IPs are configured, or for per-node access. |
| <a name="output_provisioner_log"></a> [provisioner\_log](#output\_provisioner\_log) | CloudWatch Log for the provisioner |

---

## About This Repository
This repository uses the [MIT license](LICENSE). All contents Copyright &copy; 2026 [Qumulo, Inc.](https://qumulo.com), except where specified. All trademarks are property of their respective owners.

For more information about this repository, contact [Dack Busch](https://github.com/dackbusch) and [Gokul Kupparaj](https://github.com/gokulku).
<!-- END_TF_DOCS -->