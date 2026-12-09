variable "region" {
  description = "(Optional) The region in which to create the module resources. If not provided, the module resources will be created in the provider's configured region."
  type        = string
  default     = null
  nullable    = true
}

variable "name" {
  description = "(Required) Desired name for the VPC resources."
  type        = string
  nullable    = false
}

variable "ipv4_cidrs" {
  description = <<EOF
  (Required) A list of IPv4 CIDR blocks for the VPC. At least one CIDR must be defined. Each block of `ipv4_cidrs` as defined below.
    (Optional) `type` - Valid values are `MANUAL` and `IPAM_POOL`. Defaults to `MANUAL`.
    (Optional) `cidr` - The CIDR block for the VPC. CIDR block size must be between /16 and /28.
    (Optional) `ipam_pool` - The configuration to get an IPv4 CIDR from the IPAM pool to use for the VPC. Required if `type` is `IPAM_POOL`. `ipam_pool` as defined below.
      (Required) `id` - The ID of an IPv4 IPAM pool you want to use for allocating this VPC's CIDR.
      (Optional) `netmask_length` - The netmask length of the IPv4 CIDR you want to allocate to this VPC.
  EOF
  type = list(object({
    type = optional(string, "MANUAL")
    cidr = optional(string)
    ipam_pool = optional(object({
      id             = string
      netmask_length = optional(number)
    }))
  }))
  default  = []
  nullable = false

  validation {
    condition     = length(var.ipv4_cidrs) > 0
    error_message = "At least one IPv4 CIDR must be defined."
  }
  validation {
    condition = alltrue([
      for ipv4_cidr in var.ipv4_cidrs :
      contains(["MANUAL", "IPAM_POOL"], ipv4_cidr.type)
    ])
    error_message = "Valid values for `type` of each IPv4 CIDR are `MANUAL` and `IPAM_POOL`."
  }
}

variable "ipv6_cidrs" {
  description = <<EOF
  (Optional) A list of IPv6 CIDR blocks for the VPC. Each block of `ipv6_cidrs` as defined below.
    (Optional) `type` - Valid values are `AMAZON` and `IPAM_POOL`. Defaults to `AMAZON`.
    (Optional) `amazon` - The configuration to get the Amazon-provided IPv6 CIDR to use for the VPC. Only used if `type` is `AMAZON`. `amazon` as defined below.
      (Optional) `network_border_group` - The name of the network border group. This can be changed to restrict advertisement of public addresses to specific Network Border Groups such as LocalZones. Defaults to the region of the VPC.
    (Optional) `ipam_pool` - The configuration to get an IPv6 CIDR from the IPAM pool to use for the VPC. Required if `type` is `IPAM_POOL`. `ipam_pool` as defined below.
      (Required) `id` - The ID of an IPv6 IPAM pool you want to use for allocating this VPC's CIDR.
      (Optional) `cidr` - The CIDR block for the VPC. The CIDR can be explicitly set. Required if `netmask_length` is not set and the IPAM pool does not have `allocation_default_netmask` set.
      (Optional) `netmask_length` - The netmask length of the IPv6 CIDR you want to allocate to this VPC.
  EOF
  type = list(object({
    type = optional(string, "AMAZON")
    amazon = optional(object({
      network_border_group = optional(string)
    }), {})
    ipam_pool = optional(object({
      id             = string
      cidr           = optional(string)
      netmask_length = optional(number)
    }))
  }))
  default  = []
  nullable = false

  validation {
    condition = alltrue([
      for ipv6_cidr in var.ipv6_cidrs :
      contains(["AMAZON", "IPAM_POOL"], ipv6_cidr.type)
    ])
    error_message = "Valid values for `type` of each IPv6 CIDR are `AMAZON` and `IPAM_POOL`."
  }
}

