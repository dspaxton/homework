

provider "aws" {
  region = var.region
}





resource "random_string" "suffix" {
  length  = 8
  special = false
}

locals {
    cluster_name = "${var.cluster_name}-${random_string.suffix.result}"
}

data "aws_availability_zones" "available" {
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

module "vpc" {
  source = "terraform-aws-modules/vpc/aws"

  name = "${local.cluster_name}-vpc"
  cidr = var.vpc_cidr

  azs             = slice(data.aws_availability_zones.available.names, 0, 3)
  private_subnets = var.private_subnets
  public_subnets  = var.public_subnets

  enable_nat_gateway   = true
  single_nat_gateway   = true
  enable_dns_hostnames = true
  enable_dns_support   = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }
}



data "aws_ssm_parameter" "eks_ami_release_version" {
  name = "/aws/service/eks/optimized-ami/${var.kubernetes_version}/amazon-linux-2023/x86_64/standard/recommended/image_id"
}






module "eks" {
  source = "terraform-aws-modules/eks/aws"

  name               = local.cluster_name
  kubernetes_version = var.kubernetes_version

  vpc_id                   = module.vpc.vpc_id
  subnet_ids               = module.vpc.private_subnets
  endpoint_public_access   = true
  enable_cluster_creator_admin_permissions = true




  # Essential EKS addons - required for proper cluster functioning
  addons = {
    vpc-cni = {
      most_recent               = true
      resolve_conflicts_on_update = "OVERWRITE"
      before_compute            = true
    }
    kube-proxy = {
      most_recent               = true
      resolve_conflicts_on_update = "OVERWRITE"
    }
    coredns = {
      most_recent               = true
      resolve_conflicts_on_update = "OVERWRITE"
    }
  }

  eks_managed_node_groups = {
    main = {
      name = "main-node-group"

      instance_types = var.node_instance_types
      
      min_size     = var.node_group_min_size
      max_size     = var.node_group_max_size
      desired_size = var.node_group_desired_size

      disk_size = var.node_disk_size
      
      user_data_template_path = "${path.module}/eks-userdata.tpl"
      iam_role_additional_policies = {
        AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
      }
  }


    }


}
