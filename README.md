# FastAPI LocalStack GitOps Engine

A comprehensive DevOps demonstration project showcasing modern cloud-native development practices with FastAPI, LocalStack AWS simulation, Kubernetes, and GitOps deployment using ArgoCD.

## 🌟 Features

- **FastAPI Application**: Modern Python web framework with async capabilities
- **LocalStack Integration**: AWS service simulation for local development
- **Kubernetes Deployment**: Production-ready Kubernetes manifests
- **Helm Charts**: Package management for Kubernetes applications
- **GitOps with ArgoCD**: Declarative deployment and application management
- **Terraform Infrastructure**: Infrastructure as Code for AWS resources
- **CI/CD Pipelines**: Automated testing and deployment with GitHub Actions
- **Monitoring Stack**: Prometheus, Grafana, and Jaeger for observability
- **Local Development**: Docker Compose setup for local environment
- **Kind Cluster**: Local Kubernetes cluster for testing

## 🏗️ Architecture

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   GitHub Repo   │───▶│  GitHub Actions  │───▶│   ArgoCD        │
│                 │    │                  │    │                 │
│ • App Source    │    │ • CI/CD Pipeline │    │ • GitOps        │
│ • Helm Charts   │    │ • Tests          │    │ • Deployment    │
│ • Terraform     │    │ • Security Scan  │    │ • Monitoring    │
│ • ArgoCD Config │    │ • Build & Push   │    │                 │
└─────────────────┘    └──────────────────┘    └─────────────────┘
                                │
                                ▼
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   Docker Hub    │    │   Kubernetes     │    │   LocalStack    │
│                 │    │                  │    │                 │
│ • Container     │    │ • FastAPI App    │    │ • S3            │
│   Images        │    │ • Monitoring     │    │ • DynamoDB      │
│ • Automated     │    │ • ArgoCD         │    │ • SQS/SNS       │
│   Builds        │    │ • Ingress        │    │ • Lambda        │
└─────────────────┘    └──────────────────┘    └─────────────────┘
```

## 🚀 Quick Start

### Prerequisites

- Docker and Docker Compose
- kubectl
- Helm 3+
- Kind (Kubernetes in Docker)
- Terraform
- Git

### Option 1: Automated Setup (Recommended)

```bash
# Clone the repository
git clone https://github.com/your-org/fastapi-localstack-gitops-engine.git
cd fastapi-localstack-gitops-engine

# Run the automated setup script
./scripts/setup.sh
```

### Option 2: Manual Setup

```bash
# Start with Docker Compose (for local development)
docker-compose up -d

# Or setup Kind cluster for Kubernetes
kind create cluster --config kind-config.yaml

# Install ArgoCD
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Deploy application with Helm
helm upgrade --install fastapi-app ./helm/fastapi-app \
  --namespace fastapi-app \
  --create-namespace \
  --set image.tag=latest
```

## 📁 Project Structure

```
fastapi-localstack-gitops-engine/
├── app/                          # FastAPI application
│   ├── main.py                   # Application entry point
│   ├── requirements.txt          # Python dependencies
│   ├── Dockerfile               # Container definition
│   └── tests/                   # Application tests
│       └── test_main.py
├── .github/workflows/           # CI/CD pipelines
│   ├── ci.yml                   # Continuous Integration
│   └── cd-trigger.yml          # Continuous Deployment
├── terraform/                   # Infrastructure as Code
│   ├── main.tf                 # Main resources
│   ├── variables.tf            # Input variables
│   ├── outputs.tf              # Output values
│   └── provider.tf             # Provider configuration
├── helm/fastapi-app/           # Helm chart
│   ├── Chart.yaml              # Chart metadata
│   ├── values.yaml             # Default values
│   └── templates/              # Kubernetes manifests
│       ├── deployment.yaml
│       ├── service.yaml
│       ├── ingress.yaml
│       ├── hpa.yaml
│       ├── serviceaccount.yaml
│       └── _helpers.tpl
├── argocd/                     # ArgoCD configuration
│   └── application.yaml        # Application manifest
├── scripts/                    # Automation scripts
│   ├── setup.sh               # Environment setup
│   └── destroy.sh             # Environment cleanup
├── monitoring/                 # Monitoring configuration
│   ├── prometheus.yml         # Prometheus config
│   └── grafana/               # Grafana dashboards
│       ├── datasources/
│       └── dashboards/
├── docker-compose.yml          # Local development
├── kind-config.yaml           # Kind cluster config
└── README.md                  # This file
```

## 🔧 Configuration

### Environment Variables

#### FastAPI Application
- `ENVIRONMENT`: Environment name (development/production)
- `DEBUG`: Enable debug mode
- `DATABASE_URL`: PostgreSQL connection string
- `REDIS_URL`: Redis connection string
- `LOCALSTACK_ENDPOINT`: LocalStack service endpoint
- `AWS_REGION`: AWS region
- `AWS_ACCESS_KEY_ID`: AWS access key
- `AWS_SECRET_ACCESS_KEY`: AWS secret key

#### Terraform Variables
- `aws_region`: AWS region (default: us-east-1)
- `aws_access_key`: AWS access key (default: test)
- `aws_secret_key`: AWS secret key (default: test)
- `localstack_endpoint`: LocalStack endpoint (default: http://localhost:4566)
- `environment`: Environment name

### Helm Values

Key configuration options in `helm/fastapi-app/values.yaml`:

```yaml
image:
  repository: your-org/fastapi-localstack-gitops-engine
  tag: "1.0.0"

