variable "project" {
  description = "Project name used for naming resources"
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
}

variable "cluster_role_arn" {
  description = "IAM role ARN for the EKS control plane"
  type        = string
}

variable "node_role_arn" {
  description = "IAM role ARN for the EC2 worker nodes"
  type        = string
}

variable "subnet_ids" {
  description = "All subnets (public + private) for the EKS control plane ENIs"
  type        = list(string)
}

variable "node_subnet_ids" {
  description = "Private subnets where EC2 nodes will be launched"
  type        = list(string)
}

variable "node_instance_type" {
  description = "EC2 instance type for worker nodes"
  type        = string
}

variable "desired_nodes" {
  description = "Desired number of worker nodes"
  type        = number
}

variable "min_nodes" {
  description = "Minimum number of worker nodes"
  type        = number
}

variable "max_nodes" {
  description = "Maximum number of worker nodes"
  type        = number
}

variable "tags" {
  description = "Common tags applied to all resources"
  type        = map(string)
}