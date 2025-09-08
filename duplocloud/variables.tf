variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}


variable "infrastructure_name" {
  description = "Name of the infrastructure"
  type        = string
  default     = "nonprod"
}


variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "tenant_name" {
  description = "Name of the Duplo tenant"
  type        = string
  default     = "darren"
}
