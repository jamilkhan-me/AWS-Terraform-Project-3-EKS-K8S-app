module "vpc" {
  source = "../../modules/vpc"

  project_name          = var.project_name
  cluster_name          = var.cluster_name
  azs                    = var.azs
  vpc_cidr               = "10.3.0.0/16"
  public_subnet_cidrs   = ["10.3.0.0/24", "10.3.1.0/24"]
  private_subnet_cidrs  = ["10.3.10.0/24", "10.3.11.0/24"]
}

module "ecr" {
  source = "../../modules/ecr"

  project_name = var.project_name
}

module "eks" {
  source = "../../modules/eks"

  project_name         = var.project_name
  cluster_name         = var.cluster_name
  vpc_id               = module.vpc.vpc_id
  private_subnet_ids   = module.vpc.private_subnet_ids
  public_subnet_ids    = module.vpc.public_subnet_ids

  # kept small and on SPOT to keep this affordable as a demo project
  node_instance_types = ["t3.medium"]
  node_desired_size   = 2
  node_min_size       = 1
  node_max_size       = 3
  node_capacity_type  = "SPOT"
}
