locals {
  pods_range_name     = format("%s-pods", local.name)
  services_range_name = format("%s-services", local.name)

  zero_ingress_tag = "gke-zero-ingress-node"
}

module "google_network" {
  source  = "terraform-google-modules/network/google"
  version = "~> 18.1"

  project_id   = module.google_project_factory.project_id
  network_name = local.name

  subnets = [
    {
      subnet_name           = local.name
      subnet_ip             = "172.27.0.0/16"
      subnet_region         = var.region
      subnet_private_access = true
    },
  ]

  secondary_ranges = {
    (local.name) = [
      {
        range_name    = local.pods_range_name
        ip_cidr_range = "172.28.0.0/16"
      },
      {
        range_name    = local.services_range_name
        ip_cidr_range = "172.29.0.0/16"
      },
    ]
  }

  ingress_rules = [
    {
      name        = format("%s-allow-master-ingress", local.name)
      description = "Allow GKE control plane to reach kubelet for exec/logs"

      priority = 950

      # > gcloud container clusters describe lean-gke --zone=europe-west2-c --format="value(endpoint)"
      source_ranges = ["34.142.42.93/32"]
      target_tags   = [local.zero_ingress_tag]

      allow = [
        {
          protocol = "tcp"
          ports    = ["10250", "443"]
        }
      ]
    },
    {
      name        = format("%s-deny-all-ingress", local.name)
      description = "Drop all incoming public traffic to GKE public nodes"

      priority = 1100

      source_ranges = ["0.0.0.0/0"]
      target_tags   = [local.zero_ingress_tag]

      deny = [
        {
          protocol = "all"
        }
      ]
    }
  ]
}