variable "tenancy" {
  description = <<EOF
  (Optional) A tenancy option for instances launched into the VPC. Valid values are `DEFAULT` and `DEDICATED`. Defaults to `DEFAULT`.
    `DEFAULT` - Ensure that EC2 instances launched in this VPC use the EC2 instance tenancy attribute specified when the EC2 instance is launched
    `DEDICATED` - Ensure that EC2 instances launched in this VPC are run on dedicated tenancy instances regardless of the tenancy attribute specified at launch. This has a dedicated per region fee of $2 per hour, plus an hourly per instance usage fee.
  EOF
  type        = string
  default     = "DEFAULT"
  nullable    = false

  validation {
    condition     = contains(["DEFAULT", "DEDICATED"], var.tenancy)
    error_message = "Valid values for `tenancy` are `DEFAULT` and `DEDICATED`."
  }
}

variable "network_address_usage_metrics_enabled" {
  description = "(Optional) Whether NAU (Network Address Usage) metrics are enabled for the VPC. Defaults to `false`."
  type        = bool
  default     = false
  nullable    = false
}

variable "dns_hostnames_enabled" {
  description = "(Optional) Whether instances launched in the VPC receive public DNS hostnames that correspond to their public IP addresses. Defaults to `true`."
  type        = bool
  default     = true
  nullable    = false
}

variable "route53_resolver" {
  description = <<EOF
  (Optional) A configuration for Route53 Resolver in the VPC. `route53_resolver` as defined below.
    (Optional) `enabled` - Whether DNS resolution through the Route53 Resolver (the Amazon DNS server) is supported for the VPC. Defaults to `true`.
    (Optional) `private_hosted_zones` - A set of private Hosted Zone IDs to associate with the VPC.
    (Optional) `profile_association` - A configuration for Route53 Profile association with the VPC. `profile_association` as defined below.
      (Required) `name` - The name of the resource association with the Route53 profile.
      (Required) `profile` - The ID of the Route53 profile to associate with.
      (Optional) `tags` - A map of tags to add to the Route53 Profile association resource.
    (Optional) `query_logging_configs` - A set of Route53 Resolver query logging configuration IDs to associate with the VPC. Used to log DNS queries that originate in the VPC. Each configuration can be owned by the current account or shared from another AWS account via RAM (Resource Access Manager).
    (Optional) `resolver_rules` - A list of Route53 Resolver rules to associate with the VPC. Used to forward DNS queries for the specified domain names to target DNS servers, or to use the Route53 Resolver default behavior for them. Each rule can be owned by the current account or shared from another AWS account via RAM (Resource Access Manager). Each value of `resolver_rules` as defined below.
      (Required) `id` - The ID of the Resolver rule.
      (Optional) `name` - A name that lets you identify the association, to manage and use it.
    (Optional) `autodefined_reverse_dns_resolution_enabled` - Whether to enable the autodefined reverse DNS resolution for the VPC. Defaults to `true`.
    (Optional) `dnssec_validation` - The configuration for DNSSEC validation in the VPC. `dnssec_validation` as defined below.
      (Optional) `enabled` - Whether to use DNSSEC validation to check DNSSEC cryptographic signatures to ensure that a DNS response was not tampered with. Defaults to `false`.
    (Optional) `firewall` - The configuration for Route53 Resolver Firewall in the VPC. `firewall` as defined below.
      (Optional) `fail_open_enabled` - Determines how Route 53 Resolver handles queries during failures, for example when all traffic that is sent to DNS Firewall fails to receive a reply. By default, fail open is disabled, which means the failure mode is closed. This approach favors security over availability. DNS Firewall blocks queries that it is unable to evaluate properly. If you enable this option, the failure mode is open. This approach favors availability over security. DNS Firewall allows queries to proceed if it is unable to properly evaluate them.
      (Optional) `rule_groups` - A list of DNS Firewall rule groups to associate with the VPC. Each value of `rule_groups` as defined below.
        (Required) `id` - The ID of the firewall rule group.
        (Required) `priority` - The setting that determines the processing order of the rule group among the rule groups associated with the VPC. DNS Firewall filters VPC traffic starting from the rule group with the lowest numeric priority setting. Valid values are between `101` and `9899`.
        (Required) `name` - A name that lets you identify the association, to manage and use it.
        (Optional) `mutation_protection_enabled` - If enabled, this setting disallows modification or removal of the association, to help prevent against accidentally altering DNS firewall protections. Defaults to `false`.
  EOF
  type = object({
    enabled              = optional(bool, true)
    private_hosted_zones = optional(set(string), [])
    profile_association = optional(object({
      name    = string
      profile = string
      tags    = optional(map(string), {})
    }))
    query_logging_configs = optional(set(string), [])
    resolver_rules = optional(list(object({
      id   = string
      name = optional(string)
    })), [])
    autodefined_reverse_dns_resolution_enabled = optional(bool, true)
    dnssec_validation = optional(object({
      enabled = optional(bool, false)
    }), {})
    firewall = optional(object({
      fail_open_enabled = optional(bool, false)
      rule_groups = optional(list(object({
        id       = string
        priority = number
        name     = string

        mutation_protection_enabled = optional(bool, false)
      })), [])
    }), {})
  })
  default  = {}
  nullable = false
}

