mock_provider "aws" {
  override_during = plan

  mock_resource "aws_vpc" {
    defaults = {
      id       = "vpc-0123456789abcdef0"
      arn      = "arn:aws:ec2:ap-northeast-2:123456789012:vpc/vpc-0123456789abcdef0"
      region   = "ap-northeast-2"
      owner_id = "123456789012"
    }
  }

  mock_resource "aws_security_group" {
    defaults = {
      id = "sg-0123456789abcdef0"
    }
  }

  mock_resource "aws_vpclattice_service_network_vpc_association" {
    defaults = {
      created_by = "123456789012"
    }
  }
}

mock_provider "telemetry" {}

variables {
  name           = "example"
  region         = "ap-northeast-2"
  ipv4_cidrs     = [{ cidr = "10.0.0.0/16" }]
  telemetry      = { enabled = false }
  resource_group = { enabled = false }
}

run "disabled_by_default" {
  command = plan

  assert {
    condition = (
      length(aws_vpclattice_service_network_vpc_association.this) == 0 &&
      length(module.service_network_security_group) == 0 &&
      output.service_network_association == null
    )
    error_message = "Existing VPC configurations must not create a service network association or its security group."
  }
}

run "dedicated_and_additional_security_groups" {
  command = plan

  variables {
    service_network_association = {
      service_network = "arn:aws:vpc-lattice:ap-northeast-2:999999999999:servicenetwork/sn-0123456789abcdef0"
      default_security_group = {
        ingress_rules = [{ protocol = "-1", ipv4_cidrs = ["10.0.0.0/16"] }]
      }
      security_groups = ["sg-11111111111111111"]
      tags            = { purpose = "imported" }
    }
  }

  assert {
    condition = (
      aws_vpclattice_service_network_vpc_association.this[0].vpc_identifier == "vpc-0123456789abcdef0" &&
      aws_vpclattice_service_network_vpc_association.this[0].region == "ap-northeast-2" &&
      aws_vpclattice_service_network_vpc_association.this[0].service_network_identifier == var.service_network_association.service_network &&
      toset(output.service_network_association.security_groups) == toset(["sg-0123456789abcdef0", "sg-11111111111111111"])
    )
    error_message = "The association must use this VPC and region, preserve a cross-account ARN, and attach both managed and supplied groups."
  }

  assert {
    condition = (
      module.service_network_security_group[0].vpc_id == "vpc-0123456789abcdef0" &&
      output.service_network_association.default_security_group == "sg-0123456789abcdef0" &&
      length(module.service_network_security_group[0].ingress_rules) == 1 &&
      alltrue([for rule in values(module.service_network_security_group[0].ingress_rules) : rule.protocol == "-1" && rule.from_port == null && rule.to_port == null]) &&
      aws_vpclattice_service_network_vpc_association.this[0].tags["purpose"] == "imported"
    )
    error_message = "The dedicated group must belong to this VPC and support all-protocol rules without ports. Association tags must be propagated."
  }
}

run "default_security_group_rules" {
  command = plan

  variables {
    service_network_association = { service_network = "sn-0123456789abcdef0" }
  }

  assert {
    condition = (
      length(module.service_network_security_group) == 1 &&
      length(module.service_network_security_group[0].ingress_rules) == 0 &&
      output.service_network_association.created_by == "123456789012" &&
      !output.service_network_association.private_dns.enabled &&
      output.service_network_association.private_dns.preference == null &&
      output.service_network_association.private_dns.specified_domains == null &&
      !aws_vpclattice_service_network_vpc_association.this[0].private_dns_enabled &&
      length(aws_vpclattice_service_network_vpc_association.this[0].dns_options) == 0
    )
    error_message = "The default dedicated security group must not allow inbound traffic, and private DNS must be disabled."
  }
}

