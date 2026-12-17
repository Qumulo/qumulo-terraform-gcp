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

locals {
  # 1. Check if the input is a GCP Secret Manager resource path or secret ID
  # Matches either 'projects/.../secrets/...' or simple secret names if provided
  pwd_is_gcp_secret   = can(regex("^(projects/[^/]+/secrets/[^/]+|projects/[^/]+/secrets/[^/]+/versions/[^/]+)$", var.admin_pwd_or_secrets_name))
  token_is_gcp_secret = can(regex("^(projects/[^/]+/secrets/[^/]+|projects/[^/]+/secrets/[^/]+/versions/[^/]+)$", var.nexus_api_token_or_secrets_name))

  # 2. Extract the raw secret payload string from GCP if a secret path was provided
  pwd_raw_gcp_secret   = local.pwd_is_gcp_secret ? data.google_secret_manager_secret_version.password[0].secret_data : null
  token_raw_gcp_secret = local.token_is_gcp_secret ? data.google_secret_manager_secret_version.token[0].secret_data : null

  # 3. Route the final password and token dynamically
  final_password = local.pwd_is_gcp_secret ? local.pwd_raw_gcp_secret : var.admin_pwd_or_secrets_name
  final_token    = local.token_is_gcp_secret ? local.token_raw_gcp_secret : var.nexus_api_token_or_secrets_name
}

# Fetches the latest secret version from GCP Secret Manager if detected as a secret resource path
data "google_secret_manager_secret_version" "password" {
  count = local.pwd_is_gcp_secret ? 1 : 0

  # Supports full secret paths (e.g., 'projects/my-project/secrets/my-secret') 
  # or specific version paths (e.g., 'projects/my-project/secrets/my-secret/versions/1').
  # If a secret path is provided without a version, it defaults to 'latest'.
  secret  = can(regex("/versions/", var.admin_pwd_or_secrets_name)) ? split("/versions/", var.admin_pwd_or_secrets_name)[0] : var.admin_pwd_or_secrets_name
  version = can(regex("/versions/", var.admin_pwd_or_secrets_name)) ? split("/versions/", var.admin_pwd_or_secrets_name)[1] : "latest"
}

data "google_secret_manager_secret_version" "token" {
  count = local.token_is_gcp_secret ? 1 : 0

  secret  = can(regex("/versions/", var.nexus_api_token_or_secrets_name)) ? split("/versions/", var.nexus_api_token_or_secrets_name)[0] : var.nexus_api_token_or_secrets_name
  version = can(regex("/versions/", var.nexus_api_token_or_secrets_name)) ? split("/versions/", var.nexus_api_token_or_secrets_name)[1] : "latest"
}
