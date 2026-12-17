# ****************************** QUMULO PROVIDER VARIABLES ********************
# *********** GCP Variables ***********
# deployment_name               - A name for this deployment, lower case, 2-36 characters.
# availability_zones            - GCP AZs for the Qumulo GCE VMs.  Specify a single AZ or three unique AZs in the region for a multi-AZ cluster.
# machine_type                  - GCE machine type for the cluster. Prefer z3-highmem.  Supported families include n2-highmem, n2d-highmem, or z3-highmem.
# project_id                    - GCP project id.  For shared VPC deployments this is the service project, not the host project
# region                        - GCP region for deployment.
# subnet_network                - Subnet for the deployment.  For shared VPC deployments this is the self link to the host project's subnet like: projects/my-host-project/regions/us-central1/subnetworks/shared-subnet
# allow_cidrs                   - (OPTIONAL) CIDR blocks allowed to access the cluster (the VPC CIDR is used by default). Production clusters should restrict to known client/management networks. ie: 10.0.1.0/24
# kms_key_name                  - (OPTIONAL) KMS key name for encrypting GCP services like Persistent Disk and GCS (immutable after creation). Qumulo encrypts all data independent of GCP default or KMS keys.
# node_image                    - (OPTIONAL) Pinned image for cluster nodes (partial form, e.g. projects/PROJECT/global/images/IMAGE). Takes precedence over node_image_project / node_image_family when both are set. 
# node_image_family             - (OPTIONAL) Image family for cluster nodes. Set to an empty string or omit to fall back to ubuntu-2404-lts-amd64 at deploy time.
# node_image_project            - (OPTIONAL) GCP project containing the cluster node image family. Set to an empty string or omit to fall back to ubuntu-os-cloud at deploy time.
# provisioner_image             - (OPTIONAL) Pinned image for the provisioner VM (partial form, e.g. projects/PROJECT/global/images/IMAGE). Takes precedence over node_image_project / node_image_family when both are set.
# provisioner_image_family      - (OPTIONAL) Image family for provisioner VM. Set to an empty string or omit to fall back to ubuntu-2404-lts-amd64 at deploy time.
# provisioner_image_project     - (OPTIONAL) GCP project containing the provisioner VM family. Set to an empty string or omit to fall back to ubuntu-os-cloud at deploy time.
# provisioner_machine_type      - (OPTIONAL) Machine type for the provisioner VM. Falls back to e2-standard-4 at deploy time when omitted.
# service_account_email         - (OPTIONAL) Pre-existing service account email for cluster nodes. A service account is created if omitted. Cannot be changed after the cluster is created.
# labels                        - (OPTIONAL) Labels to apply to all GCP resources created for this cluster.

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
# admin_pwd_or_secrets_name       - The password may be provided as text OR may be pulled from GCP Secrets by referencing the name.  When creating a secret the key is: password. Admin password requirements:
#                                   8-128 characters long containing at least one uppercase letter, one lowercase letter, and one number or special character. Sensitive -- not stored in Terraform state.
# cluster_name                    - Cluster name (2-15 alphanumeric characters). Dash (-) is allowed if not the first or last character.
# cluster_product_type            - Cluster storage product type (immutable after creation). HOT: Optimized for frequently accessed data. COLD: Optimized for archival/infrequently accessed data.
# deletion_protection             - Causes Terraform to throw an error upon destroy for the Qumulo Cluster resource.  Safegaurd your cluster.  Default = true.  Set to false to destroy.
# nexus_api_token_or_secrets_name - Qumulo Nexus API token to register with Nexus. Obtain from https://nexus.qumulo.com/user/tokens. When creating a secret the key is: token
# node_count                      - Number of nodes in the cluster. Valid values: 1 (single node), or 3-24. 1 and 4 not allowed for multi-AZ.
# cluster_stall_window_minutes    - (OPTIONAL) The time after which Terraform will abondon the provider deployment if the Qumulo cluster is not progressing with the deployment. Default is 20 minutes.
# cluster_version                 - (OPTIONAL) Qumulo software version. Defaults to latest. Immutable after creation. Upgrade version via cluster UI/API.
# floating_ip_count               - (OPTIONAL) Number of floating IPs. Must be 0, or between 3 and 100. Default=12.
# node_replacement_when_changed   - (OPTIONAL) Changing the random string will trigger a node replacement with the same GCE VM type. A typical use case would be to put in yyyy-mm-dd that you trigger a replace.
# provider_timeout_minutes        - (OPTIONAL) The total time, in minutes, after which Terraform will abondon the provider deployment of the Qumulo cluster and timeout. Default is 30 minutes.
# soft_capacity_limit_tb          - (OPTIONAL) Cluster soft capacity limit in TB (50 to 50000). Default is 2000TB per instance at first quorum formation. Can be increased to add storage, but cannot be decreased.  It's like a quota, unused capacity is not billed."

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