variable "service_network_association" {
  description = <<EOF
  (Optional) The VPC Lattice service network association for the VPC. The service network must be owned by the VPC account or shared with it through AWS RAM. Defaults to `null`, which disables the association and its security group. `service_network_association` as defined below.
    (Required) `service_network` - The ID or ARN of the service network. Use the ARN for cross-account associations.
    (Optional) `name` - The name tag of the association. Defaults to `{name}/service-network`.
    (Optional) `default_security_group` - The configuration of a dedicated security group for the association, separate from the VPC's default security group. `default_security_group` as defined below.
      (Optional) `enabled` - Whether to create and attach the dedicated security group. Defaults to `true`.
      (Optional) `name` - The name of the security group. Defaults to `{name}/service-network`.
      (Optional) `description` - The description of the security group. Defaults to `Managed by Terraform.`.
      (Optional) `ingress_rules` - A list of ingress rules allowing clients to access service network listener ports. Defaults to `[]`, which allows no inbound traffic through this security group. Each block of `ingress_rules` as defined below.
        (Optional) `id` - The ID of the ingress rule, used internally within Terraform. Defaults to `service-network-ingress-{index}`.
        (Optional) `description` - The description of the rule. Defaults to `Managed by Terraform.`.
        (Required) `protocol` - The protocol to match. Use `-1` for all protocols and ports; supplied port values are ignored for this protocol.
        (Optional) `from_port` - The start of the TCP/UDP port range, or an ICMP/ICMPv6 type. Required for TCP and UDP; omit for protocol `-1`.
        (Optional) `to_port` - The end of the TCP/UDP port range, or an ICMP/ICMPv6 code. Required for TCP and UDP; omit for protocol `-1`.
        (Optional) `ipv4_cidrs` - The IPv4 network ranges to allow, in CIDR notation.
        (Optional) `ipv6_cidrs` - The IPv6 network ranges to allow, in CIDR notation.
        (Optional) `prefix_lists` - The prefix list IDs to allow.
        (Optional) `security_groups` - The source security group IDs to allow.
        (Optional) `self` - Whether the security group itself is allowed as a source. Defaults to `false`.
    (Optional) `security_groups` - A set of additional security group IDs in this VPC to attach to the association. At most five security groups can be attached, including the dedicated security group. Once attached, removing all security groups requires recreating the association.
    (Optional) `private_dns` - The private DNS configuration for the association. `private_dns` as defined below.
      (Optional) `enabled` - Whether private DNS is enabled. Defaults to `false`.
      (Optional) `preference` - Which private domains to associate with the VPC. Valid values are `ALL_DOMAINS`, `VERIFIED_DOMAINS_ONLY`, `SPECIFIED_DOMAINS_ONLY`, `VERIFIED_DOMAINS_AND_SPECIFIED_DOMAINS`. Defaults to `ALL_DOMAINS`.
      (Optional) `specified_domains` - A set of private domains. Required for preferences containing `SPECIFIED_DOMAINS`; must be empty for other preferences. Defaults to `[]`.
    (Optional) `tags` - A map of tags to add to the association and its dedicated security group.
  EOF
  type = object({
    service_network = string
    name            = optional(string)
    default_security_group = optional(object({
      enabled     = optional(bool, true)
      name        = optional(string)
      description = optional(string, "Managed by Terraform.")
      ingress_rules = optional(list(object({
        id              = optional(string)
        description     = optional(string, "Managed by Terraform.")
        protocol        = string
        from_port       = optional(number)
        to_port         = optional(number)
        ipv4_cidrs      = optional(list(string), [])
        ipv6_cidrs      = optional(list(string), [])
        prefix_lists    = optional(list(string), [])
        security_groups = optional(list(string), [])
        self            = optional(bool, false)
      })), [])
    }), {})
    security_groups = optional(set(string), [])
    private_dns = optional(object({
      enabled           = optional(bool, false)
      preference        = optional(string, "ALL_DOMAINS")
      specified_domains = optional(set(string), [])
    }), {})
    tags = optional(map(string), {})
  })
  default  = null
  nullable = true

  validation {
    condition = var.service_network_association == null ? true : (
      can(regex("^sn-[0-9a-z]{17}$", var.service_network_association.service_network)) || try(
        provider::aws::arn_parse(var.service_network_association.service_network).service == "vpc-lattice" &&
        can(regex("^servicenetwork/sn-[0-9a-z]{17}$", provider::aws::arn_parse(var.service_network_association.service_network).resource)),
        false,
      )
    )
    error_message = "`service_network` must be a service network ID or ARN. Use the ARN for cross-account associations."
  }
  validation {
    condition = var.service_network_association == null ? true : (
      length(var.service_network_association.security_groups) + (var.service_network_association.default_security_group.enabled ? 1 : 0) <= 5
    )
    error_message = "At most five security groups can be attached, including the default security group when enabled."
  }
  validation {
    condition = var.service_network_association == null ? true : contains([
      "ALL_DOMAINS", "VERIFIED_DOMAINS_ONLY", "SPECIFIED_DOMAINS_ONLY", "VERIFIED_DOMAINS_AND_SPECIFIED_DOMAINS",
    ], var.service_network_association.private_dns.preference)
    error_message = "Valid values for `private_dns.preference` are `ALL_DOMAINS`, `VERIFIED_DOMAINS_ONLY`, `SPECIFIED_DOMAINS_ONLY`, `VERIFIED_DOMAINS_AND_SPECIFIED_DOMAINS`."
  }
  validation {
    condition = var.service_network_association == null ? true : (
      !var.service_network_association.private_dns.enabled ? true : (
        contains(["SPECIFIED_DOMAINS_ONLY", "VERIFIED_DOMAINS_AND_SPECIFIED_DOMAINS"], var.service_network_association.private_dns.preference)
        ? length(var.service_network_association.private_dns.specified_domains) > 0
        : length(var.service_network_association.private_dns.specified_domains) == 0
      )
    )
    error_message = "When private DNS is enabled, `specified_domains` must be non-empty for specified-domain preferences and empty for other preferences."
  }
}

