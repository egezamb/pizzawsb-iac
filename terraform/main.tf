# ---------------------------------------------------------------------------
# Managed PostgreSQL database (tier 3)
# ---------------------------------------------------------------------------
resource "render_postgres" "db" {
  name          = var.db_display_name
  plan          = "free"
  region        = var.region
  version       = var.postgres_version
  database_name = var.db_name
  database_user = var.db_user
}

# ---------------------------------------------------------------------------
# Registry credential so Render can pull the image from (private) GHCR.
# registry = "GITHUB" is the value the provider uses for ghcr.io.
# The username is the GitHub account; the auth token is a PAT with read:packages.
# If the GHCR package is PUBLIC, Render can pull it without a credential, but
# wiring the credential in keeps the lab working for a private package too.
# ---------------------------------------------------------------------------
resource "render_registry_credential" "ghcr" {
  count      = var.ghcr_token != "" ? 1 : 0
  name       = "pizzawsb-ghcr"
  registry   = "GITHUB"
  username   = var.github_username
  auth_token = var.ghcr_token
}

# ---------------------------------------------------------------------------
# Docker web service (tier 2), deploying the image from GHCR.
# The app reads DATABASE_URL and connects to the managed database over the
# internal network (same region), so the password never leaves Render.
# ---------------------------------------------------------------------------
resource "render_web_service" "web" {
  name              = "pizzawsb"
  plan              = var.web_plan
  region            = var.region
  health_check_path = "/health"

  runtime_source = {
    image = {
      image_url              = var.ghcr_image_url
      tag                    = var.image_tag
      registry_credential_id = var.ghcr_token != "" ? render_registry_credential.ghcr[0].id : null
    }
  }

  env_vars = {
    DATABASE_URL = {
      value = render_postgres.db.connection_info.internal_connection_string
    }
  }

  # The provider marks connection_info as unknown whenever the database is
  # updated, which would force a service update. On the free tier every service
  # update fails ("maintenance mode can only be configured for non-free tier
  # services"), and the internal connection string does not change on a DB
  # rename, so env_vars is set once at creation and not diffed afterwards.
  lifecycle {
    ignore_changes = [env_vars]
  }
}
