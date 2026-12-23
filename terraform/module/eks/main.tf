resource "aws_eks_cluster" "main" {
    name     = var.cluster_name
    role_arn = aws_iam_role.eks_cluster.arn

    vpc_config {
        subnet_ids = var.subnet_ids
        endpoint_private_access = true
        endpoint_public_access  = true
    }

    tags = var.tags
}

resource "aws_eks_node_group" "main" {
    cluster_name    = aws_eks_cluster.main.name
    node_group_name = "${var.project}-node-group"
    node_role_arn   = var.node_role_arn
    subnet_ids      = var.node_subnet_ids

    scaling_config {
        desired_size = var.desired_nodes
        max_size     = var.max_nodes
        min_size     = var.min_nodes
    }

    instance_types = [var.node_instance_type]
    capacity_type = "SPOT"

    update_config {
        max_unavailable = 1
    }

    tags = var.tags

    depends_on = [
        aws_eks_cluster.main
    ]
}

data "tls_certificate" "eks" {
    url = aws_eks_cluster.main.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "eks" {
    client_id_list  = ["sts.amazonaws.com"]
    thumbprint_list = [data.tls_certificate.eks.certificates[0].sha1_fingerprint]
    url             = aws_eks_cluster.main.identity[0].oidc[0].issuer

    tags = var.tags
}