variable "default_network_acl" {
  description = <<EOF
  (Optional) The configuration for the default Network ACL of the VPC. `default_network_acl` as defined below.
    (Optional) `name` - The name of the default Network ACL. Defaults to same name of the VPC.
    (Optional) `ingress_rules` - A map of ingress rules in the default Network ACL. Use the key of map as the rule number (priority). If not explicitly defined, the AWS default rules are applied. Each block of `ingress_rules` as defined below.
      (Required) `action` - The action to indicate whether to allow or deny the traffic that matches the rule. Valid values are `ALLOW` and `DENY`.
      (Required) `protocol` - The protocol to match. If using the `-1` 'all' protocol, you must specify a from and to port of `0`.
      (Optional) `from_port` - The from port to match.
      (Optional) `to_port` - The to port to match.
      (Optional) `ipv4_cidr` - The IPv4 network range to allow or deny, in CIDR notation. Cannot be specified with `ipv6_cidr`.
      (Optional) `ipv6_cidr` - The IPv6 network range to allow or deny, in CIDR notation. Cannot be specified with `ipv4_cidr`.
      (Optional) `icmp_type` - The ICMP type to be used. Defaults to `0`.
      (Optional) `icmp_code` - The ICMP code to be used. Defaults to `0`.
    (Optional) `egress_rules` - A map of egress rules in the default Network ACL. Use the key of map as the rule number (priority). If not explicitly defined, the AWS default rules are applied. Each block of `egress_rules` as defined below.
      (Required) `action` - The action to indicate whether to allow or deny the traffic that matches the rule. Valid values are `ALLOW` and `DENY`.
      (Required) `protocol` - The protocol to match. If using the `-1` 'all' protocol, you must specify a from and to port of `0`.
      (Optional) `from_port` - The from port to match.
      (Optional) `to_port` - The to port to match.
      (Optional) `ipv4_cidr` - The IPv4 network range to allow or deny, in CIDR notation. Cannot be specified with `ipv6_cidr`.
      (Optional) `ipv6_cidr` - The IPv6 network range to allow or deny, in CIDR notation. Cannot be specified with `ipv4_cidr`.
      (Optional) `icmp_type` - The ICMP type to be used. Defaults to `0`.
      (Optional) `icmp_code` - The ICMP code to be used. Defaults to `0`.
  EOF
  type = object({
    name = optional(string)
    ingress_rules = optional(map(object({
      action    = string
      protocol  = string
      from_port = optional(number)
      to_port   = optional(number)
      ipv4_cidr = optional(string)
      ipv6_cidr = optional(string)
      icmp_type = optional(number, 0)
      icmp_code = optional(number, 0)
    })), {})
    egress_rules = optional(map(object({
      action    = string
      protocol  = string
      from_port = optional(number)
      to_port   = optional(number)
      ipv4_cidr = optional(string)
      ipv6_cidr = optional(string)
      icmp_type = optional(number, 0)
      icmp_code = optional(number, 0)
    })), {})
  })
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for rule in var.default_network_acl.ingress_rules :
      contains(["ALLOW", "DENY"], rule.action)
    ])
    error_message = "Valid values for `action` of each rules are `ALLOW` and `DENY`."
  }
  validation {
    condition = alltrue([
      for rule in var.default_network_acl.egress_rules :
      contains(["ALLOW", "DENY"], rule.action)
    ])
    error_message = "Valid values for `action` of each rules are `ALLOW` and `DENY`."
  }
}

