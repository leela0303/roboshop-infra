provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

resource "google_compute_network" "roboshop" {
  name                    = "roboshop-prod-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "roboshop" {
  name          = "roboshop-prod-subnet"
  network       = google_compute_network.roboshop.id
  region        = var.region
  ip_cidr_range = "10.10.0.0/20"

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = "10.20.0.0/16"
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = "10.30.0.0/20"
  }
}

resource "google_service_account" "gke_nodes" {
  account_id   = "roboshop-prod-gke-nodes"
  display_name = "Roboshop GKE node service account"
}

resource "google_project_iam_member" "gke_nodes_roles" {
  for_each = toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer",
    "roles/artifactregistry.reader",
  ])
  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.gke_nodes.email}"
}

resource "google_container_cluster" "roboshop" {
  name     = var.cluster_name
  location = var.zone

  network    = google_compute_network.roboshop.id
  subnetwork = google_compute_subnetwork.roboshop.id

  remove_default_node_pool = true
  initial_node_count       = 1

  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  release_channel {
    channel = "REGULAR"
  }

  deletion_protection = false

  resource_labels = {
    environment = var.environment
    app         = "roboshop"
    managed-by  = "terraform"
  }
}

resource "google_container_node_pool" "primary" {
  name     = "roboshop-prod-pool"
  cluster  = google_container_cluster.roboshop.id
  location = var.zone

  node_count = var.node_count

  node_config {
    machine_type    = var.machine_type
    disk_size_gb    = 50
    disk_type       = "pd-balanced"
    service_account = google_service_account.gke_nodes.email

    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform",
    ]

    labels = {
      environment = var.environment
      app         = "roboshop"
    }
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }
}

resource "google_artifact_registry_repository" "roboshop" {
  repository_id = "roboshop-prod-images"
  location      = var.region
  format        = "DOCKER"
  description   = "Container images for Roboshop microservices"

  labels = {
    environment = var.environment
    app         = "roboshop"
  }
}
