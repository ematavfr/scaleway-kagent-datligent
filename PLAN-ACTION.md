# Plan d'Action - Migration Scaleway

**Projet** : scaleway-kagent-datligent
**Date de début** : À définir
**Durée estimée** : 4 jours

---

## ✅ État Actuel

- [x] Projet `scaleway-kagent-datligent` créé
- [x] GitHub repo créé
- [x] Terraform configuration prête
- [x] Scripts de déploiement créés
- [x] Documentation de migration complète

---

## 🚀 Phase 1 : Préparation Scaleway (1-2 heures)

### 1.1 Créer Compte Scaleway

```bash
# Navigateur
# https://console.scaleway.com/register

# Remplir:
# - Email
# - Mot de passe
# - Mode de paiement (carte requise)
```

### 1.2 Générer API Token

```bash
# Scaleway Console
# 1. Settings > API Tokens
# 2. Generate New Token
# 3. Cocher "Full Read & Write"
# 4. Copier les credentials:

Access Key: SCWXXXXXXXXXXXXXXXXX
Secret Key: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
Project ID: SCWXXXXXXXXXXXXXXXXX
```

### 1.3 Configurer Terraform

```bash
cd /Users/adminmac/scaleway-kagent-datligent/terraform

# Créer terraform.tfvars
cp terraform.tfvars.example terraform.tfvars

# Éditer avec vos credentials
nano terraform.tfvars
```

**Contenu de `terraform.tfvars`** :
```hcl
scw_project_id = "SCWXXXXXXXXXXXXXXXXX"
scw_access_key = "SCWXXXXXXXXXXXXXXXXX"
scw_secret_key = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

cluster_name      = "kagent-datligent"
cluster_version   = "1.29.0"
node_type         = "PLAY2-LE-1"
node_count        = 2
min_node_count    = 2
max_node_count    = 4
```

### 1.4 Installer CLI Scaleway (optionnel)

```bash
# Installer scw CLI
brew install scw

# Initialiser
scw init

# Vérifier
scw version
```

---

## 🏗️ Phase 2 : Déploiement Infrastructure (2-3 heures)

### 2.1 Initialiser Terraform

```bash
cd /Users/adminmac/scaleway-kagent-datligent/terraform

# Initialiser
terraform init

# Vérifier la configuration
terraform validate
```

### 2.2 Plan Terraform

```bash
# Générer le plan
terraform plan -out=tfplan

# Examiner les changements
# - 1 cluster Kapsule
# - 1 pool de 2 nodes
# - 1 Load Balancer
```

### 2.3 Déployer

```bash
# Appliquer
terraform apply tfplan

# Le déploiement prend 5-10 minutes
# Attendre le message: "Apply complete!"
```

### 2.4 Récupérer Kubeconfig

```bash
# Via Scaleway Console:
# Kubernetes > kagent-datligent > Kubeconfig > Download

# OU via script
cd /Users/adminmac/scaleway-kagent-datligent
./scripts/kubeconfig.sh get
```

### 2.5 Vérifier le Cluster

```bash
# Configurer kubectl
export KUBECONFIG=~/.kube/scaleway-kagent-datligent

# Vérifier nodes
kubectl get nodes

# Attendre que les nodes soient Ready
kubectl wait --for=condition=ready node --all --timeout=600s
```

**Résultat attendu** :
```
NAME                            STATUS   ROLES    AGE   VERSION
kagent-datligent-pool-1-xxxx   Ready    <none>   5m    v1.29.0
kagent-datligent-pool-1-yyyy   Ready    <none>   5m    v1.29.0
```

---

## 🤖 Phase 3 : Installation Kagent (1-2 heures)

### 3.1 Via Script Automatisé

```bash
cd /Users/adminmac/scaleway-kagent-datligent
./scripts/deploy.sh
```

**Le script déploie automatiquement** :
- Kagent Platform
- KMCP Controller
- ModelConfigs
- Observabilité (Prometheus + Grafana)

### 3.2 Ou Manuellement

```bash
# Ajouter repo Helm
helm repo add kagent https://charts.kagent.dev
helm repo update

# Installer Kagent
helm install kagent kagent/kagent \
  --namespace kagent \
  --create-namespace \
  --set ui.enabled=true \
  --set observability.enabled=true \
  --wait

# Vérifier
kubectl get pods -n kagent
```

### 3.3 Configurer ModelConfigs

```bash
# ModelConfig Anthropic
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

# Vérifier
kubectl get modelconfigs -n kagent
```

---

## 📊 Phase 4 : Installation Observabilité (1 heure)

