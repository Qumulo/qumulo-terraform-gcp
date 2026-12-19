#MIT License

#Copyright (c) 2026 Qumulo, Inc.

#Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the Software), to deal 
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is 
# furnished to do so, subject to the following conditions:

#The above copyright notice and this permission notice shall be included in all 
#copies or substantial portions of the Software.

#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR 
#IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
#FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE 
#AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER 
#LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, 
#OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE 
#SOFTWARE.

data "google_compute_subnetwork" "selected" {
  self_link = local.subnet_self_link

  #The data source is read on every plan, so this fails the plan, before anything is created, whenever the subnet has Private Google Access turned off.
  lifecycle {
    postcondition {
      condition     = self.private_ip_google_access
      error_message = "Private Google Access is required to avoid GCS egress charges for subnet=${self.name}. Please enable Private Google Access on the subnet."
    }
  }
}

locals {
  #Wrapper version
  applied_wrapper_version = "3.0"

  #Build the self-link for the subnet for deployments that are deploying in the host project.  For shared VPC the self_link must be provided.
  subnet_self_link = startswith(var.subnetwork, "https://") ? var.subnetwork : (startswith(var.subnetwork, "projects/") ? "https://www.googleapis.com/compute/v1/${var.subnetwork}" : "https://www.googleapis.com/compute/v1/projects/${var.project_id}/regions/${var.region}/subnetworks/${var.subnetwork}")

  #Logic to decide FIPS count to provision
  floating_ip_count = var.floating_ip_count == 0 ? 0 : (var.node_count > var.floating_ip_count ? var.node_count : var.floating_ip_count)

  #Logic to build allowed CIDRS lists
  allow_cidrs_cluster = var.allow_cidrs == null ? [data.google_compute_subnetwork.selected.ip_cidr_range] : distinct(concat([data.google_compute_subnetwork.selected.ip_cidr_range], var.allow_cidrs))
  allow_cidrs_ns      = var.ns_allow_cidrs == null ? [data.google_compute_subnetwork.selected.ip_cidr_range] : distinct(concat([data.google_compute_subnetwork.selected.ip_cidr_range], var.ns_allow_cidrs))
}

#Wrapper 3.0 checked Private Google Access with a null_resource whose trigger was timestamp(), so every plan showed one resource to replace. The check now lives on the subnetwork data source above. This forgets the old resource without destroying anything.
removed {
  from = null_resource.private_google_access_is_false

  lifecycle {
    destroy = false
  }
}

#This module reads the GCP Secrets name if provided, or accepts a text based admin password.  One or the other must be provided.
#A best practice is to put your password in GCP Secrets. Note, you will need to update it in Secrets if you change the Admin Password via the Qumulo Core UI/CLI/API.
#Text based password input is treated as sensitive and is provided for environments where another vault solution is being used outside of GCP or for simple test environments.

module "secrets" {
  source = "./modules/secrets"

  admin_pwd_or_secrets_name       = var.admin_pwd_or_secrets_name
  nexus_api_token_or_secrets_name = var.nexus_api_token_or_secrets_name
}