run "external_security_groups_only" {
  command = plan

  variables {
    service_network_association = {
      service_network        = "sn-0123456789abcdef0"
      default_security_group = { enabled = false }
      security_groups        = ["sg-11111111111111111"]
      private_dns            = { enabled = true }
    }
  }

  assert {
    condition = (
      length(module.service_network_security_group) == 0 &&
      output.service_network_association.default_security_group == null &&
      toset(output.service_network_association.security_groups) == toset(["sg-11111111111111111"]) &&
      aws_vpclattice_service_network_vpc_association.this[0].private_dns_enabled &&
      aws_vpclattice_service_network_vpc_association.this[0].dns_options[0].private_dns_preference == "ALL_DOMAINS"
    )
    error_message = "External groups must work without a dedicated group, and enabling private DNS alone must select all domains."
  }
}

run "specified_private_domains" {
  command = plan

  variables {
    service_network_association = {
      service_network = "arn:aws-cn:vpc-lattice:cn-north-1:123456789012:servicenetwork/sn-0123456789abcdef0"
      default_security_group = {
        name        = "custom-service-network"
        description = "Client access"
        ingress_rules = [{
          id              = "https"
          protocol        = "tcp"
          from_port       = 443
          to_port         = 443
          security_groups = ["sg-11111111111111111"]
        }]
      }
      private_dns = {
        enabled           = true
        preference        = "SPECIFIED_DOMAINS_ONLY"
        specified_domains = ["*.example.com"]
      }
    }
  }

  assert {
    condition = (
      module.service_network_security_group[0].name == "custom-service-network" &&
      module.service_network_security_group[0].description == "Client access" &&
      module.service_network_security_group[0].ingress_rules["https/security-group/0"].from_port == 443 &&
      module.service_network_security_group[0].ingress_rules["https/security-group/0"].to_port == 443 &&
      output.service_network_association.private_dns.enabled &&
      output.service_network_association.private_dns.preference == "SPECIFIED_DOMAINS_ONLY" &&
      toset(output.service_network_association.private_dns.specified_domains) == toset(["*.example.com"]) &&
      aws_vpclattice_service_network_vpc_association.this[0].dns_options[0].private_dns_preference == "SPECIFIED_DOMAINS_ONLY" &&
      toset(aws_vpclattice_service_network_vpc_association.this[0].dns_options[0].private_dns_specified_domains) == toset(["*.example.com"])
    )
    error_message = "Custom group settings, source security group rules, TCP ports, and specified private domains must be preserved."
  }
}

run "no_security_groups" {
  command = plan

  variables {
    service_network_association = {
      service_network        = "sn-0123456789abcdef0"
      default_security_group = { enabled = false }
    }
  }

  assert {
    condition     = length(output.service_network_association.security_groups) == 0
    error_message = "Creating an association without security groups must remain supported."
  }
}

run "reject_invalid_service_network_arn" {
  command = plan

  variables {
    service_network_association = { service_network = "arn:aws:vpc-lattice:ap-northeast-2:123456789012:service/svc-0123456789abcdef0" }
  }

  expect_failures = [var.service_network_association]
}

run "reject_malformed_identifier" {
  command = plan

  variables {
    service_network_association = { service_network = "not-an-arn" }
  }

  expect_failures = [var.service_network_association]
}

run "reject_too_many_security_groups" {
  command = plan

  variables {
    service_network_association = {
      service_network = "sn-0123456789abcdef0"
      security_groups = [for i in range(5) : format("sg-%017d", i)]
    }
  }

  expect_failures = [var.service_network_association]
}

run "reject_invalid_dns_preference" {
  command = plan

  variables {
    service_network_association = {
      service_network = "sn-0123456789abcdef0"
      private_dns     = { enabled = true, preference = "INVALID" }
    }
  }

  expect_failures = [var.service_network_association]
}

run "reject_missing_specified_domains" {
  command = plan

  variables {
    service_network_association = {
      service_network = "sn-0123456789abcdef0"
      private_dns     = { enabled = true, preference = "SPECIFIED_DOMAINS_ONLY" }
    }
  }

  expect_failures = [var.service_network_association]
}

run "reject_domains_for_all_domains" {
  command = plan

  variables {
    service_network_association = {
      service_network = "sn-0123456789abcdef0"
      private_dns     = { enabled = true, specified_domains = ["example.com"] }
    }
  }

  expect_failures = [var.service_network_association]
}