# ***** Miscellaneous Variables *******
# If userdata needs to be completely overridden contact support@qumulo.com or your Qumulo SE/SA.  Typically most needs can be accomodated with these pre/post hooks. Hooks look in the /hook directory for the file.
# node_hooks          - OPTIONAL: Advanced use only.  Hooks run pre-user-data execution or post-user-data execution.  Override completely replaces user-data. Executed only on first boot cycle.  See the docs.
# provisioner_hooks   - OPTIONAL: Advanced use only.  Hooks run pre-user-data execution or post-user-data execution.   Override completely replaces user-data. Executed on every boot cycle.  See the docs.

node_hooks_files = {
  pre_run_file  = null
  post_run_file = null
  override_file = null
}
provisioner_hooks_files = {
  pre_run_file  = null
  post_run_file = null
  override_file = null
}

# ****************************** OPTIONAL MODULES *****************************

# ***** OPTIONAL NeuralProtect Deployment *****
# ----- Realtime Ransomware Detection with Qumulo NeuralProtect.  Additional charges apply.
# ----- Deploys a single GCE VM running Qumulo NeuralProtect in the cluster VPC and first subnet. 
# ----- Configured and monitored with the Qumulo Nexus UI.  Look for the Threat Detection tab for the cluster.
# ----- NOTE: This Terraform requires connectivity to the CNQ cluster to create the RBAC role.  If you only have GCP API connectivity in your Terraform environment this module will fail.
#
# cluster_dns_name                - DNS Name for the cluster.  Leave null to automatically pickup the QDNS or NLB DNS name.
#                                   Ignored if using floating IPs without QDNS.
# np_deletion_protection          - Causes Terraform to throw an error upon destroy for the NeuralProtect resource.  Safegaurd your NeuralProtect instance.  Default = true.  Set to false to destroy.
# np_machine_type                 - The GCE machine type for NeuralProtect. Default = null, which uses the provider default (n2d-standard-16).
# np_provision                    - true/false to enable deployment of the NeuralProtect.
cluster_dns_name       = null
np_deletion_protection = true
np_machine_type        = "n4d-standard-16"
np_provision           = false

# ***** OPTIONAL NeuralSearch Deployment *****
# ----- Realtime metadata index with natural language query and visualization.
# ----- Deploys a single GCP VM running Qumulo NeuralSearch in the cluster VPC and first subnet. 
# ----- The web UI is served on TCP 443 at the appliance private IP.
#
# -----  The appliance subnet needs outbound HTTPS (for example through a NAT gateway) to the following endpoints. Without them the apply waits until the provider timeout.
# -----    qumulo-neuralsearch.s3.us-west-2.amazonaws.com, get.docker.com, download.docker.com, public.ecr.aws, and Ubuntu package mirrors.
# -----  The appliance must reach the cluster on TCP 8000 and NFS. The default allow_cidrs covers this because the VPC CIDR is always included.
# -----  This is not automatic if you bring your own cluster security group (cluster_security_group_id).
# -----  Deletion protection follows deletion_protection because the realtime index is stored on the Qumulo Cluster, not the search instance.
#
# ns_allow_cidrs        - CIDR blocks allowed to reach the NeuralSearch UI on TCP 443.  Default = null, which allows the cluster VPC CIDR.
#                                       Add peered VPC, VPN, or Direct Connect ranges here.
# ns_machine_type       - GCE machine type.  Default = null, which uses the provider default (n2d-standard-16).
# ns_provision          - true/false to enable deployment of NeuralSearch.  Default = false.
ns_allow_cidrs  = null
ns_machine_type = "n4d-standard-16"
ns_provision    = false