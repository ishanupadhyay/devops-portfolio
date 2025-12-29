"""
FastAPI LocalStack GitOps Engine

A production-ready FastAPI application demonstrating modern DevOps practices
with LocalStack integration, Kubernetes deployment, and GitOps workflows.
"""

from fastapi import FastAPI, HTTPException, BackgroundTasks
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import boto3
import os
import logging
from typing import Dict, Any, Optional
import uvicorn
from pydantic import BaseModel
import json
from datetime import datetime

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Initialize FastAPI app
app = FastAPI(
    title="FastAPI LocalStack GitOps Engine",
    description="A comprehensive DevOps demonstration with FastAPI, LocalStack, Terraform, and GitOps",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc"
)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Pydantic models
class HealthResponse(BaseModel):
    status: str
    timestamp: str
    version: str
    environment: str

class LocalStackResponse(BaseModel):
    status: str
    message: str
    data: Optional[Dict[str, Any]] = None

class BucketCreateRequest(BaseModel):
    bucket_name: str
    region: Optional[str] = "us-east-1"

class AppInfo(BaseModel):
    app_name: str
    version: str
    description: str
    features: list
    tech_stack: Dict[str, str]

# Global variables for LocalStack configuration
LOCALSTACK_ENDPOINT = os.getenv("LOCALSTACK_ENDPOINT", "http://localhost:4566")
AWS_REGION = os.getenv("AWS_REGION", "us-east-1")

def get_localstack_client(service: str = "s3"):
    """Create a boto3 client for LocalStack"""
    try:
        client = boto3.client(
            service,
            endpoint_url=LOCALSTACK_ENDPOINT,
            region_name=AWS_REGION,
            aws_access_key_id="test",
            aws_secret_access_key="test"
        )
        return client
    except Exception as e:
        logger.error(f"Failed to create {service} client: {str(e)}")
        raise

@app.get("/", response_model=AppInfo)
async def root():
    """Root endpoint with application information"""
    return AppInfo(
        app_name="FastAPI LocalStack GitOps Engine",
        version="1.0.0",
        description="Production-ready FastAPI app with DevOps best practices",
        features=[
            "FastAPI with async/await support",
            "LocalStack integration for AWS services",
            "Health checks and monitoring",
            "Docker containerization",
            "Kubernetes deployment with Helm",
            "GitOps workflow with ArgoCD",
            "CI/CD with GitHub Actions",
            "Infrastructure as Code with Terraform"
        ],
        tech_stack={
            "framework": "FastAPI",
            "cloud": "AWS (LocalStack)",
            "containerization": "Docker",
            "orchestration": "Kubernetes",
            "gitops": "ArgoCD",
            "iac": "Terraform",
            "cicd": "GitHub Actions",
            "testing": "pytest"
        }
    )

@app.get("/health", response_model=HealthResponse)
async def health_check():
    """Health check endpoint"""
    return HealthResponse(
        status="healthy",
        timestamp=datetime.utcnow().isoformat(),
        version="1.0.0",
        environment=os.getenv("ENVIRONMENT", "development")
    )

@app.post("/localstack/buckets", response_model=LocalStackResponse)
async def create_bucket(request: BucketCreateRequest, background_tasks: BackgroundTasks):
    """Create an S3 bucket in LocalStack"""
    try:
        s3_client = get_localstack_client("s3")
        
        # Check if bucket exists
        try:
            s3_client.head_bucket(Bucket=request.bucket_name)
            return LocalStackResponse(
                status="exists",
                message=f"Bucket '{request.bucket_name}' already exists"
            )
        except s3_client.exceptions.ClientError:
            # Bucket doesn't exist, create it
            s3_client.create_bucket(Bucket=request.bucket_name)
            
            # Add background task to log the creation
            background_tasks.add_task(
                logger.info, 
                f"Created S3 bucket: {request.bucket_name} in region {request.region}"
            )
            
            return LocalStackResponse(
                status="created",
                message=f"Successfully created bucket '{request.bucket_name}'",
                data={
                    "bucket_name": request.bucket_name,
                    "region": request.region,
                    "endpoint": LOCALSTACK_ENDPOINT
                }
            )
            
    except Exception as e:
        logger.error(f"Failed to create bucket: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to create bucket: {str(e)}")

