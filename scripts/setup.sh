#!/bin/bash

# FastAPI LocalStack GitOps Engine - Setup Script
# This script sets up a complete local development environment with:
# - Kind cluster
# - LocalStack
# - ArgoCD
# - Local container registry
# - Development namespace

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
KIND_CLUSTER_NAME="fastapi-dev"
KIND_CONFIG_FILE="kind-config.yaml"
LOCAL_REGISTRY_NAME="kind-registry"
LOCAL_REGISTRY_PORT="5001"
NAMESPACE="fastapi-app"
ARGOCD_NAMESPACE="argocd"
ARGOCD_USERNAME="admin"
ARGOCD_PASSWORD="argocd"

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if Docker is running
    if ! docker info > /dev/null 2>&1; then
        log_error "Docker is not running. Please start Docker first."
        exit 1
    fi
    
    # Check if kubectl is installed
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl is not installed. Please install kubectl first."
        exit 1
    fi
    
    # Check if kind is installed
    if ! command -v kind &> /dev/null; then
        log_error "kind is not installed. Please install kind first."
        log_info "You can install kind from: https://kind.sigs.k8s.io/docs/user/quick-start/"
        exit 1
    fi
    
    # Check if helm is installed
    if ! command -v helm &> /dev/null; then
        log_error "helm is not installed. Please install helm first."
        log_info "You can install helm from: https://helm.sh/docs/intro/install/"
        exit 1
    fi
    
    # Check if LocalStack is installed
    if ! command -v localstack &> /dev/null; then
        log_warning "LocalStack CLI is not installed. Installing via pip..."
        pip install localstack
    fi
    
    log_success "All prerequisites are met!"
}

setup_kind_cluster() {
    log_info "Setting up Kind cluster..."
    
    # Create kind config
    cat > $KIND_CONFIG_FILE <<EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
containerdConfigPatches:
  - plugin.shim.containerd.containerd.prometheus_configframe.SLOs = null
  - plugin.shim.containerd.containerd.prometheus_configframe.frameWorkCgroupSystemName = null
  - plugin.shim.containerd.containerd.prometheus_configframe.CgroupSystemName = null
  - plugin.shim.containerd.containerd.prometheus_configframe.frameWorkMetricsPath = null

# Setup local registry
containerdConfigPatches:
- |
  [plugins."io.containerd.grpc.v1.cri".registry.mirrors."localhost:${LOCAL_REGISTRY_PORT}"]
    endpoint = ["http://${LOCAL_REGISTRY_NAME}:${LOCAL_REGISTRY_PORT}"]

nodes:
- role: control-plane
  kubeadmConfigPatches:
  - |
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        node-labels: "ingress-ready=true"
  extraPortMappings:
  - containerPort: 80
    hostPort: 80
    protocol: TCP
  - containerPort: 443
    hostPort: 443
    protocol: TCP
  - containerPort: 4566
    hostPort: 4566
    protocol: TCP
    # LocalStack port
- role: worker
- role: worker
EOF

    # Create kind cluster
    if kind get clusters | grep -q "^${KIND_CLUSTER_NAME}$"; then
        log_warning "Kind cluster '${KIND_CLUSTER_NAME}' already exists. Deleting it..."
        kind delete cluster --name $KIND_CLUSTER_NAME
    fi
    
    kind create cluster --name $KIND_CLUSTER_NAME --config $KIND_CONFIG_FILE
    
    log_success "Kind cluster created successfully!"
}

setup_local_registry() {
    log_info "Setting up local container registry..."
    
    # Check if registry already exists
    if [ "$(docker inspect -f '{{.State.Running}}' ${LOCAL_REGISTRY_NAME} 2>/dev/null || true)" = "true" ]; then
        log_warning "Registry already running"
        return
    fi
    
    # Create local registry
    docker run -d \
        --name ${LOCAL_REGISTRY_NAME} \
        --network host \
        -p ${LOCAL_REGISTRY_PORT}:5000 \
        registry:2
    
    # Connect cluster to registry
    docker network connect kind ${LOCAL_REGISTRY_NAME} || true
    
    log_success "Local registry created and connected!"
}

setup_localstack() {
    log_info "Starting LocalStack..."
    
    # Check if LocalStack is already running
    if localstack status > /dev/null 2>&1; then
        log_warning "LocalStack is already running"
        return
    fi
    
    # Start LocalStack in the background
    localstack start -d
    
    # Wait for LocalStack to be ready
    log_info "Waiting for LocalStack to be ready..."
    for i in {1..30}; do
        if curl -s http://localhost:4566/_localstack/health > /dev/null; then
            log_success "LocalStack is ready!"
            break
        fi
        if [ $i -eq 30 ]; then
            log_error "LocalStack failed to start within 30 attempts"
            exit 1
        fi
        sleep 2
    done
}

setup_argocd() {
    log_info "Installing ArgoCD..."
    
    # Check if ArgoCD is already installed
    if kubectl get namespace $ARGOCD_NAMESPACE > /dev/null 2>&1; then
        log_warning "ArgoCD namespace already exists. Skipping installation."
        return
    fi
    
    # Create namespace
    kubectl create namespace $ARGOCD_NAMESPACE
    
    # Install ArgoCD
    kubectl apply -n $ARGOCD_NAMESPACE -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
    
    # Wait for ArgoCD to be ready
    log_info "Waiting for ArgoCD to be ready..."
    kubectl wait --for=condition=Available deployment/argocd-server -n $ARGOCD_NAMESPACE --timeout=300s
    
    log_success "ArgoCD installed successfully!"
    
    # Get ArgoCD initial password
    log_info "ArgoCD is available at: http://localhost:8080"
    log_info "Username: $ARGOCD_USERNAME"
    log_info "Initial password: $(kubectl -n $ARGOCD_NAMESPACE get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"
}

