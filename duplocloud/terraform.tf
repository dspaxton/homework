terraform {
 required_providers {
    duplocloud = {
      version = "0.11.24" 
      source  = "registry.terraform.io/duplocloud/duplocloud"
    }
    aws = {
      version = ">= 6.0"
    }
    kubernetes = {
      version = ">= 2.38"
    }
  }
}
