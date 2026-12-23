locals {
    tags = {
        project = var.project
        ManagedBy = "terraform"
        Region    = var.aws_region 
    } 
}

module "vpc" {
    source = "./modules/vpc"
    project = var.project
    cluster_name = var.cluster_name
    azs = var.azs
    tags = local.tags
}

module "iam" {
    source = "./modules/iam"
    project = var.project
    cluster_name = var.cluster_name
    tags = local.tags
}

module "ecr" {
    source = "./modules/ecr"
    project = var.project
    cluster_name = var.cluster_name
    tags = local.tags
}

module "eks" {
    source = "./modules/eks"
    project = var.project
    cluster_name = var.cluster_name
    cluster_version = var.cluster_version
    cluster_role_arn = module.iam.cluster_role_arn
    node_role_arn = module.iam.node_role_arn
    subnet_ids = concat(module.vpc.private_subnet_ids, module.vpc.public_subnet_ids)
    node_subnet_ids = module.vpc.private_subnet_ids
    node_instance_type = var.node_instance_type
    desired_nodes = var.desired_nodes
    min_nodes = var.min_nodes
    max_nodes = var.max_nodes
    azs = var.azs
    tags = local.tags
}

module "alb" {
    source = "./modules/alb"
    project = var.project
    cluster_name = var.cluster_name
    vpc_id = module.vpc.vpc_id
    subnet_ids = module.vpc.public_subnet_ids
    tags = local.tags
}