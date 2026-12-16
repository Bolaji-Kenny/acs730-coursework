terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    region       = "us-east-1"
    key          = "final-project/prod/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = "us-east-1"
}

module "frontend" {
  source      = "../../modules/frontend"
  environment = "prod"
}

output "instance_id" {
  value = module.frontend.instance_id
}

output "private_ip" {
  value = module.frontend.private_ip
}

output "alarm_name" {
  value = module.frontend.alarm_name
}