@app.get("/localstack/buckets", response_model=LocalStackResponse)
async def list_buckets():
    """List all S3 buckets in LocalStack"""
    try:
        s3_client = get_localstack_client("s3")
        response = s3_client.list_buckets()
        
        buckets = [
            {
                "name": bucket["Name"],
                "creation_date": bucket["CreationDate"].isoformat() if bucket["CreationDate"] else None
            }
            for bucket in response.get("Buckets", [])
        ]
        
        return LocalStackResponse(
            status="success",
            message=f"Found {len(buckets)} buckets",
            data={"buckets": buckets}
        )
        
    except Exception as e:
        logger.error(f"Failed to list buckets: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to list buckets: {str(e)}")

@app.get("/localstack/buckets/{bucket_name}/objects", response_model=LocalStackResponse)
async def list_objects(bucket_name: str):
    """List objects in an S3 bucket"""
    try:
        s3_client = get_localstack_client("s3")
        
        # Check if bucket exists
        try:
            s3_client.head_bucket(Bucket=bucket_name)
        except s3_client.exceptions.ClientError:
            raise HTTPException(status_code=404, detail=f"Bucket '{bucket_name}' not found")
        
        response = s3_client.list_objects_v2(Bucket=bucket_name)
        
        objects = []
        if "Contents" in response:
            objects = [
                {
                    "key": obj["Key"],
                    "size": obj["Size"],
                    "last_modified": obj["LastModified"].isoformat() if obj["LastModified"] else None,
                    "etag": obj["ETag"]
                }
                for obj in response["Contents"]
            ]
        
        return LocalStackResponse(
            status="success",
            message=f"Found {len(objects)} objects in bucket '{bucket_name}'",
            data={"bucket": bucket_name, "objects": objects}
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Failed to list objects: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to list objects: {str(e)}")

@app.get("/localstack/status")
async def localstack_status():
    """Check LocalStack connectivity"""
    try:
        s3_client = get_localstack_client("s3")
        response = s3_client.list_buckets()
        
        return {
            "status": "connected",
            "endpoint": LOCALSTACK_ENDPOINT,
            "region": AWS_REGION,
            "services_available": ["s3"],
            "bucket_count": len(response.get("Buckets", []))
        }
        
    except Exception as e:
        logger.error(f"LocalStack connection failed: {str(e)}")
        return {
            "status": "disconnected",
            "endpoint": LOCALSTACK_ENDPOINT,
            "error": str(e)
        }

@app.get("/metrics")
async def get_metrics():
    """Application metrics endpoint"""
    try:
        # Get LocalStack status
        ls_status = await localstack_status()
        
        return {
            "application": {
                "status": "running",
                "version": "1.0.0",
                "uptime": "N/A",  # In production, calculate actual uptime
                "requests_total": 0  # In production, use proper metrics
            },
            "localstack": ls_status,
            "infrastructure": {
                "kubernetes": os.getenv("KUBERNETES_SERVICE_HOST") is not None,
                "docker": os.path.exists("/.dockerenv"),
                "environment": os.getenv("ENVIRONMENT", "development")
            }
        }
        
    except Exception as e:
        logger.error(f"Failed to get metrics: {str(e)}")
        raise HTTPException(status_code=500, detail=f"Failed to get metrics: {str(e)}")

@app.exception_handler(Exception)
async def global_exception_handler(request, exc):
    """Global exception handler"""
    logger.error(f"Global exception: {str(exc)}")
    return JSONResponse(
        status_code=500,
        content={
            "error": "Internal server error",
            "detail": str(exc) if os.getenv("ENVIRONMENT") == "development" else "Something went wrong"
        }
    )

if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=8000,
        reload=True,
        log_level="info"
    )