variable "default_security_group" {
  description = <<EOF
  (Optional) The configuration for the default Security Group of the VPC. `default_security_group` as defined below.
    (Optional) `name` - The name of the default Security Group. Defaults to same name of the VPC.
    (Optional) `ingress_rules` - A set of ingress rules in the default Security Group. If not explicitly defined, the AWS default rules are applied. `ingress_rules` as defined below.
      (Optional) `description` - The description of the rule.
      (Required) `protocol` - The protocol to match. If using the `-1` 'all' protocol, you must specify a from and to port of `0`.
      (Optional) `from_port` - The from port to match.
      (Optional) `to_port` - The to port to match.
      (Optional) `ipv4_cidrs` - The IPv4 network ranges to allow, in CIDR notation.
      (Optional) `ipv6_cidrs` - The IPv6 network ranges to allow, in CIDR notation.
      (Optional) `prefix_lists` - The prefix list IDs to allow.
      (Optional) `security_groups` - The source security group IDs to allow.
      (Optional) `self` - Whether the security group itself will be added as a source to this ingress rule.
    (Optional) `egress_rules` - A set of egress rules in the default Security Group. If not explicitly defined, the AWS default rules are applied. `egress_rules` as defined below.
      (Optional) `description` - The description of the rule.
      (Required) `protocol` - The protocol to match. If using the `-1` 'all' protocol, you must specify a from and to port of `0`.
      (Optional) `from_port` - The from port to match.
      (Optional) `to_port` - The to port to match.
      (Optional) `ipv4_cidrs` - The IPv4 network ranges to allow, in CIDR notation.
      (Optional) `ipv6_cidrs` - The IPv6 network ranges to allow, in CIDR notation.
      (Optional) `prefix_lists` - The prefix list IDs to allow.
      (Optional) `security_groups` - The destination security group IDs to allow.
      (Optional) `self` - Whether the security group itself will be added as a destination to this egress rule.
  EOF
  type = object({
    name = optional(string)
    ingress_rules = optional(set(object({
      description     = optional(string, "Managed by Terraform.")
      protocol        = string
      from_port       = optional(number)
      to_port         = optional(number)
      ipv4_cidrs      = optional(set(string))
      ipv6_cidrs      = optional(set(string))
      prefix_lists    = optional(set(string))
      security_groups = optional(set(string))
      self            = optional(bool, false)
    })))
    egress_rules = optional(set(object({
      description     = optional(string, "Managed by Terraform.")
      protocol        = string
      from_port       = optional(number)
      to_port         = optional(number)
      ipv4_cidrs      = optional(set(string))
      ipv6_cidrs      = optional(set(string))
      prefix_lists    = optional(set(string))
      security_groups = optional(set(string))
      self            = optional(bool, false)
    })))
  })
  default  = {}
  nullable = false
}

