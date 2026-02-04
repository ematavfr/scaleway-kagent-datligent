# Scaleway Kagent Datligent - Infrastructure Cloud

**Projet** : Infrastructure Kagent/KMCP sur Scaleway Kapsule
**Status** : 📋 À créer
**Provider** : Scaleway (Paris, FR)
**Version** : 1.0.0

---

## 🎯 Vision

Infrastructure Kubernetes cloud-native pour Kagent/KMCP :
- **Kapsule** : Managed Kubernetes (Scaleway)
- **Kagent** : Framework pour agents IA Kubernetes-native
- **KMCP** : Control plane pour serveurs MCP
- **KGateway** : API Gateway avec support MCP natif
- **Observabilité** : Prometheus + Grafana

---

## 📊 Pourquoi Scaleway ?

| Avantage | Description |
|----------|-------------|
| **Coût** | ~123€/mois vs 233€ AWS (EKS) |
| **Localisation** | Datacenters Paris (latence < 50ms) |
| **Simplicité** | Pricing transparent, pas de frais cachés |
| **Europe** | RGPD friendly, souveraineté des données |
| **Performance** : Instance PLAY2-LE-1 (4 vCPU, 16 GB RAM) |

---

## 🚀 Quick Start

### 1. Cloner le Projet

```bash
cd /Users/adminmac
git clone <repo> scaleway-kagent-datligent
cd scaleway-kagent-datligent
```

### 2. Configurer Scaleway

```bash
# Créer compte Scaleway
# https://console.scaleway.com/register

# Générer API Token
# Settings > API Tokens > Generate Token

# Configurer Terraform
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Éditer terraform.tfvars avec vos credentials
```

### 3. Créer le Cluster

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

### 4. Installer Kagent

```bash
# Récupérer kubeconfig
scw k8s cluster get kagent-datligent --output kubeconfig > ~/.kube/scaleway-kagent-datligent
export KUBECONFIG=~/.kube/scaleway-kagent-datligent

# Installer Kagent
helm install kagent kagent/kagent --namespace kagent --create-namespace
```

---

## 📁 Structure du Projet

```
scaleway-kagent-datligent/
├── README.md                     # Ce fichier
├── terraform/                     # Infrastructure as Code
│   ├── main.tf                   # Configuration Terraform
│   ├── variables.tf              # Variables
│   └── terraform.tfvars          # Credentials (à créer)
├── manifests/                     # Kubernetes manifests
│   ├── kagent/                   # Kagent manifests
│   ├── observability/            # Prometheus + Grafana
│   └── kgateway/                 # KGateway manifests
├── scripts/                       # Scripts utilitaires
│   ├── kubeconfig.sh             # Gestion kubeconfig
│   └── deploy.sh                 # Déploiement complet
└── docs/                          # Documentation
    └── SCALEWAY-MIGRATION-PLAN.md # Plan de migration
```

---

## 🏗️ Architecture

### Cluster Kapsule

| Composant | Spécification | Quantité |
|-----------|---------------|----------|
| **Control Plane** | Géré par Scaleway | - |
| **Worker Nodes** | PLAY2-LE-1 (4 vCPU, 16 GB) | 2 |
| **Load Balancer** | LB-S | 1 |
| **Storage** | Block Storage 100 GB | - |

### Localisation

- **Region** : fr-par (Paris, France)
- **Zone** : fr-par-1
- **Latence** : < 50ms depuis Paris

---

## 📊 Coûts Estimés

| Composant | Coût/mois |
|-----------|-----------|
| Worker Nodes (2x) | ~100€ |
| Load Balancer | ~15€ |
| Storage (100 GB) | ~8€ |
| **Total** | **~123€** |

---

## 🔄 Migration depuis k8s-kagent-datligent

Voir [docs/SCALEWAY-MIGRATION-PLAN.md](docs/SCALEWAY-MIGRATION-PLAN.md) pour le plan complet de migration.

---

## 🔧 Configuration Requise

### Prérequis Locaux

```bash
# CLI Tools
brew install terraform scw kubectl helm

# Scaleway CLI
scw init

# Vérification
scw version
terraform version
kubectl version
helm version
```

### Credentials Scaleway

- Project ID : disponible dans la console Scaleway
- Access Key : disponible dans Settings > API Tokens
- Secret Key : disponible dans Settings > API Tokens

---

## 📚 Documentation

- [Plan de Migration](docs/SCALEWAY-MIGRATION-PLAN.md)
- [Scaleway Kapsule Docs](https://www.scaleway.com/en/docs/compute/kubernetes/)
- [Kagent Docs](https://kagent.dev/docs)
- [KMCP GitHub](https://github.com/kagent-dev/kmcp)

---

## 🎯 Prochaines Étapes

### Phase 1 : Infrastructure
- [ ] Créer compte Scaleway
- [ ] Configurer Terraform
- [ ] Déployer cluster Kapsule

### Phase 2 : Kagent/KMCP
- [ ] Installer Kagent
- [ ] Configurer ModelConfigs
- [ ] Déployer premiers agents

### Phase 3 : Observabilité
- [ ] Installer Prometheus
- [ ] Configurer Grafana
- [ ] Créer dashboards

### Phase 4 : KGateway
- [ ] Installer KGateway
- [ ] Configurer routes MCP
- [ ] Valider architecture

---

## 💡 Notes

### Avantages vs Kind

| Aspect | Kind | Scaleway |
|--------|------|----------|
| Coût | Gratuit | ~123€/mois |
| Performance | Limité | Production-ready |
| KGateway | ❌ Trop lourd | ✅ Supporté |
| Scalabilité | ❌ Non | ✅ Auto-scaling |
| Accès externe | ❌ Local | ✅ Public |

### Rollback

En cas de problème, revenir sur Kind local :

```bash
cd /Users/adminmac/k8s-kagent-datligent
kind export kubeconfig --name kagent-datligent
```

---

**Version** : 1.0.0
**Date** : 2026-02-04
**Auteur** : Agent Claude (k8s-kagent-datligent)
