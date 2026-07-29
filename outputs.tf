output "cluster_name" {
  value = google_container_cluster.roboshop.name
}

output "cluster_endpoint" {
  value     = google_container_cluster.roboshop.endpoint
  sensitive = true
}

output "artifact_registry_url" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.roboshop.repository_id}"
}

output "kubectl_connect_command" {
  value = "gcloud container clusters get-credentials ${google_container_cluster.roboshop.name} --zone ${var.zone} --project ${var.project_id}"
}