### 4.1 Prometheus + Grafana

```bash
# Ajouter repo
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Installer
helm install kube-prometheus prometheus-community/kube-prometheus-stack \
  --namespace observability \
  --create-namespace \
  --set grafana.adminPassword=admin \
  --wait

# Vérifier
kubectl get pods -n observability
```

### 4.2 Accéder à Grafana

```bash
# Port-forward
kubectl port-forward -n observability svc/kube-prometheus-grafana 3000:80

# Ouvrir navigateur
# http://localhost:3000
# Username: admin
# Password: admin
```

---

## 🔌 Phase 5 : Installation KGateway (Optionnel - 1-2 heures)

### 5.1 Installer KGateway

```bash
# Créer namespace
kubectl create namespace kgateway-system

# Installer CRDs
kubectl apply -f https://raw.githubusercontent.com/kgateway-dev/kgateway/main/config/crd/bases/

# Installer KGateway
kubectl apply -f https://raw.githubusercontent.com/kgateway-dev/kgateway/main/config/rbac/
kubectl apply -f https://raw.githubusercontent.com/kgateway-dev/kgateway/main/config/manager/
```

### 5.2 Configurer Gateway

```bash
kubectl apply -f - << 'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: kagent-gateway
  namespace: kgateway-system
spec:
  gatewayClassName: kgateway
  listeners:
  - protocol: HTTP
    port: 80
    name: http
    allowedRoutes:
      namespaces:
        from: All
EOF
```

---

## ✅ Phase 6 : Validation (30 minutes)

### 6.1 Tests Fonctionnels

```bash
# Kagent
kubectl get agents -n kagent
kubectl get modelconfigs -n kagent

# Observabilité
kubectl get pods -n observability

# KGateway
kubectl get gateway -n kgateway-system

# Test déploiement
kubectl create deployment test-app --image=nginx --replicas=2
kubectl expose deployment test-app --port=80
kubectl get pods
```

### 6.2 Tests de Performance

```bash
# Ressources
kubectl top nodes
kubectl top pods -A

# Load Balancer
kubectl get svc
```

---

## 📝 Suivi des Coûts

### Estimations Réelles

| Composant | Estimation |
|-----------|------------|
| Worker Nodes (2x) | ~100€ |
| Load Balancer | ~15€ |
| Storage (100 GB) | ~8€ |
| **Total** | **~123€/mois** |

### Monitoring

```bash
# Scaleway Console
# Project > Analytics
# Configurer alerte si > 150€/mois
```

---

## 🔄 Rollback (si nécessaire)

```bash
# Revenir sur Kind
cd /Users/adminmac/k8s-kagent-datligent
kind export kubeconfig --name kagent-datligent

# OU supprimer cluster Scaleway
cd /Users/adminmac/scaleway-kagent-datligent/terraform
terraform destroy
```

---

## 📦 Checklist Complète

### Phase 1 : Préparation
- [ ] Compte Scaleway créé
- [ ] API Token généré
- [ ] Terraform.tfvars configuré
- [ ] scw CLI installé (optionnel)

### Phase 2 : Infrastructure
- [ ] Terraform initialisé
- [ ] Cluster Kapsule créé
- [ ] Nodes workers prêts
- [ ] Kubeconfig récupéré
- [ ] Connexion kubectl vérifiée

### Phase 3 : Kagent
- [ ] Kagent installé
- [ ] k8s-agent créé
- [ ] ModelConfigs configurés
- [ ] Kagent UI accessible

### Phase 4 : Observabilité
- [ ] Prometheus installé
- [ ] Grafana installé
- [ ] Dashboards créés

### Phase 5 : KGateway
- [ ] KGateway installé
- [ ] Gateway créé
- [ ] Routes configurées

### Phase 6 : Validation
- [ ] Tests fonctionnels passés
- [ ] Tests performance passés
- [ ] Coûts vérifiés

---

## 🎯 Critères de Succès

- ✅ Cluster opérationnel en 4 jours
- ✅ Coût mensuel < 150€
- ✅ KGateway stable (pas de CrashLoopBackOff)
- ✅ Performance équivalente ou supérieure à Kind
- ✅ Latence < 50ms (Paris)

---

## 📞 Support

- [Scaleway Kapsule Docs](https://www.scaleway.com/en/docs/compute/kubernetes/)
- [Kagent Docs](https://kagent.dev/docs)
- [Terraform Docs](https://www.terraform.io/docs)

---

**Prêt à démarrer ! Commencer par la Phase 1. 🚀**
