# Infrastructure as Code Projects - Developer Guide

This guide explains how to use the infrastructure projects in this repository to deploy AWS resources. It's designed for developers new to AWS, Infrastructure as Code, and DevOps concepts.

## Table of Contents
- [Core Concepts](#core-concepts)
- [AWS Services Used in This Project](#aws-services-used-in-this-project)
- [Project Overview](#project-overview)
- [Implementation Guide](#implementation-guide)
- [Troubleshooting](#troubleshooting)

## Core Concepts

### What is Cloud Infrastructure?

Cloud infrastructure is a virtual representation of traditional datacenter capabilities, the key difference being that you define it via calls to APIs and those calls can result in the creation/modification/deletion of resources such as: 

- **Compute power** (like CPU and memory)
- **Network connectivity** (how components talk to each other)
- **Storage** (where data lives)
- **Security** (who can access what)


### What is Kubernetes?

Kubernetes is an orchestration platform to help manage containers at scale, it is a declarative system where the desired state is constantly compared with the actual state and adjustments are made to bring them into alignment. This includes: 

- **Scheduling** where applications/containers run (which servers)
- **Monitoring** application health and restarting failed ones
- **Scaling** applications up or down based on demand
- **Managing** networking between application components
- **Handling** rolling updates without downtime

### What is Infrastructure as Code?

**Infrastructure as Code (IaC)** is the practice of managing cloud resources through code files instead of clicking through web interfaces. Think of it like a recipe where the steps are well defined. 

#### Benefits of IaC:
- **Reproducible**: Same setup every time
- **Version controlled**: Track changes like regular code
- **Collaborative**: Multiple people can work on infrastructure
- **Automated**: Reduces human errors
- **Cost effective**: Easy to create/destroy environments
- **Documented**: The code itself documents your infrastructure

## AWS Services Used in This Project

These are the specific AWS services that our infrastructure projects create and manage:

### Core Networking Services

**VPC (Virtual Private Cloud)**
- **What**: Isolated network environment in AWS for your resources
- **In both projects**: Creates a private network with CIDR block 10.0.0.0/16 (customisable)
- **Why needed**: Provides network isolation and security for your EKS cluster

**Subnets**
- **What**: Network subdivisions within your VPC across multiple Availability Zones
- **In both projects**: 
  - **Private Subnets**: for EKS worker nodes
  - **Public Subnets**: for internet facing load balancers
- **Why needed**: Separates internal cluster resources from internet-facing components

**Internet Gateway**
- **What**: Enables internet connectivity for public subnets
- **In both projects**: Allows load balancers in public subnets to receive traffic from the internet
- **Why needed**: Required for external access to your applications

**NAT Gateway**
- **What**: Provides outbound internet access for private subnet resources
- **In both projects**: Allows worker nodes to download container images and updates
- **Why needed**: EKS nodes need internet access for pulling images and updates

### Container Orchestration Services

**EKS (Elastic Kubernetes Service)**
- **What**: Managed Kubernetes control plane service
- **In both projects**: Runs Kubernetes controller nodes
- **What AWS manages**: API server, etcd, scheduler, controller manager
- **What you manage**: Worker nodes, applications, and cluster configuration

**EKS Add-ons**
- **vpc-cni**: Container Network Interface plugin for pod networking
- **coredns**: DNS service for service discovery within the cluster
- **kube-proxy**: Network proxy for service load balancing

### Compute Services

**EC2 Instances (EKS Worker Nodes)**
- **What**: Virtual machines that run your containerized applications
- **In both projects**: t3.medium instances (2 vCPU, 4GB RAM) with 20GB storage
- **Configuration**: Custom user data scripts for cluster joining and setup

**EKS Managed Node Groups**
- **What**: AWS-managed groups of EC2 instances optimized for EKS
- **In this project**: Handles node provisioning, patching, and lifecycle management
- **Benefits**: Automated updates, health monitoring, and integration with cluster autoscaler

**Load Balancing Services**
- **What**: Load balancers for distribution of load between targets
- **In both projects**: Automatically created by Kubernetes LoadBalancer service
- **Purpose**: Distributes incoming traffic to your web application pods

### Security and Access Management

**IAM Roles and Policies**
- **EKS Cluster Service Role**: Allows EKS to manage resources on your behalf
- **EKS Node Group Role**: Allows worker nodes to join cluster and pull images
- **In enative-aws-terraform project**: Automatically created by the terraform-aws-modules/eks module
- **In DuploCloud project**: Automatically created by the tenant creation resource
- **Permissions**: Minimal required permissions following least privilege principle

**Security Groups**
- **What**: Virtual firewalls controlling network access
- **In both projects**: 
  - EKS cluster security group (for control plane communication)
  - Node security group (for worker node traffic)
  - Additional rules for pod-to-pod communication

### Storage Services

**EBS (Elastic Block Store)**
- **What**: Persistent block storage for EC2 instances
- **In both projects**: 20GB gp3 volumes attached to each worker node
- **Purpose**: Operating system and container runtime storage



## Project Overview

Now that we understand the concepts, let's understand what we are trying to deliver with these projects and look at our two implementation approaches:

### Overall requirements

- Deploy a Kubernetes cluster on AWS
- Customise node configuration to install additional monitoring packages and disable remote access
- Host a simple web application accessible from the internet
- Use Infrastructure as Code (IaC) for repeatable deployments
- Keep the solution cost-effective and easy to understand


### Two Approaches


#### 1. EKS Terraform Project (Pure AWS)
- **Philosophy**: Full control over every AWS resource
- **Approach**: Use Terraform to define AWS resources directly
- **Best for**: Teams that want maximum flexibility and AWS expertise
- **Learning curve**: Steeper - requires understanding AWS services deeply

#### 2. DuploCloud Project (Managed Platform)
- **Philosophy**: Abstract AWS complexity behind a simpler interface
- **Approach**: Use DuploCloud's platform to manage AWS resources (but still allowing direct access to AWS if required)
- **Best for**: Teams that want to focus on applications, not infrastructure
- **Learning curve**: Gentler - abstracts many AWS details


### Comparison Summary

| Aspect | EKS Terraform | DuploCloud |
|--------|---------------|------------|
| **Control Level** | Complete control over all AWS resources | Managed abstractions with sensible defaults |
| **AWS Knowledge Required** | Deep understanding needed | Basic understanding sufficient |
| **Configuration Complexity** | ~100 lines of Terraform | ~80 lines with platform abstractions |
| **Operational Overhead** | You manage everything | Platform manages many operations |
| **Customization** | Unlimited - any AWS service | Well-defined patterns and standards |
| **Learning Investment** | High upfront, maximum long-term flexibility | Low upfront, faster time to value |

## Implementation Guide

### Prerequisites

Before implementing either approach:

#### 1. AWS Account Setup
- AWS account with appropriate permissions
- AWS CLI installed and configured (https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- AWS credentials configured (access key + secret key or SSO)

#### 2. Tools Installation and Prep, which assumes Homebrew is installed on Mac
```bash
# Install Terraform (macOS)
brew install terraform or https://developer.hashicorp.com/terraform/install

# Install kubectl (macOS)
brew install kubectl or https://kubernetes.io/docs/tasks/tools/

# Verify installations
terraform --version
aws --version
kubectl version --client

# Download this code
git clone https://github.com/dspaxton/homework
cd homework
```


### EKS Native AWS Terraform Implementation

#### What Gets Created
- **VPC**: Isolated network with public/private subnets across 3 AZs
- **EKS Cluster**: Managed Kubernetes control plane
- **Worker Nodes**: EC2 instances with custom first-boot scripts
- **Essential Add-ons**: VPC-CNI, CoreDNS, kube-proxy
- **Kubernetes Workloads**: Sample applications with load balancers

#### Directory Structure
```
native-aws-terraform/
├── main.tf           # Core infrastructure (VPC, EKS, nodes)
├── variables.tf      # Configurable parameters  
├── outputs.tf        # Values returned after deployment
├── k8s.tf           # Kubernetes workload definitions
├── terraform.tf     # Provider version requirements
└── eks-userdata.tpl # Template for worker node configuration
```

#### Key Variables
| Variable | Description | Default |
|----------|-------------|---------|
| `region` | AWS region | `us-east-1` |
| `cluster_name` | Cluster name prefix | `eks-cluster` |
| `kubernetes_version` | K8s version | `1.33` |
| `vpc_cidr` | VPC network range | `10.0.0.0/16` |
| `node_instance_types` | Worker node size | `["t3.medium"]` |
| `node_group_desired_size` | Number of workers | `2` |

#### Deployment Steps

1. **Download this repository**:
   Change to the native AWS terraform directory
   ```bash
   cd native-aws-terraform
   ```


2. **Authenticate to AWS**:

   Configure your AWS credentials (we're presuming you have these already or can get them)
   ```bash
   aws configure
   # Enter your AWS Access Key ID, Secret Access Key, region, and output format
   ```

3. **Navigate and initialize**:
   ```bash
   cd native-aws-terraform
   terraform init
   ```

4. **Adjust Variables**
   Modify `variables.tf` to suit your needs (e.g., region, cluster name, node sizes).



5. **Review plan**:
   ```bash
   terraform plan # This will output what resources will be created during the apply phase.
   ```

6. **Deploy**:
   ```bash
   terraform apply # Type yes when prompted to confirm or run with -auto-approve
   ```

7. **Configure kubectl**:
   ```bash
   aws eks update-kubeconfig --region us-east-1 --name $(terraform output -raw cluster_name)
   ```

8. **Verify**:
   ```bash
   kubectl get nodes
   kubectl get pods -n web-app
   kubectl get services -n web-app
   ```

   You should be able to open the web address provided by the services lookup and get a response from the containers. 

9. **Cleanup**
   ```bash
   # Always clean up when finished
   terraform destroy # Type yes when prompted to confirm or run with -auto-approve
   ```

### DuploCloud Implementation

#### What Gets Created
- **Infrastructure**: VPC and EKS via DuploCloud platform
- **Tenant**: Isolated environment for applications
- **Worker Host**: EC2 instance with container runtime
- **Sample Application**: Web service with load balancer

#### Directory Structure
```
duplocloud/
├── main.tf       # Complete infrastructure definition
├── variables.tf  # Configuration parameters
└── userdata.sh   # Host initialization script
```

#### Key Variables
| Variable | Description | Default |
|----------|-------------|---------|
| `region` | AWS region | `us-east-1` |
| `infrastructure_name` | Infrastructure name | `nonprod` |
| `vpc_cidr` | VPC network range | `10.0.0.0/16` |
| `tenant_name` | Tenant name | `sales` |

#### Deployment Steps
1. **Change to the DuploCloud directory holding the templates**
   ```bash
   cd ../duplocloud #If still in the native-aws-terraform directory
   ```

1. **Set credentials. Obtain the token by logging into the web portal and going to your profile**:
   ```bash
   export DUPLO_HOST="https://your-account.duplocloud.net"
   export DUPLO_TOKEN="your-api-token"
   ```

2. **Adjust Variables**
   Modify `variables.tf` to suit your needs (e.g., region, infrastructure_name, tenant).



3. **Deploy**:
   ```bash
   cd duplocloud
   terraform init
   terraform plan #  This will output what resources will be created during the apply phase.
   terraform apply # Type yes when prompted to confirm or run with -auto-approve
   ```
4. **Verification**

Log back into DuploCloud and navigate to the Kubernetes->Services section of your tenant and you should see your service listed, click on the service name, then on the right hand side of the page, you will see a DNS name that you can open in a browser and get a response from the containers. 

5. **Cleanup**
   ```bash
   # Always clean up when finished
   terraform destroy # Type yes when prompted to confirm or run with -auto-approve
   ```

## Troubleshooting

### AWS Authentication Issues
```bash
# Verify AWS credentials
aws sts get-caller-identity

# If using SSO, ensure you're logged in
aws sso login
```

### Terraform Issues
```bash
# If deployment fails partway through
terraform refresh
terraform plan
terraform apply

# Check state
terraform state list
```

### Kubernetes Access when using native-aws-terraform
```bash
# Update kubeconfig after deployment
aws eks update-kubeconfig --region <region> --name <cluster-name>

# Test connection
kubectl cluster-info
kubectl get nodes
```

Or if using DuploCloud, you can get a kubectl prompt within the web portal to run similar commands to check on the status of the resources. Navigate to the service page and click on the KubeCtl menu, then KubeCtl shell and a new tab will open with the shell where you can interact with the resources. 

### Cleaning up 
```bash
# Always clean up when finished
terraform destroy
```

This guide doesn't cover the building of a pipeline that builds new versions of the container image however both projects allow for modification of the container image and then running the terraform commands again will result in the new image being rolled out to replace the existing image. 

Remember: Infrastructure as Code is a journey. Start simple, understand each component, then gradually add complexity as your expertise grows.
