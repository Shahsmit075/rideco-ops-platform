# locals.tf
# These values are computed once and reused across all resource blocks.
# Reference them as local.project, local.tags, etc.

locals {
  project      = "rideco"
  environment  = var.environment
  created_date = formatdate("YYYY-MM-DD", timestamp())

  # Common tags applied to every Azure and GCP resource
  tags = {
    project      = local.project
    environment  = local.environment
    managed_by   = "terraform"
    created_date = local.created_date
  }

  # Naming convention: rideco-<resource>-<env>
  resource_prefix = "${local.project}-${local.environment}"
}
