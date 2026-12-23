variable "project" {
  description = "Project name used for naming the IAM role"
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name (used only for reference/documentation)"
  type        = string
}

variable "oidc_issuer_url" {
  description = "OIDC issuer URL of the EKS cluster (https://oidc.eks...)"
  type        = string
}

variable "oidc_provider_arn" {
  description = "ARN of the IAM OIDC provider for the cluster"
  type        = string
}

variable "tags" {
  description = "Common tags applied to all resources"
  type        = map(string)
}