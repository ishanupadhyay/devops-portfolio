#!/bin/bash

# FastAPI LocalStack GitOps Engine - Destroy Script
# This script cleans up the complete local development environment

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
MONITORING_NAMESPACE="monitoring"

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

confirm_action() {
    read -p "Are you sure you want to destroy the environment? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Action cancelled."
        exit 0
    fi
}

cleanup_argocd() {
    log_info "Cleaning up ArgoCD..."
    
    # Delete ArgoCD applications
    if kubectl get application -n $ARGOCD_NAMESPACE > /dev/null 2>&1; then
        kubectl delete -f argocd/application.yaml --ignore-not-found=true
        log_info "Deleted ArgoCD applications"
    fi
    
    # Uninstall ArgoCD
    if kubectl get namespace $ARGOCD_NAMESPACE > /dev/null 2>&1; then
        kubectl delete -n $ARGOCD_NAMESPACE -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml --ignore-not-found=true
        kubectl delete namespace $ARGOCD_NAMESPACE --ignore-not-found=true
        log_info "Uninstalled ArgoCD"
    fi
}

cleanup_monitoring() {
    log_info "Cleaning up monitoring stack..."
    
    if helm list -n $MONITORING_NAMESPACE | grep -q monitoring; then
        helm uninstall monitoring -n $MONITORING_NAMESPACE
        kubectl delete namespace $MONITORING_NAMESPACE --ignore-not-found=true
        log_info "Uninstalled monitoring stack"
    fi
}

cleanup_application() {
    log_info "Cleaning up FastAPI application..."
    
    # Uninstall Helm release
    if helm list -n $NAMESPACE | grep -q fastapi-app; then
        helm uninstall fastapi-app -n $NAMESPACE
        log_info "Uninstalled FastAPI Helm release"
    fi
    
    # Delete namespace
    kubectl delete namespace $NAMESPACE --ignore-not-found=true
    log_info "Deleted application namespace"
}

cleanup_localstack() {
    log_info "Stopping LocalStack..."
    
    if command -v localstack &> /dev/null; then
        localstack stop || true
        log_info "Stopped LocalStack"
    fi
}

cleanup_kind_cluster() {
    log_info "Cleaning up Kind cluster..."
    
    # Delete kind cluster
    if kind get clusters | grep -q "^${KIND_CLUSTER_NAME}$"; then
        kind delete cluster --name $KIND_CLUSTER_NAME
        log_info "Deleted Kind cluster"
    else
        log_warning "Kind cluster '$KIND_CLUSTER_NAME' not found"
    fi
    
    # Clean up config file
    if [ -f "$KIND_CONFIG_FILE" ]; then
        rm -f "$KIND_CONFIG_FILE"
        log_info "Removed Kind config file"
    fi
}

cleanup_local_registry() {
    log_info "Cleaning up local registry..."
    
    # Stop and remove registry container
    if docker ps -a --format '{{.Names}}' | grep -q "^${LOCAL_REGISTRY_NAME}$"; then
        docker stop $LOCAL_REGISTRY_NAME || true
        docker rm $LOCAL_REGISTRY_NAME || true
        log_info "Removed local registry"
    else
        log_warning "Local registry '$LOCAL_REGISTRY_NAME' not found"
    fi
}

cleanup_docker_images() {
    log_info "Cleaning up Docker images..."
    
    # Remove project-specific images
    docker images | grep "localhost:$LOCAL_REGISTRY_PORT" | awk '{print $1":"$2}' | xargs -r docker rmi || true
    docker images | grep "fastapi-localstack" | awk '{print $1":"$2}' | xargs -r docker rmi || true
    
    log_info "Cleaned up Docker images"
}

cleanup_volumes() {
    log_info "Cleaning up volumes..."
    
    # Remove unused volumes
    docker volume prune -f || true
    
    log_info "Cleaned up volumes"
}

cleanup_networks() {
    log_info "Cleaning up networks..."
    
    # Remove unused networks
    docker network prune -f || true
    
    log_info "Cleaned up networks"
}

verify_cleanup() {
    log_info "Verifying cleanup..."
    
    # Check if resources still exist
    if kind get clusters | grep -q "^${KIND_CLUSTER_NAME}$"; then
        log_warning "Kind cluster '$KIND_CLUSTER_NAME' still exists"
    else
        log_success "Kind cluster cleaned up"
    fi
    
    if docker ps -a --format '{{.Names}}' | grep -q "^${LOCAL_REGISTRY_NAME}$"; then
        log_warning "Local registry container still exists"
    else
        log_success "Local registry cleaned up"
    fi
    
    if kubectl get namespace $NAMESPACE > /dev/null 2>&1; then
        log_warning "Application namespace still exists"
    else
        log_success "Application namespace cleaned up"
    fi
    
    if kubectl get namespace $ARGOCD_NAMESPACE > /dev/null 2>&1; then
        log_warning "ArgoCD namespace still exists"
    else
        log_success "ArgoCD namespace cleaned up"
    fi
}

print_summary() {
    echo
    echo "================================================================"
    log_success "FastAPI LocalStack GitOps Engine cleanup completed!"
    echo "================================================================"
    echo
    echo "🧹 Cleaned up components:"
    echo "  • Kind cluster: $KIND_CLUSTER_NAME"
    echo "  • Local registry: $LOCAL_REGISTRY_NAME"
    echo "  • LocalStack"
    echo "  • ArgoCD"
    echo "  • Monitoring stack"
    echo "  • Application namespace: $NAMESPACE"
    echo "  • Docker images and volumes"
    echo
    echo "📝 To start fresh, run:"
    echo "  ./scripts/setup.sh"
    echo
    echo "================================================================"
}

main() {
    log_info "Starting FastAPI LocalStack GitOps Engine cleanup..."
    
    # Ask for confirmation
    confirm_action
    
    # Perform cleanup in reverse order
    cleanup_argocd
    cleanup_monitoring
    cleanup_application
    cleanup_localstack
    cleanup_docker_images
    cleanup_volumes
    cleanup_networks
    cleanup_local_registry
    cleanup_kind_cluster
    
    # Verify cleanup
    verify_cleanup
    
    # Print summary
    print_summary
}

# Run main function
main "$@"
