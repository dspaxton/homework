
provider "duplocloud" {
  // duplo_host = "https://xxx.duplocloud.net"  # you can also set the duplo_host env var
  // duplo_token = ".."                         # please *ONLY* specify using a duplo_token env var (avoid checking secrets into git)
}





resource "duplocloud_infrastructure" "infra" {
  infra_name        = "${var.infrastructure_name}"
  cloud             = 0             # 0-AWS, 1- Oracle, 2- Azure, 3-Google; Defaults to 0
  region            = "${var.region}"
  enable_k8_cluster = true
  address_prefix    = "${var.vpc_cidr}"
  azcount           = 3
  subnet_cidr       = 24
}


resource "duplocloud_infrastructure_setting" "settings" {
  infra_name = duplocloud_infrastructure.infra.infra_name

  setting {
    key   = "EksEndpointVisibility"
    value = "public"
  }
}


resource "duplocloud_tenant" "tenant" {
  account_name = "${var.tenant_name}"
  plan_id = duplocloud_infrastructure.infra.infra_name
  allow_deletion = true
}


data "duplocloud_native_host_image" "image" {
  tenant_id     = duplocloud_tenant.tenant.tenant_id
  is_kubernetes = true # for EKS agent
}

resource "duplocloud_aws_host" "host" {
  tenant_id     = duplocloud_tenant.tenant.tenant_id
  friendly_name = "host01"

  image_id       = data.duplocloud_native_host_image.image.image_id # get the image id from the data source
  capacity       = "t3.medium"
  agent_platform = 7 # Duplo EKS agent
  user_account   = duplocloud_tenant.tenant.account_name
  keypair_type   = "1"

  metadata {
    key   = "OsDiskSize" # <== This is the size of the OS disk in GB
    value = "20"
  }

  # Create a host with instance metadata v2 only
  metadata {
    key   = "MetadataServiceOption"
    value = "enabled_v2_only"
  }
  base64_user_data = base64encode(file("${path.module}/userdata.sh"))
    
  
}




# Deploy NGINX using Duplo's native container agent, and configure a load balancer.
resource "duplocloud_duplo_service" "myservice" {
  tenant_id = duplocloud_tenant.tenant.tenant_id

  name           = "myservice"
  agent_platform = 7 # Duplo native container agent
  docker_image   = "numanoids/london:video"
  replicas       = 1
}
resource "duplocloud_duplo_service_lbconfigs" "myservice" {
  tenant_id                   = duplocloud_duplo_service.myservice.tenant_id
  replication_controller_name = duplocloud_duplo_service.myservice.name

  lbconfigs {
    external_port            = 80
    health_check_url         = "/"
    is_native                = false
    lb_type                  = 0 # Classic Load balancer
    port                     = "80"
    protocol                 = "HTTP"
  }
}
