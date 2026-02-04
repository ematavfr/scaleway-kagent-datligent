#!/bin/bash
# kubeconfig.sh - Gestion du kubeconfig Scaleway Kapsule
# Projet: scaleway-kagent-datligent

set -euo pipefail

# Configuration
CLUSTER_NAME="kagent-datligent"
KUBECONFIG_PATH="$HOME/.kube/scaleway-kagent-datligent"

# Couleurs
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# Vérifier scw CLI
if ! command -v scw &> /dev/null; then
    echo "Erreur: scw CLI n'est pas installé"
    echo "Install: brew install scw"
    exit 1
fi

# Action
case "${1:-get}" in
  get)
    log_info "Récupération kubeconfig pour $CLUSTER_NAME..."
    scw k8s cluster get "$CLUSTER_NAME" --output kubeconfig > "$KUBECONFIG_PATH"
    log_info "Kubeconfig sauvegardé dans: $KUBECONFIG_PATH"
    echo ""
    echo "Pour utiliser:"
    echo "export KUBECONFIG=$KUBECONFIG_PATH"
    ;;

  use)
    if [ ! -f "$KUBECONFIG_PATH" ]; then
      log_warn "Kubeconfig n'existe pas, récupération..."
      $0 get
    fi
    export KUBECONFIG="$KUBECONFIG_PATH"
    log_info "KUBECONFIG configuré: $KUBECONFIG_PATH"
    echo ""
    kubectl cluster-info
    ;;

  show)
    if [ ! -f "$KUBECONFIG_PATH" ]; then
      log_warn "Kubeconfig n'existe pas"
      exit 1
    fi
    cat "$KUBECONFIG_PATH"
    ;;

  delete)
    log_warn "Suppression kubeconfig..."
    rm -f "$KUBECONFIG_PATH"
    log_info "Kubeconfig supprimé"
    ;;

  *)
    echo "Usage: $0 {get|use|show|delete}"
    echo ""
    echo "Commandes:"
    echo "  get    - Récupérer kubeconfig depuis Scaleway"
    echo "  use    - Configurer KUBECONFIG pour la session"
    echo "  show   - Afficher le contenu du kubeconfig"
    echo "  delete - Supprimer le kubeconfig local"
    exit 1
    ;;
esac