variable "dhcp_options" {
  description = <<EOF
  (Optional) The configuration for a DHCP option set of the VPC. Dynamic Host Configuration Protocol (DHCP) provides a standard for passing configuration information to hosts on a TCP/IP network. `dhcp_options` as defined below.
    (Optional) `enabled` - Whether to create a DHCP option set for the VPC. Defaults to `false`.
    (Optional) `name` - The name of the DHCP option set. Defaults to same name of the VPC.
    (Optional) `domain_name` - The suffix domain name to use by default when resolving non Fully Qualified Domain Names. In other words, this is what ends up being the search value in the `/etc/resolv.conf` file. If you're using `AmazonProvidedDNS` in `us-east-1`, specify `ec2.internal`. If you're using `AmazonProvidedDNS` in another Region, specify `{region}.compute.internal`.
    (Optional) `domain_name_servers` - A list of name servers to configure in `/etc/resolv.conf`. The IP addresses of up to four domain name servers, or `AmazonProvidedDNS`. If you want to use the default AWS nameservers you should set this to `AmazonProvidedDNS`. Defaults to `["AmazonProvidedDNS"]`.
    (Optional) `ipv6_address_preferred_lease_time` - How frequently, in seconds, a running instance with an IPv6 assigned to it goes through DHCPv6 lease renewal. Acceptable values are between 140 and 2147483647 (approximately 68 years). Defaults to `140` seconds. If you use long-term addressing for EC2 instances, you can increase the lease time and avoid frequent lease renewal requests. Lease renewal typically occurs when half of the lease time has elapsed.
    (Optional) `netbios_name_servers` - A list of NetBIOS name servers. The IP addresses of up to four NetBIOS name servers.
    (Optional) `netbios_node_type` - The NetBIOS node type (1, 2, 4, or 8). AWS recommends to specify 2 since broadcast and multicast are not supported in their network. For more information about these node types, see RFC 2132. Defaults to `2`.
    (Optional) `ntp_servers` - A list of NTP servers to configure. The IP addresses of up to four Network Time Protocol (NTP) servers.
  EOF
  type = object({
    enabled                           = optional(bool, false)
    name                              = optional(string)
    domain_name                       = optional(string)
    domain_name_servers               = optional(list(string), ["AmazonProvidedDNS"])
    ipv6_address_preferred_lease_time = optional(number, 140)
    netbios_name_servers              = optional(list(string), [])
    netbios_node_type                 = optional(number, 2)
    ntp_servers                       = optional(list(string), [])
  })
  default  = {}
  nullable = false
}

