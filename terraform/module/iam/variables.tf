variable "project" {
  description = "Project name"
  type        = string
}

variable "cluster_name" {
  description = "Cluster name"
  type        = string
}

variable "tags" {
  description = "Tags for resources"
  type        = map(string)
}