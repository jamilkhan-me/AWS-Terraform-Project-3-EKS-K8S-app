output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "ecr_repository_url" {
  description = "Push your app image here before deploying to the cluster"
  value       = module.ecr.repository_url
}

output "configure_kubectl" {
  description = "Run this command to point kubectl at your new cluster"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}
