output "web_service_url" {
  description = "Public URL of the deployed PizzaWSB web service."
  value       = render_web_service.web.url
}

output "web_service_id" {
  description = "Render service ID (srv-...)."
  value       = render_web_service.web.id
}

output "postgres_id" {
  description = "Render PostgreSQL instance ID (dpg-...)."
  value       = render_postgres.db.id
}

output "database_internal_connection_string" {
  description = "Internal connection string for the database (sensitive)."
  value       = render_postgres.db.connection_info.internal_connection_string
  sensitive   = true
}
