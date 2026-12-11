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
  description = "Optional. GitHub PAT with read:packages, only needed if the GHCR package is PRIVATE. Leave empty when the package is public."
  sensitive   = true
  default     = ""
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

variable "web_plan" {
  type        = string
  description = "Render plan for the web service. \"free\" needs no card; paid plans (starter, ...) need billing info."
  default     = "free"
}

variable "db_display_name" {
  type        = string
  description = "Display name of the Render PostgreSQL instance. Changing it is an in-place update."
  default     = "pizzawsb-db"
}