#This resource builds the Qumulo Filesystem Cluster consisting of GCE instances, Hyperdisk/Persistent Disk volumes, and GCS buckets.
#Firewall rules and IAM roles are built for the cluster and and provisioning instance.
resource "qumulo_filesystem_gcp" "cluster" {
  provider = qumulo

  admin_password                = module.secrets.resolved_password
  allow_cidrs                   = local.allow_cidrs_cluster
  availability_zones            = var.availability_zones
  bucket_prefix                 = var.bucket_name_prefix == null ? null : "${var.bucket_name_prefix}-"
  cluster_fqdn                  = var.cluster_fqdn
  cluster_name                  = var.cluster_name
  cluster_product_type          = var.cluster_product_type
  cluster_version               = var.cluster_version
  deletion_protection           = var.deletion_protection
  deployment_name               = var.deployment_name
  floating_ip_count             = local.floating_ip_count
  instance_type                 = var.machine_type
  kms_key_name                  = var.kms_key_name
  networking_mode               = "host_managed"
  node_boot_disk_size_gb        = 256
  node_count                    = var.node_count
  node_image                    = var.node_image
  node_image_family             = var.node_image_family
  node_image_project            = var.node_image_project
  node_replacement_when_changed = var.node_replacement_when_changed
  project_id                    = var.project_id
  provisioner_image             = var.provisioner_image
  provisioner_image_family      = var.provisioner_image_family
  provisioner_image_project     = var.provisioner_image_project
  provisioner_machine_type      = var.provisioner_machine_type
  region                        = var.region
  service_account_email         = var.service_account_email
  soft_capacity_limit_tb        = var.soft_capacity_limit_tb
  subnetwork                    = var.subnetwork
  tags                          = var.labels

  node_hooks = {
    pre_run  = var.node_hooks_files.pre_run_file == null ? null : file("${path.module}/hooks/${var.node_hooks_files.pre_run_file}")
    post_run = var.node_hooks_files.post_run_file == null ? null : file("${path.module}/hooks/${var.node_hooks_files.post_run_file}")
    override = var.node_hooks_files.override_file == null ? null : file("${path.module}/hooks/${var.node_hooks_files.override_file}")
  }
  provisioner_hooks = {
    pre_run  = var.provisioner_hooks_files.pre_run_file == null ? null : file("${path.module}/hooks/${var.provisioner_hooks_files.pre_run_file}")
    post_run = var.provisioner_hooks_files.post_run_file == null ? null : file("${path.module}/hooks/${var.provisioner_hooks_files.post_run_file}")
    override = var.provisioner_hooks_files.override_file == null ? null : file("${path.module}/hooks/${var.provisioner_hooks_files.override_file}")
  }

  timeouts {
    create = "${tostring(var.provider_timeout_minutes)}m"
    delete = "${tostring(var.provider_timeout_minutes)}m"
    update = "${tostring(var.provider_timeout_minutes)}m"
  }
}

#This resource builds the optional Qumulo NeuralProtect appliance for realtime ransomware dectection.
#It is a single GCE VM deployed in the cluster's VPC and first subnet.
#The dashboard and configuration are accessed via Qumulo Nexus under the Threat Detection tab.
#The appliance needs outbound HTTPS at first boot to download and install its software.

resource "qumulo_threat_detection_gcp" "neuralprotect" {
  count = var.np_provision ? 1 : 0

  provider = qumulo

  allow_cidrs            = local.allow_cidrs_cluster
  cluster_admin_password = module.secrets.resolved_password
  cluster_api_dns_name   = var.cluster_dns_name
  cluster_reference      = qumulo_filesystem_gcp.cluster.cluster_reference
  deletion_protection    = var.np_deletion_protection
  machine_type           = var.np_machine_type
  kms_key_name           = var.kms_key_name
  td_admin_password      = module.secrets.resolved_password
  tags                   = var.labels

  timeouts {
    create = "${tostring(var.provider_timeout_minutes)}m"
    delete = "${tostring(var.provider_timeout_minutes)}m"
    update = "${tostring(var.provider_timeout_minutes)}m"
  }
}

#This resource builds the optional Qumulo NeuralSearch appliance.
#It is a single GCE VM deployed in the cluster's VPC and first subnet.
#The web UI is served on TCP 443 at the appliance private IP.
#The appliance needs outbound HTTPS at first boot to download and install its software.
resource "qumulo_neuralsearch_gcp" "neuralsearch" {
  count = var.ns_provision ? 1 : 0

  provider = qumulo

  allow_cidrs         = local.allow_cidrs_ns
  cluster_reference   = qumulo_filesystem_gcp.cluster.cluster_reference
  deletion_protection = var.deletion_protection
  machine_type        = var.ns_machine_type
  tags                = var.labels

  timeouts {
    create = "${tostring(var.provider_timeout_minutes)}m"
    delete = "${tostring(var.provider_timeout_minutes)}m"
    update = "${tostring(var.provider_timeout_minutes)}m"
  }
}
