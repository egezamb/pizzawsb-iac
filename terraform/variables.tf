variable "render_api_key" {
  type        = string
  description = "Render API key. Generate it in Render dashboard > Account Settings > API Keys."
  sensitive   = true
}

variable "render_owner_id" {
  type        = string
  description = "Render owner ID (starts with usr- for a personal account, tea- for a team)."
}

variable "region" {
  type        = string
  description = "Render region for all resources. One of: frankfurt, ohio, oregon, singapore, virginia."
  default     = "frankfurt"
}

variable "ghcr_image_url" {
  type        = string
  description = "Full GHCR image URL WITHOUT the tag, e.g. ghcr.io/egezamb/pizzawsb"
  default     = "ghcr.io/egezamb/pizzawsb"
}

variable "image_tag" {
  type        = string
  description = "Tag of the image to deploy. Changing this and re-applying performs an in-place update."
  default     = "latest"
}

variable "github_username" {
  type        = string
  description = "GitHub username that owns the GHCR package (used as the registry credential username)."
  default     = "egezamb"
}

variable "ghcr_token" {
  type        = string
  description = "GitHub Personal Access Token with read:packages scope, used by Render to pull the private GHCR image."
  sensitive   = true
}

variable "db_name" {
  type        = string
  description = "PostgreSQL database name."
  default     = "appdb"
}

variable "db_user" {
  type        = string
  description = "PostgreSQL user name."
  default     = "appuser"
}

variable "postgres_version" {
  type        = string
  description = "PostgreSQL major version. One of: 11-18."
  default     = "16"
}