replicaCount: 3

service:
  type: ClusterIP
  port: 80

ingress:
  enabled: true
  className: "nginx"

resources:
  limits:
    cpu: 500m
    memory: 512Mi
  requests:
    cpu: 100m
    memory: 128Mi

autoscaling:
  enabled: true
  minReplicas: 2
  maxReplicas: 10
```

## 🎯 Usage

### Local Development

1. **Start Local Environment**:
   ```bash
   docker-compose up -d
   ```

2. **Access Services**:
   - FastAPI App: http://localhost:8000
   - API Documentation: http://localhost:8000/docs
   - Prometheus: http://localhost:9090
   - Grafana: http://localhost:3000 (admin/admin)
   - Jaeger: http://localhost:16686
   - LocalStack: http://localhost:4566

3. **Run Tests**:
   ```bash
   cd app
   pytest
   ```

### Kubernetes Deployment

1. **Setup Kind Cluster**:
   ```bash
   kind create cluster --config kind-config.yaml
   ```

2. **Install ArgoCD**:
   ```bash
   kubectl create namespace argocd
   kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
   ```

3. **Deploy Application**:
   ```bash
   helm upgrade --install fastapi-app ./helm/fastapi-app \
     --namespace fastapi-app \
     --create-namespace
   ```

4. **Access Application**:
   ```bash
   kubectl port-forward service/fastapi-app 8000:80 -n fastapi-app
   ```

### Terraform Infrastructure

1. **Initialize Terraform**:
   ```bash
   cd terraform
   terraform init
   ```

2. **Plan Infrastructure**:
   ```bash
   terraform plan -var="environment=development"
   ```

3. **Apply Configuration**:
   ```bash
   terraform apply -var="environment=development"
   ```

## 🔄 CI/CD Pipeline

### GitHub Actions Workflows

#### Continuous Integration (`ci.yml`)
- **Triggers**: Push/PR to main branch
- **Jobs**:
  - Code quality checks
  - Security scanning with SonarCloud
  - Unit tests
  - Integration tests
  - Docker image build and push

#### Continuous Deployment (`cd-trigger.yml`)
- **Triggers**: Successful CI workflow completion
- **Jobs**:
  - ArgoCD application sync
  - Helm values update
  - Deployment status monitoring
  - Notification handling

### Pipeline Flow
1. Developer pushes code to GitHub
2. CI pipeline triggers automatically
3. Tests and quality checks run
4. Docker image built and pushed
5. CD pipeline triggers on CI success
6. ArgoCD syncs application to Kubernetes
7. Deployment status reported

## 📊 Monitoring & Observability

### Prometheus Metrics
- Application metrics endpoint: `/metrics`
- System metrics collection
- Custom business metrics

### Grafana Dashboards
- **Application Dashboard**: Request rates, response times, error rates
- **Infrastructure Dashboard**: CPU, memory, network usage
- **Business Dashboard**: Custom metrics and KPIs

### Distributed Tracing
- **Jaeger Integration**: Request tracing across services
- **OpenTelemetry**: Standardized observability

### Logging
- **Structured Logging**: JSON formatted logs
- **Centralized Collection**: Elasticsearch aggregation
- **Log Analysis**: Kibana visualization

## 🛠️ Development

### Adding New Features

1. **Update Application Code**:
   ```bash
   # Modify app/main.py or add new modules
   # Update tests in app/tests/
   ```

2. **Update Helm Chart** (if needed):
   ```bash
   # Modify helm/fastapi-app/values.yaml
   # Update templates if required
   ```

3. **Update Terraform** (if infrastructure changes):
   ```bash
   # Modify terraform/main.tf
   # Update variables if needed
   ```

4. **Test Changes**:
   ```bash
   # Run local tests
   docker-compose up -d
   pytest
   
   # Test Kubernetes deployment
   kind create cluster --config kind-config.yaml
   helm upgrade --install fastapi-app ./helm/fastapi-app
   ```

5. **Commit and Push**:
   ```bash
   git add .
   git commit -m "feat: add new feature"
   git push origin main
   ```

### Testing

#### Unit Tests
```bash
cd app
pytest tests/
```

#### Integration Tests
```bash
docker-compose up -d
pytest tests/integration/
```

#### End-to-End Tests
```bash
kind create cluster --config kind-config.yaml
helm upgrade --install fastapi-app ./helm/fastapi-app
pytest tests/e2e/
```

## 🏗️ Infrastructure Components

### AWS Resources (via Terraform)
- **S3 Buckets**: Data storage and static hosting
- **DynamoDB Tables**: NoSQL database
- **SNS/SQS**: Message queuing and notifications
- **IAM Roles/Policies**: Access management
- **CloudWatch**: Monitoring and logging

### Kubernetes Resources
- **Deployments**: Application pods
- **Services**: Network access
- **Ingress**: External access
- **HPA**: Horizontal pod autoscaling
- **ServiceMonitor**: Prometheus integration

### Monitoring Stack
- **Prometheus**: Metrics collection
- **Grafana**: Visualization and dashboards
- **Jaeger**: Distributed tracing
- **AlertManager**: Alert management

## 🔒 Security

### Container Security
- Non-root user execution
- Read-only root filesystem
- Security context constraints
- Image scanning in CI pipeline

### Network Security
- Network policies
- Ingress TLS encryption
- Service mesh ready

### Access Control
- RBAC for Kubernetes
- IAM roles for AWS
- ArgoCD project restrictions

## 🚀 Deployment Strategies

### Blue-Green Deployment
- Zero-downtime updates
- Quick rollback capability
- Traffic splitting

### Canary Deployment
- Gradual rollout
- Risk mitigation
- Automatic rollback

### GitOps Deployment
- Declarative configuration
- Drift detection
- Automated sync

## 📈 Performance

### Scaling
- Horizontal Pod Autoscaler (HPA)
- Vertical Pod Autoscaler (VPA)
- Cluster autoscaling

### Optimization
- Resource requests/limits
- Health checks
- Graceful shutdown
- Connection pooling

## 🐛 Troubleshooting

### Common Issues

#### LocalStack Connection Issues
```bash
# Check LocalStack status
curl http://localhost:4566/_localstack/health

