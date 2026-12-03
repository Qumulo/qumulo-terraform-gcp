#MIT License

#Copyright (c) 2026 Qumulo, Inc.

#Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the Software), to deal 
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is 
# furnished to do so, subject to the following conditions =

#The above copyright notice and this permission notice shall be included in all 
#copies or substantial portions of the Software.

#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR 
#IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
#FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE 
#AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER 
#LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, 
#OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE 
#SOFTWARE.

variable "admin_pwd_or_secrets_name" {
  type        = string
  sensitive   = true
  description = "Provide either a plaintext administrator password or an GCP Secrets name."

  validation {
    condition = (
      # Option A: Valid GCP Secret Manager Resource Path Format
      # Matches either 'projects/<project>/secrets/<secret>' or 'projects/<project>/secrets/<secret>/versions/<version>'
      can(regex("^projects/[^/]+/secrets/[^/]+(/versions/[^/]+)?$", var.admin_pwd_or_secrets_name)) ||

      # Option B: Plaintext Password Criteria (broken into simple, absolute checks)
      # Option B: Plaintext Password Criteria
      (
        length(var.admin_pwd_or_secrets_name) >= 8 &&
        length(var.admin_pwd_or_secrets_name) <= 128 &&
        can(regex("[A-Z]", var.admin_pwd_or_secrets_name)) &&  # At least one uppercase letter
        can(regex("[a-z]", var.admin_pwd_or_secrets_name)) &&  # At least one lowercase letter
        can(regex("[^a-zA-Z]", var.admin_pwd_or_secrets_name)) # At least one character that is NOT a letter (number or symbol)
      )
    )
    error_message = "The admin_pwd_or_secrets_name must be either a valid GCP Secrets path/name, or a password that is 8-128 characters long containing at least one uppercase letter, one lowercase letter, and one number or special character."
  }
}

variable "allow_cidrs" {
  description = "OPTIONAL: CIDR blocks allowed to access the cluster"
  type        = list(string)
  default     = null
  nullable    = true
}

variable "availability_zones" {
  description = "GCP AZs for the Qumulo GCE VMs.  Specify a single AZ or three unique AZs in the region for a multi-AZ cluster."
  type        = list(string)
}

variable "bucket_name_prefix" {
  description = "OPTIONAL: User defined string to pre-pend to the bucket names."
  type        = string
  default     = null
  nullable    = true
}

variable "cluster_dns_name" {
  description = "OPTIONAL: DNS Name for the cluster.  Leave null to automatically pickup the QDNS or NLB DNS name."
  type        = string
  default     = null
  nullable    = true
}

variable "cluster_fqdn" {
  description = "OPTIONAL: Fully qualified domain name for Qumulo DNS"
  type        = string
  default     = null
  validation {
    condition = var.cluster_fqdn == null || try(
      length(var.cluster_fqdn) <= 64 &&
      can(regex("^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$", var.cluster_fqdn)), false
    )
    error_message = "The fqdn must use lowercase, start and end with letters only, and may contain . and -"
  }
}

variable "cluster_name" {
  description = "Cluster name (2-15 alphanumeric characters). Used as a prefix for GCP resources created for this cluster."
  type        = string
  nullable    = false
}

variable "cluster_product_type" {
  description = "Cluster storage product type (immutable after creation). HOT: Optimized for frequently accessed data. COLD: Optimized for archival/infrequently accessed data."
  type        = string
  nullable    = false
}

variable "cluster_stall_window_minutes" {
  description = "OPTIONAL: The time after which Terraform will abondon the provider deployment if the Qumulo cluster is not progressing with the deployment. In minutes."
  type        = number
  default     = 20
  nullable    = false
}

variable "cluster_version" {
  description = "OPTIONAL: Qumulo software version. Defaults to latest. Immutable after creation. Upgrade version via cluster UI/API."
  type        = string
  default     = null
  nullable    = true
}

variable "deletion_protection" {
  description = "Enables GCE Termination protection and prevents Terraform from destroying non-empty GCS Buckets"
  type        = bool
  default     = true
}

variable "deployment_name" {
  description = "Cluster name (2-15 alphanumeric characters). Used as a prefix for GCP resources created for this cluster."
  type        = string
  nullable    = false
}

variable "floating_ip_count" {
  description = "OPTIONAL: Number of floating IPs. Must be 0, or between 3 and 100. NOT applicable with multi-AZ deployments."
  type        = number
  default     = 12
  nullable    = false
}

variable "instance_type" {
  description = "GCE instance type for the cluster. Prefer z3-highmem or z4d-highmem.  Supported families include n2-highmem, n2d-highmem, z3-highmem, and z4d-highmem."
  type        = string
  nullable    = false
}

variable "kms_key_name" {
  description = "OPTIONAL: KMS key name for encrypting GCP services like Persistent Disk and GCS (immutable after creation). Qumulo encrypts all data independent of GCP default or KMS keys."
  type        = string
  default     = null
  nullable    = true
}

variable "labels" {
  description = "OPTIONAL: Labels to apply to all GCP resources created for this cluster."
  type        = map(string)
  default     = null
  nullable    = true
}

