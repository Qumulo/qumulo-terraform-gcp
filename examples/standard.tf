module "cloud_native_qumulo" {
  source = "git::https://github.com/Qumulo/qumulo-terraform-gcp.git?ref=v3.0"
  # *********** GCP Variables ***********
  #-----------REQUIRED-------------------
  deployment_name = "my-deployment-name"
  availability_zones = ["us-west1-a"]
  instance_type      = "z3-highmem-8-highlssd"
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
    owner        = "owners-name"
    department   = "owners-department"
    purpose      = "owners-purpose"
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
  provider_timeout_minutes      = 20
  soft_capacity_limit_tb        = null
}

output "outputs_cloud_native_qumulo" {
  value = module.cloud_native_qumulo
}
