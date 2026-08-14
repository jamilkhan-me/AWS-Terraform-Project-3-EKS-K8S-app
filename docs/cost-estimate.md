# Cost estimate

Region: eu-north-1 (Stockholm). Prices are approximate on-demand/spot
rates and can change — always confirm with the
[AWS Pricing Calculator](https://calculator.aws) before relying on
these numbers.

## Read this before deploying

**EKS is meaningfully more expensive than the ECS/Fargate project**,
because of one specific charge:

> The EKS control plane costs **$0.10/hour flat (~$73/month)**,
> regardless of whether you have 0 nodes or 100 nodes running. This is
> not optional and cannot be reduced — it's the price of having a
> managed Kubernetes control plane at all.

This is the single biggest difference versus your other two projects,
where idle infrastructure cost pennies per hour. With EKS, the clock
starts the moment `terraform apply` finishes creating the cluster —
**not** when you deploy an app to it.

## As deployed by this project (demo-sized)

| Resource | Configuration | Approx. cost |
|---|---|---|
| EKS control plane | 1x cluster | $0.10/hour (~$73/month if left running) |
| Worker nodes | 2x t3.medium, SPOT | ~$0.014/hour combined (SPOT is roughly 70% cheaper than on-demand) |
| NAT Gateway | 1x, single-AZ | ~$0.045/hour + data processing |
| Load Balancer | Classic ELB (from Service type LoadBalancer) | ~$0.023/hour + data processing |
| ECR storage | A few images | Usually under $1/month |

**Combined hourly rate while running: roughly $0.18-0.20/hour**, or
about **$130-145/month** if left running continuously.

## What actually costs money for a portfolio project

If you deploy it, run kubectl commands, take screenshots, then
`terraform destroy` within a couple hours:

| Item | Cost |
|---|---|
| ~2 hours of a fully running cluster (control plane + nodes + NAT + LB) | ~$0.35-0.40 |

**Realistic total to build, demo, and tear down this project multiple times: under $3 per session**, exactly like your other two projects — but only if you actually destroy it promptly. This one punishes forgetting far more than ECS did.

## Cost-reduction options

- **SPOT node capacity** (already the default here) — meaningfully cheaper than on-demand, and totally fine for a demo where brief interruption doesn't matter.
- Drop to a single node (`node_desired_size = 1`) if you just need to prove it works, not demonstrate multi-node scheduling.
- There is **no way to reduce the control plane cost** — this is the one line item you can't optimize away, only minimize the duration of.
- **Set a calendar reminder or timer when you deploy this.** Genuinely — it's easy to leave an EKS cluster running overnight by accident and wake up to a real charge. This is worth mentioning as a lesson learned if it ever comes up in an interview.

## For your CV / interview talking point

*"I was deliberate about EKS control plane costs being fixed regardless of usage, so I used SPOT capacity for worker nodes and destroyed the cluster immediately after validating and screenshotting the deployment, rather than leaving it running."* That's a real cost-awareness signal, and shows you understand EKS's pricing model isn't the same as ECS's.
