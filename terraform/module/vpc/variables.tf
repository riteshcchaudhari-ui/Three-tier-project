variable "project" { 
    type = string 
}

variable "cluster_name" { 
    type = string 
}

variable "azs" { 
    type = list(string) 
}

variable "tags" { 
    type = map(string) 
}
