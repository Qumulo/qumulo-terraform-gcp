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

output "applied_wrapper_version" {
  description = "The version of the Qumulo Terraform Wrapper applied."
  value       = local.applied_wrapper_version
}

output "cluster_name" {
  description = "Name of the Qumulo cluster"
  value       = qumulo_filesystem_gcp.cluster.name
}

output "cluster_uuid" {
  description = "UUID of the Qumulo cluster"
  value       = qumulo_filesystem_gcp.cluster.cluster_uuid
}

output "cluster_soft_capacity_limit_tb" {
  description = "Total capacity the cluster may consume.  Only used capacity is billed."
  value       = qumulo_filesystem_gcp.cluster.soft_capacity_limit_tb
}

output "deployment_unique_name" {
  description = "Unique deployment identifier"
  value       = qumulo_filesystem_gcp.cluster.deployment_unique_name
}

output "endpoint_ips" {
  description = "Client-facing IPs. Floating IPs if configured, otherwise primary IPs."
  value       = qumulo_filesystem_gcp.cluster.endpoint_ips
}

output "endpoints" {
  description = "Connection endpoints for various protocols"
  value = {
    web_ui = "https://${try(qumulo_filesystem_gcp.cluster.endpoint_ips[0], "pending")}"
    api    = "https://${try(qumulo_filesystem_gcp.cluster.endpoint_ips[0], "pending")}:8000"
    nfs    = "${try(qumulo_filesystem_gcp.cluster.endpoint_ips[0], "pending")}:/<NFS Export Name>"
    smb    = nonsensitive("\\\\${try(qumulo_filesystem_gcp.cluster.endpoint_ips[0], "pending")}\\<SMB Share Name>")
  }
}

output "neuralprotect_private_ip" {
  description = "IP address for the NeuralProtect appliance."
  value       = one(qumulo_threat_detection_gcp.neuralprotect[*].private_ip)
}

output "neuralsearch_private_ip" {
  description = "Private IP address of the NeuralSearch appliance. Null when NeuralSearch is not provisioned."
  value       = one(qumulo_neuralsearch_gcp.neuralsearch[*].private_ip)
}

output "neuralsearch_ui_url" {
  description = "URL of the NeuralSearch web UI. Null when NeuralSearch is not provisioned."
  value       = one(qumulo_neuralsearch_gcp.neuralsearch[*].ui_url)
}

output "primary_ips" {
  description = "Per-node primary IPs. Use these directly when no floating IPs are configured, or for per-node access."
  value       = qumulo_filesystem_gcp.cluster.primary_ips
}

output "provisioner_log" {
  description = "CloudWatch Log for the provisioner"
  #value       = "https://${var.region}.console.gcp.amazon.com/cloudwatch/home?region=${var.region}#logsV2:log-groups/log-group/$252Fqumulo$252F${qumulo_filesystem_gcp.cluster.deployment_unique_name}$252Fprovisioner"
  value = "https://console.cloud.google/logs/query;query=SEARCH%2528%22%60${qumulo_filesystem_gcp.cluster.deployment_unique_name}-provisioner%60%22%2529"
}
