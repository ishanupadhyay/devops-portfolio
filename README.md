# DevOps Portfolio Project

This project demonstrates a basic CI/CD pipeline using:

- GitHub Actions
- Docker

## CI/CD Workflow

1. Code is pushed to main.
2. GitHub Actions builds a Docker image.
3. Image is pushed to DockerHub.
4. App is deployed to a web server or GitHub Pages.

## How to Use

```bash
docker build -t devops-portfolio .
docker run -p 8080:80 devops-portfolio
```

## Live Demo

👉 https://your-website-url