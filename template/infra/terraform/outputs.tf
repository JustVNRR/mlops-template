output "service_url" {
  description = "Public URL of the deployed Cloud Run serving API"
  value       = google_cloud_run_v2_service.api.uri
}

output "training_job_name" {
  description = "Cloud Run training job name"
  value       = google_cloud_run_v2_job.training.name
}

output "bucket_url" {
  description = "GCS bucket URI for models and artifacts"
  value       = google_storage_bucket.models.url
}

output "service_account_email" {
  description = "Runtime service account email"
  value       = google_service_account.mlops.email
}
