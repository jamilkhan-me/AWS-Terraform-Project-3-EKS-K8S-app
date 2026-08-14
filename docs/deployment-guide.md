# Deployment guide

From zero to a running app on Kubernetes (EKS), region
**eu-north-1 (Stockholm)**.

## Prerequisites

- Terraform >= 1.5.0, AWS CLI configured
- `kubectl` installed (`kubectl version --client` to check)
- Docker installed

## Step 1 — Configure the backend

Reuse your existing S3 bucket/DynamoDB table from your other projects if
you like — just make sure the `key` in
`terraform/environments/prod/backend.tf` is unique
(`eks-k8s-app/prod/terraform.tfstate`, already set).

## Step 2 — Provision the cluster

```bash
cd terraform/environments/prod
terraform init
terraform plan
terraform apply
```

**This takes 10-15 minutes** — EKS control plane creation is slow
compared to ECS. This is normal, not an error.

## Step 3 — Point kubectl at your new cluster

```bash
terraform output configure_kubectl
```

Copy and run the command it prints, something like:

```bash
aws eks update-kubeconfig --region eu-north-1 --name eks-demo-cluster
```

Verify it worked:

```bash
kubectl get nodes
```

You should see 2 nodes listed with status `Ready`. If you see an
authentication error here, see the troubleshooting table below — this
is the most common thing that trips people up on EKS specifically.

## Step 4 — Build and push the app image

```bash
cd ../../../app  # back to project root, into app/
terraform -chdir=../terraform/environments/prod output ecr_repository_url
```

Then:

```bash
aws ecr get-login-password --region eu-north-1 | docker login --username AWS --password-stdin <ecr_repository_url>
docker build --platform linux/amd64 -t <ecr_repository_url>:latest .
docker push <ecr_repository_url>:latest
```

(The `--platform linux/amd64` flag matters if you're on an Apple
Silicon Mac — same issue as the ECS project.)

## Step 5 — Update the Deployment manifest with your image

Open `k8s/deployment.yaml` and replace `<ECR_REPOSITORY_URL>` with the
actual URL from Step 4's output.

## Step 6 — Deploy to the cluster

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
```

Watch the pods come up:

```bash
kubectl get pods -n demo-app -w
```

Both should reach `Running` within a minute or two. Ctrl+C to stop
watching once they do.

## Step 7 — Get the load balancer URL

```bash
kubectl get service demo-app -n demo-app
```

Look at the `EXTERNAL-IP` column — it'll show a hostname (not a raw
IP). It can take 2-3 minutes to become available after first creation.

```bash
curl http://<EXTERNAL-IP-FROM-ABOVE>
```

You should get back JSON: `{"message":"Hello from Kubernetes on EKS!", ...}`.

## Step 8 (optional) — Enable autoscaling

The HPA needs the `metrics-server` addon, which isn't installed by
default on EKS:

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl apply -f k8s/hpa.yaml
kubectl get hpa -n demo-app
```

Give it a minute or two for the `TARGETS` column to show a real
percentage instead of `<unknown>`.

## Step 9 — Tear down (do this promptly — see cost-estimate.md)

```bash
kubectl delete -f k8s/service.yaml   # do this FIRST, so AWS releases the load balancer cleanly
kubectl delete -f k8s/deployment.yaml
kubectl delete -f k8s/hpa.yaml       # if you applied it
kubectl delete -f k8s/namespace.yaml

cd ../terraform/environments/prod
terraform destroy
```

Deleting the Kubernetes Service first matters — it deprovisions the
AWS load balancer cleanly. If you `terraform destroy` while the
Service still exists, Terraform can sometimes leave an orphaned load
balancer behind since it was created outside Terraform's awareness (by
Kubernetes's cloud provider integration, not by a `.tf` resource).

## Troubleshooting common errors

| Error | Likely cause | Fix |
|---|---|---|
| `kubectl get nodes` returns "error: You must be logged in to the server (Unauthorized)" | Your IAM identity doesn't have an EKS access entry | Confirm you ran `terraform apply` as the same IAM user/role referenced by `data.aws_caller_identity.current` — if you switched AWS profiles/roles between apply and now, re-run `aws eks update-kubeconfig` under the original identity, or add a new access entry for your current identity |
| Nodes stuck `NotReady` | Node IAM role missing a required policy, or no route to internet (NAT) | Check the node role has all 3 required policy attachments; check NAT gateway exists and route table is correct |
| Pods stuck `ImagePullBackOff` | Wrong image URL in deployment.yaml, or image built for wrong architecture | Confirm `<ECR_REPOSITORY_URL>` was actually replaced; confirm you built with `--platform linux/amd64` |
| `EXTERNAL-IP` stuck on `<pending>` for a long time | Public subnets missing the `kubernetes.io/role/elb` tag | Confirm the VPC module applied correctly with subnet tags intact — check subnet tags in the AWS Console |
| `terraform destroy` hangs on VPC deletion | A load balancer created by Kubernetes (not Terraform) is still attached to the VPC | Run `kubectl delete -f k8s/service.yaml` first, wait a minute for AWS to deprovision the LB, then retry destroy |

If you hit something not listed here, paste the exact error and we'll
debug it together.
