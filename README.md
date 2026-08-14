# Kubernetes on AWS: EKS Cluster with Terraform

A managed Kubernetes cluster (Amazon EKS) provisioned with modular
Terraform, running a containerized app deployed via plain Kubernetes
manifests — no Helm, no ALB Ingress Controller, kept deliberately
simple to focus on core Kubernetes and cluster-provisioning concepts.

## Architecture

![Architecture diagram](docs/architecture-diagram.svg)

Terraform provisions the VPC, EKS control plane, and a managed node
group of EC2 instances (SPOT capacity) in private subnets. The app is
deployed as a Kubernetes Deployment with 2 replicas, exposed via a
`Service` of type `LoadBalancer`, which automatically provisions an AWS
load balancer in the public subnet. An optional
`HorizontalPodAutoscaler` demonstrates Kubernetes-native scaling.

## Why this project, alongside the ECS Fargate one

This project intentionally uses the *same* sample app as the ECS
Fargate CI/CD project, deployed to Kubernetes instead — the point is
to demonstrate understanding of container orchestration at both
levels: a fully managed AWS-native service (ECS Fargate) and the
industry-standard open platform (Kubernetes/EKS) that most
mid-to-senior cloud/platform roles expect familiarity with.

## Modules

| Module | Provisions |
|---|---|
| `terraform/modules/vpc` | VPC, public + private subnets tagged for EKS/load balancer discovery, NAT gateway |
| `terraform/modules/ecr` | Container image repository |
| `terraform/modules/eks` | EKS control plane, managed node group, IAM roles, modern IAM-based cluster access (no `aws-auth` ConfigMap) |

## Project structure

```
eks-k8s-app/
├── app/                       # Sample Node.js/Express app (shared with ECS project)
│   ├── index.js
│   ├── package.json
│   ├── Dockerfile
│   └── .dockerignore
├── terraform/
│   ├── modules/
│   │   ├── vpc/
│   │   ├── ecr/
│   │   └── eks/
│   └── environments/
│       └── prod/
├── k8s/
│   ├── namespace.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   └── hpa.yaml               # optional autoscaling
├── docs/
│   ├── architecture-diagram.svg
│   ├── cost-estimate.md
│   └── deployment-guide.md
└── README.md
```

## Cost warning — read before deploying

Unlike the ECS Fargate project, **the EKS control plane costs
~$0.10/hour flat, whether or not anything is running on it.** Deploy,
demo, screenshot, and `terraform destroy` in one sitting — see
[docs/cost-estimate.md](docs/cost-estimate.md) for the full breakdown
and why this project needs more discipline about teardown timing than
the others.

## Prerequisites

- Terraform >= 1.5.0, AWS CLI configured
- `kubectl` installed
- Docker (with `--platform linux/amd64` if building on Apple Silicon)

## Deploy

Full step-by-step instructions are in
[docs/deployment-guide.md](docs/deployment-guide.md). Quick version:

```bash
cd terraform/environments/prod
terraform init
terraform apply

# Point kubectl at the new cluster
$(terraform output -raw configure_kubectl)

# Build + push the app image, update k8s/deployment.yaml with the ECR URL, then:
kubectl apply -f ../../../k8s/namespace.yaml
kubectl apply -f ../../../k8s/deployment.yaml
kubectl apply -f ../../../k8s/service.yaml

kubectl get service demo-app -n demo-app   # grab the EXTERNAL-IP
```

## Destroy

**Delete the Kubernetes Service before running `terraform destroy`** —
this lets AWS cleanly deprovision the load balancer it created outside
Terraform's direct management:

```bash
kubectl delete -f k8s/service.yaml
kubectl delete -f k8s/deployment.yaml
kubectl delete -f k8s/namespace.yaml

cd terraform/environments/prod
terraform destroy
```

## What this demonstrates

- Kubernetes fundamentals: Deployments, Services, Namespaces, HPA
- EKS cluster provisioning via Terraform, including modern IAM-based cluster access control
- Understanding of the cost model differences between serverless containers (Fargate) and managed Kubernetes (EKS)
- Correct teardown ordering when infrastructure spans both Terraform-managed and Kubernetes-managed resources
- SPOT capacity usage for cost-conscious node provisioning
