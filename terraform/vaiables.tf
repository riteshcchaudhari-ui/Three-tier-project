variable "aws_region" {
  description = "AWS region (Mumbai)"
  default     = "ap-south-1"
}

variable "azs" {
  description = "Availability zones in ap-south-1"
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b"]
}

variable "project" {
  default = "three-tier-project"
}

variable "cluster_name" {
  default = "mern-eks"
}

variable "cluster_version" {
  default = "1.29"
}

variable "node_instance_type" {
  default = "t3.medium"
}

variable "desired_nodes" {
  default = 2
}

variable "min_nodes" {
  default = 2
}

variable "max_nodes" {
  default = 2
}