variable "block_public_access_exclusion_mode" {
  description = <<EOF
  (Optional) The block public access exclusion mode for the VPC. Valid values are `BIDIRECTIONAL`, `EGRESS`, and `OFF`. Defaults to `OFF`.
    `BIDIRECTIONAL` - Allow all internet traffic to and from the excluded VPC.
    `EGRESS` - Allow egress internet traffic from the excluded VPC. Only applies when VPC Block Public Access is set to Bidirectional.
    `OFF` - Follow the VPC Block Public Access settings without any exclusions.
  EOF
  type        = string
  default     = "OFF"
  nullable    = false

  validation {
    condition     = contains(["BIDIRECTIONAL", "EGRESS", "OFF"], var.block_public_access_exclusion_mode)
    error_message = "Valid values for `block_public_access_exclusion_mode` are `BIDIRECTIONAL`, `EGRESS`, and `OFF`."
  }
}

variable "internet_gateway" {
  description = <<EOF
  (Required) The configuration for an Internet Gateway of the VPC. An internet gateway is a virtual router that connects a VPC to the internet. `internet_gateway` as defined below.
    (Optional) `enabled` - Whether to create an Internet gateway for the VPC. Defaults to `true`.
    (Optional) `name` - The name of the Internet Gateway. Defaults to same name of the VPC.
  EOF
  type = object({
    enabled = optional(bool, true)
    name    = optional(string)
  })
  default  = {}
  nullable = false
}

variable "egress_only_internet_gateway" {
  description = <<EOF
  (Required) The configuration for an Egress-only Internet Gateway of the VPC. Egress-only Internet Gateway is VPC component that allows outbound only communication to the internet over IPv6, and prevents the Internet from initiating an IPv6 connection with your instances. `egress_only_internet_gateway` as defined below.
    (Optional) `enabled` - Whether to create an egress-only Internet gateway for the VPC. Defaults to `false`.
    (Optional) `name` - The name of the Egress-only Internet Gateway. Defaults to same name of the VPC.
  EOF
  type = object({
    enabled = optional(bool, false)
    name    = optional(string)
  })
  default  = {}
  nullable = false
}

variable "vpn_gateway" {
  description = <<EOF
  (Required) The configuration for a virtual private gateway of the VPC. A virtual private gateway is the VPN concentrator on the Amazon side of the site-to-site VPN connection. `vpn_gateway` as defined below.
    (Optional) `enabled` - Whether to create a new VPN Gateway resource and attach it to the VPC. Defaults to `false`.
    (Optional) `name` - The name of the VPN Gateway. Defaults to same name of the VPC.
    (Optional) `asn` - The Autonomous System Number (ASN) for the Amazon side of the gateway. Defaults to `64512`.
  EOF
  type = object({
    enabled = optional(bool, false)
    name    = optional(string)
    asn     = optional(number, 64512)
  })
  default  = {}
  nullable = false

  validation {
    condition = anytrue([
      var.vpn_gateway.asn >= 64512 && var.vpn_gateway.asn <= 65534,
      var.vpn_gateway.asn >= 4200000000 && var.vpn_gateway.asn <= 4294967294,
    ])
    error_message = "Value of `asn` must be in the `64512` - `65534` or `4200000000` - `4294967294` range."
  }
}

variable "tags" {
  description = "(Optional) A map of tags to add to all resources."
  type        = map(string)
  default     = {}
  nullable    = false
}

variable "module_tags_enabled" {
  description = "(Optional) Whether to create AWS Resource Tags for the module information."
  type        = bool
  default     = true
  nullable    = false
}


###################################################
# Resource Group
###################################################

variable "resource_group" {
  description = <<EOF
  (Optional) A configuration of Resource Group for this module. `resource_group` as defined below.
    (Optional) `enabled` - Whether to create Resource Group to find and group AWS resources which are created by this module. Defaults to `true`.
    (Optional) `name` - The name of Resource Group. A Resource Group name can have a maximum of 127 characters, including letters, numbers, hyphens, dots, and underscores. The name cannot start with `AWS` or `aws`. If not provided, a name will be generated using the module name and instance name.
    (Optional) `description` - The description of Resource Group. Defaults to `Managed by Terraform.`.
  EOF
  type = object({
    enabled     = optional(bool, true)
    name        = optional(string, "")
    description = optional(string, "Managed by Terraform.")
  })
  default  = {}
  nullable = false
}
