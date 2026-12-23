variable "project" {
    description = "Project name"
    type        = string
}

variable "tags" {
    description = "Tags to apply to resources"
    type        = map(string)
}