# The provider reads api_key from RENDER_API_KEY and owner_id from RENDER_OWNER_ID
# if those environment variables are set. They are passed here explicitly from
# variables so the whole configuration is driven by terraform.tfvars.
provider "render" {
  api_key  = var.render_api_key
  owner_id = var.render_owner_id
}
