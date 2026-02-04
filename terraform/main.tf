# Scaleway Kapsule Cluster - scaleway-kagent-datligent
# Provider: Scaleway (Paris, FR)

terraform {
  required_version = ">= 1.0"

  required_providers {
    scaleway = {
      source  = "scaleway/scaleway"
      version = "~> 2.35.0"
    }
  }
}

# Provider Scaleway
provider "scaleway" {
  zone            = "fr-par-1"
  region          = "fr-par"
  project_id      = var.scw_project_id
  access_key      = var.scw_access_key
  secret_key      = var.scw_secret_key
}

# ============================================
# Variables
# ============================================

variable "scw_project_id" {
  description = "Scaleway Project ID"
  type        = string
  sensitive   = false
}

variable "scw_access_key" {
  description = "Scaleway Access Key"
  type        = string
  sensitive   = true
}

variable "scw_secret_key" {
  description = "Scaleway Secret Key"
  type        = string
  sensitive   = true
}

variable "cluster_name" {
  description = "Kapsule cluster name"
  type        = string
  default     = "kagent-datligent"
}

variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
  default     = "1.29.0"
}

variable "node_type" {
  description = "Instance type for worker nodes"
  type        = string
  default     = "PLAY2-LE-1" # 4 vCPU, 16 GB RAM
}

variable "node_count" {
  description = "Number of worker nodes"
  type        = number
  default     = 2
}

variable "min_node_count" {
  description = "Minimum number of nodes (autoscaling)"
  type        = number
  default     = 2
}

variable "max_node_count" {
  description = "Maximum number of nodes (autoscaling)"
  type        = number
  default     = 4
}

# ============================================
# Cluster Kapsule
# ============================================

resource "scaleway_k8s_cluster" "kagent_datligent" {
  name        = var.cluster_name
  version     = var.cluster_version
  cni         = "cilium"
  description = "Kagent/KMCP Infrastructure - Scaleway Kapsule"

  # Tags
  tags = ["kagent", "kmcp", "datligent", "production"]

  # Upgrade strategy
  upgrade_policy {
    max_surge       = 1
    max_unavailable = 0
  }

  # Delete protection
  delete_enabled = false
}

# ============================================
# Pool de Nodes (Workers)
# ============================================

resource "scaleway_k8s_pool" "workers" {
  cluster_id          = scaleway_k8s_cluster.kagent_datligent.id
  name                = "worker-pool"
  node_type           = var.node_type
  size                = var.node_count
  min_size            = var.min_node_count
  max_size            = var.max_node_count
  autoscaling_enabled = true
  autohealing_enabled = true

  # Upgrade strategy
  upgrade_policy {
    max_surge       = 1
    max_unavailable = 0
  }

  # Placement
  zone = "fr-par-1"

  # Tags
  tags = ["worker", "kagent", "kmcp"]

  # Kubernetes settings
  kubelet_args = {
    "max-pods" = "110"
  }

  # Taints (optionnel)
  # taint {
  #   key    = "workload"
  #   value  = "kagent"
  #   effect = "NoSchedule"
  # }
}

# ============================================
# Load Balancer
# ============================================

resource "scaleway_lb" "kagent_lb" {
  name        = "kagent-lb"
  type        = "LB-S"
  description = "Load Balancer for Kagent/KMCP"

  tags = ["kagent", "kmcp", "ingress"]
}

# Load Balancer IP
resource "scaleway_lb_ip" "lb_ip" {
  lb_id = scaleway_lb.kagent_lb.id
}

# ============================================
# Outputs
# ============================================

output "cluster_id" {
  description = "Cluster Kapsule ID"
  value       = scaleway_k8s_cluster.kagent_datligent.id
}

output "cluster_name" {
  description = "Cluster name"
  value       = scaleway_k8s_cluster.kagent_datligent.name
}

output "cluster_api_url" {
  description = "Cluster API URL"
  value       = scaleway_k8s_cluster.kagent_datligent.apiserver_url
}

output "load_balancer_ip" {
  description = "Load Balancer IP"
  value       = scaleway_lb_ip.lb_ip.address
}

output "kubeconfig_command" {
  description = "Command to get kubeconfig"
  value       = "scw k8s cluster get ${scaleway_k8s_cluster.kagent_datligent.name} --output kubeconfig > ~/.kube/scaleway-kagent-datligent"
}

output "worker_nodes" {
  description = "Number of worker nodes"
  value       = scaleway_k8s_pool.workers.size
}