# Restart LocalStack
docker-compose restart localstack
```

#### Kubernetes Deployment Issues
```bash
# Check pod status
kubectl get pods -n fastapi-app

# View logs
kubectl logs -f deployment/fastapi-app -n fastapi-app

# Check events
kubectl get events -n fastapi-app --sort-by='.lastTimestamp'
```

#### ArgoCD Sync Issues
```bash
# Check application status
kubectl get application -n argocd

# View ArgoCD logs
kubectl logs -f deployment/argocd-server -n argocd

# Manual sync
argocd app sync fastapi-app
```

### Debug Mode
Enable debug mode by setting environment variables:
```bash
DEBUG=1
LOG_LEVEL=DEBUG
```

## 📚 Additional Resources

- [FastAPI Documentation](https://fastapi.tiangolo.com/)
- [LocalStack Documentation](https://docs.localstack.cloud/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [Helm Documentation](https://helm.sh/docs/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Terraform Documentation](https://www.terraform.io/docs/)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Run the test suite
6. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 👥 Authors

- **FastAPI LocalStack GitOps Engine Team**

## 🙏 Acknowledgments

- FastAPI team for the excellent framework
- LocalStack for AWS simulation
- ArgoCD team for GitOps capabilities
- Kubernetes community for container orchestration
- All contributors and testers

---

**Happy Deploying! 🚀**
