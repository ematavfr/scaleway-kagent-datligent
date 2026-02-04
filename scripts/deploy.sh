#!/bin/bash
# deploy.sh - Script de déploiement complet de l'infrastructure Scaleway Kagent
# Projet: scaleway-kagent-datligent
# Date: 2026-02-04

set -euo pipefail

# ============================================
# Configuration
# ============================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
TERRAFORM_DIR="$PROJECT_DIR/terraform"

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ============================================
# Fonctions
# ============================================

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_command() {
    if ! command -v "$1" &> /dev/null; then
        log_error "$1 n'est pas installé"
        log_info "Install: brew install $1"
        exit 1
    fi
}

check_file() {
    if [ ! -f "$1" ]; then
        log_error "Fichier manquant: $1"
        exit 1
    fi
}

# ============================================
# Prérequis
# ============================================

log_info "Vérification des prérequis..."

check_command "terraform"
check_command "kubectl"
check_command "helm"
check_command "scw"

# Vérifier terraform.tfvars
if [ ! -f "$TERRAFORM_DIR/terraform.tfvars" ]; then
    log_error "terraform.tfvars n'existe pas"
    log_info "Créer le fichier: cp terraform/terraform.tfvars.example terraform/terraform.tfvars"
    log_info "Puis éditer terraform/terraform.tfvars avec vos credentials Scaleway"
    exit 1
fi

# ============================================
# Phase 1: Infrastructure Terraform
# ============================================

log_info "Phase 1: Déploiement infrastructure Terraform..."

cd "$TERRAFORM_DIR"

# Init Terraform
log_info "Initialisation Terraform..."
terraform init

# Plan Terraform
log_info "Génération plan Terraform..."
terraform plan -out=tfplan

# Demande confirmation
read -p "Appliquer les changements ? (y/N) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    log_warn "Déploiement annulé"
    exit 0
fi

# Apply Terraform
log_info "Application configuration Terraform..."
terraform apply tfplan

# Récupérer les outputs
log_info "Récupération configuration cluster..."
CLUSTER_NAME=$(terraform output -raw cluster_name)
LB_IP=$(terraform output -raw load_balancer_ip)

log_info "Cluster créé: $CLUSTER_NAME"
log_info "Load Balancer IP: $LB_IP"

# ============================================
# Phase 2: Configuration Kubectl
# ============================================

log_info "Phase 2: Configuration kubectl..."

# Créer répertoire kubeconfig
mkdir -p ~/.kube

# Récupérer kubeconfig depuis Scaleway
log_info "Récupération kubeconfig..."
scw k8s cluster get "$CLUSTER_NAME" --output kubeconfig > ~/.kube/scaleway-kagent-datligent

# Configurer kubectl
export KUBECONFIG=~/.kube/scaleway-kagent-datligent

# Attendre que le cluster soit prêt
log_info "Attente cluster prêt (peut prendre 5-10 minutes)..."
kubectl wait --for=condition=ready node --all --timeout=600s

# Vérifier nodes
log_info "Nodes disponibles:"
kubectl get nodes

# ============================================
# Phase 3: Installation Kagent
# ============================================

log_info "Phase 3: Installation Kagent/KMCP..."

# Ajouter repo Helm
helm repo add kagent https://charts.kagent.dev
helm repo update

# Installer Kagent
log_info "Installation Kagent..."
helm install kagent kagent/kagent \
  --namespace kagent \
  --create-namespace \
  --set ui.enabled=true \
  --set observability.enabled=true \
  --wait

# Vérifier Kagent
log_info "Vérification Kagent..."
kubectl get pods -n kagent

# ============================================
# Phase 4: Configuration ModelConfigs
# ============================================

log_info "Phase 4: Configuration ModelConfigs..."

# ModelConfig Anthropic Claude (à adapter selon Vault)
kubectl apply -f - << 'EOF'
apiVersion: kagent.dev/v1alpha1
kind: ModelConfig
metadata:
  name: default-model-config
  namespace: kagent
spec:
  type: Anthropic
  anthropic:
    apiKey: "VAULT:datligent/mcp/shared/anthropic#api_key"
  inference:
    temperature: 0.3
    maxTokens: 4096
EOF

# ModelConfig Ollama (optionnel)
kubectl apply -f - << 'EOF'
apiVersion: kagent.dev/v1alpha1
kind: ModelConfig
metadata:
  name: ollama-qwen3-config
  namespace: kagent
spec:
  type: Ollama
  ollama:
    endpoint: http://host.docker.internal:11434
    model: qwen3:latest
  inference:
    temperature: 0.7
    maxTokens: 4096
EOF

# Vérifier ModelConfigs
log_info "ModelConfigs créés:"
kubectl get modelconfigs -n kagent

# ============================================
# Phase 5: Installation Observabilité
# ============================================

log_info "Phase 5: Installation observabilité..."

# Ajouter repo Prometheus
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Installer kube-prometheus-stack
log_info "Installation Prometheus + Grafana..."
helm install kube-prometheus prometheus-community/kube-prometheus-stack \
  --namespace observability \
  --create-namespace \
  --set grafana.adminPassword=admin \
  --wait

# Vérifier observabilité
log_info "Pods observabilité:"
kubectl get pods -n observability

# ============================================
# Phase 6: Port-Forward Kagent UI
# ============================================

log_info "Phase 6: Configuration accès Kagent UI..."

log_info "Pour accéder à Kagent UI, utiliser:"
echo ""
echo "kubectl port-forward -n kagent svc/kagent-ui 8080:80"
echo "Puis ouvrir: http://localhost:8080"
echo ""

# ============================================
# Phase 7: Validation
# ============================================

log_info "Phase 7: Validation déploiement..."

echo ""
echo "=== État du cluster ==="
kubectl get nodes

echo ""
echo "=== Pods Kagent ==="
kubectl get pods -n kagent

echo ""
echo "=== Pods Observabilité ==="
kubectl get pods -n observability

echo ""
echo "=== ModelConfigs ==="
kubectl get modelconfigs -n kagent

# ============================================
# Finish
# ============================================

echo ""
log_info "Déploiement terminé avec succès !"
echo ""
echo "Cluster: $CLUSTER_NAME"
echo "Load Balancer IP: $LB_IP"
echo "Kubeconfig: ~/.kube/scaleway-kagent-datligent"
echo ""
log_info "Prochaines étapes:"
echo "1. Configurer Vault integration (si nécessaire)"
echo "2. Installer KGateway (optionnel)"
echo "3. Déployer premiers agents Kagent"
echo ""