setup_development_namespace() {
    log_info "Setting up development namespace..."
    
    # Create namespace
    kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
    
    # Create registry secret for pulling images
    kubectl create secret docker-registry kind-registry-secret \
        --docker-server=localhost:$LOCAL_REGISTRY_PORT \
        --docker-username=reguser \
        --docker-password=regpass \
        --namespace=$NAMESPACE
    
    # Apply ArgoCD application
    kubectl apply -f argocd/application.yaml
    
    log_success "Development namespace and ArgoCD application configured!"
}

setup_monitoring() {
    log_info "Setting up monitoring stack..."
    
    # Check if monitoring namespace exists
    if kubectl get namespace monitoring > /dev/null 2>&1; then
        log_warning "Monitoring namespace already exists"
        return
    fi
    
    # Install Prometheus and Grafana using Helm
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo add grafana https://grafana.github.io/helm-charts
    helm repo update
    
    # Install kube-prometheus-stack
    helm install monitoring prometheus-community/kube-prometheus-stack \
        --namespace monitoring \
        --create-namespace \
        --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false \
        --set prometheus.prometheusSpec.podMonitorSelectorNilUsesHelmValues=false
    
    log_success "Monitoring stack installed!"
    log_info "Grafana is available at: http://localhost:3000"
    log_info "Username: admin"
    log_info "Password: prom-operator (default)"
}

deploy_application() {
    log_info "Deploying FastAPI application..."
    
    # Build and load Docker image
    log_info "Building FastAPI Docker image..."
    docker build -t localhost:$LOCAL_REGISTRY_PORT/fastapi-app:latest ./app
    
    # Load image into Kind cluster
    kind load docker-image localhost:$LOCAL_REGISTRY_PORT/fastapi-app:latest --name $KIND_CLUSTER_NAME
    
    # Deploy with Helm
    helm upgrade --install fastapi-app ./helm/fastapi-app \
        --namespace $NAMESPACE \
        --create-namespace \
        --set image.tag=latest \
        --set replicaCount=2 \
        --set ingress.enabled=true \
        --set ingress.className=nginx \
        --set ingress.hosts[0].host=fastapi-app.local \
        --set ingress.hosts[0].paths[0].path=/ \
        --set ingress.hosts[0].pathType=Prefix
    
    # Wait for deployment
    kubectl wait --for=condition=Available deployment/fastapi-app -n $NAMESPACE --timeout=300s
    
    log_success "FastAPI application deployed!"
}

verify_setup() {
    log_info "Verifying setup..."
    
    # Check cluster
    kubectl cluster-info --context kind-$KIND_CLUSTER_NAME
    
    # Check pods
    log_info "Checking pods in $NAMESPACE namespace:"
    kubectl get pods -n $NAMESPACE
    
    log_info "Checking ArgoCD application status:"
    kubectl get application -n $ARGOCD_NAMESPACE
    
    log_info "Checking LocalStack:"
    curl -s http://localhost:4566/_localstack/health | jq .
    
    log_success "Setup verification complete!"
}

print_summary() {
    echo
    echo "================================================================"
    log_success "FastAPI LocalStack GitOps Engine setup completed!"
    echo "================================================================"
    echo
    echo "🌍 Access Information:"
    echo "  • ArgoCD UI: http://localhost:8080"
    echo "    Username: $ARGOCD_USERNAME"
    echo "    Password: $(kubectl -n $ARGOCD_NAMESPACE get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"
    echo
    echo "  • FastAPI Application: http://fastapi-app.local (if ingress is configured)"
    echo "  • FastAPI Health: http://localhost:8000/health"
    echo "  • FastAPI Docs: http://localhost:8000/docs"
    echo
    echo "  • LocalStack: http://localhost:4566"
    echo "  • LocalStack Health: http://localhost:4566/_localstack/health"
    echo
    echo "  • Grafana: http://localhost:3000 (if monitoring enabled)"
    echo "    Username: admin"
    echo "    Password: prom-operator"
    echo
    echo "🔧 Useful Commands:"
    echo "  • View logs: kubectl logs -f deployment/fastapi-app -n $NAMESPACE"
    echo "  • Port forward: kubectl port-forward service/fastapi-app 8000:80 -n $NAMESPACE"
    echo "  • ArgoCD sync: argocd app sync fastapi-app"
    echo "  • LocalStack CLI: localstack status"
    echo
    echo "🧹 Cleanup:"
    echo "  • Run: ./scripts/destroy.sh"
    echo
    echo "================================================================"
}

main() {
    log_info "Starting FastAPI LocalStack GitOps Engine setup..."
    
    check_prerequisites
    setup_kind_cluster
    setup_local_registry
    setup_localstack
    setup_argocd
    setup_development_namespace
    setup_monitoring
    deploy_application
    verify_setup
    print_summary
}

# Run main function
main "$@"