variable "nexus_api_token_or_secrets_name" {
  description = "Provide either a plaintext Nexus API token or an GCP Secrets Name for the token."
  type        = string
  sensitive   = true

  validation {
    condition = (
      # Option A: Valid GCP Secret Manager Resource Path Format
      # Matches either 'projects/<project>/secrets/<secret>' or 'projects/<project>/secrets/<secret>/versions/<version>'
      var.nexus_api_token_or_secrets_name == null ? true : can(regex("^projects/[^/]+/secrets/[^/]+(/versions/[^/]+)?$", var.nexus_api_token_or_secrets_name)) ||

      # Option B: Plaintext API token or null
      length(var.nexus_api_token_or_secrets_name) >= 60
    )
    error_message = "The nexus_api_token_or_secrets_name must be either a valid GCP Secrets Manager name, or an 80 character API token."
  }
}

variable "node_count" {
  description = "Number of nodes in the cluster. Valid values: 1 (single node), or 3-24. 1 and 4 not allowed for multi-AZ."
  type        = number
  nullable    = false
}

variable "node_hooks_files" {
  description = "OPTIONAL: Pre and post userdata hooks files for Cluster Nodes."
  type        = map(string)
  default     = null
  nullable    = true
}

variable "node_image" {
  description = "OPTIONAL: Pinned image for cluster nodes (partial form, e.g. projects/PROJECT/global/images/IMAGE). Takes precedence over node_image_project / node_image_family when both are set. "
  type        = string
  default     = null
  nullable    = true
}

variable "node_image_family" {
  description = "OPTIONAL: Image family for cluster nodes. Set to an empty string or omit to fall back to ubuntu-2404-lts-amd64 at deploy time."
  type        = string
  default     = null
  nullable    = true
}

variable "node_image_project" {
  description = "OPTIONAL: GCP project containing the cluster node image family. Set to an empty string or omit to fall back to ubuntu-os-cloud at deploy time."
  type        = string
  default     = null
  nullable    = true
}

variable "node_replacement_when_changed" {
  description = "OPTIONAL: Changing the random string will trigger a node replacement with the same GCE instance type. A typical use case would be to put in yyyy-mm-dd that you trigger a replace."
  type        = string
  default     = null
  nullable    = true
}

variable "np_deletion_protection" {
  description = "OPTIONAL: Causes Terraform to throw an error upon destroy for the NeuralProtect resource.  Safegaurd your NeuralProtect instance.  Set to false to destroy."
  type        = bool
  default     = true
}

variable "np_machine_type" {
  description = "OPTIONAL: NeuralProtect GCE machine type."
  type        = string
  default     = null
  nullable    = true
}

variable "np_provision" {
  description = "OPTIOINAL: true/false to enable deployment of NeuralProtect."
  type        = bool
  default     = false
}

variable "ns_allow_cidrs" {
  description = "OPTIONAL: CIDR blocks allowed to reach the NeuralSearch UI on TCP 443. Defaults to the cluster VPC CIDR. Add peered VPC, VPN, or Direct Connect ranges here."
  type        = list(string)
  default     = null
  nullable    = true
}

variable "ns_machine_type" {
  description = "OPTIONAL: NeuralSearch GCE machine type. Null uses the provider default (n2d-standard-16)."
  type        = string
  default     = null
  nullable    = true
}

variable "ns_provision" {
  description = "OPTIONAL: true/false to enable deployment of the NeuralSearch appliance."
  type        = bool
  default     = false
  nullable    = false
}

variable "project_id" {
  description = "GCP project id"
  type        = string
  nullable    = false
}

variable "provider_timeout_minutes" {
  description = "The total time after which Terraform will abondon the provider deployment of the Qumulo cluster and timeout. In minutes."
  type        = number
  default     = 30
  nullable    = false
}

variable "provisioner_hooks_files" {
  description = "OPTIONAL: Pre and post userdata hooks files for the provisioner."
  type        = map(string)
  default     = null
  nullable    = true
}

variable "provisioner_image" {
  description = "OPTIONAL: Pinned image for the provisioner VM (partial form, e.g. projects/PROJECT/global/images/IMAGE). Takes precedence over node_image_project / node_image_family when both are set. "
  type        = string
  default     = null
  nullable    = true
}

variable "provisioner_image_family" {
  description = "OPTIONAL: Image family for provisioner VM. Set to an empty string or omit to fall back to ubuntu-2404-lts-amd64 at deploy time."
  type        = string
  default     = null
  nullable    = true
}

variable "provisioner_image_project" {
  description = "OPTIONAL: GCP project containing the provisioner VM family. Set to an empty string or omit to fall back to ubuntu-os-cloud at deploy time."
  type        = string
  default     = null
  nullable    = true
}

variable "provisioner_machine_type" {
  description = "OPTIONAL: Machine type for the provisioner VM. Falls back to e2-standard-4 at deploy time when omitted."
  type        = string
  default     = null
  nullable    = true
}

variable "region" {
  description = "GCP region for deployment"
  type        = string
  nullable    = false
}

variable "service_account_email" {
  description = "OPTIONAL: Pre-existing service account email for cluster nodes. A service account is created if omitted. Cannot be changed after the cluster is created."
  type        = string
  default     = null
  nullable    = true
}

variable "soft_capacity_limit_tb" {
  description = "OPTIONAL: Cluster soft capacity limit in TB (50 to 50000). Default is 2000TB per VM at first quorum formation. Can be increased to add storage, but cannot be decreased.  It's like a quota, unused capacity is not billed."
  type        = number
  default     = null
  nullable    = true
}

variable "subnetwork" {
  description = "Subnet for the deployment"
  type        = string
  nullable    = false
}
