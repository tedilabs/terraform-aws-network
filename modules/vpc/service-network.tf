###################################################
# Service Network Association
###################################################

resource "aws_vpclattice_service_network_vpc_association" "this" {
  count = var.service_network_association != null ? 1 : 0

  region = aws_vpc.this.region

  service_network_identifier = var.service_network_association.service_network
  vpc_identifier             = aws_vpc.this.id

  security_group_ids = concat(
    module.service_network_security_group[*].id,
    tolist(var.service_network_association.security_groups),
  )

  private_dns_enabled = var.service_network_association.private_dns.enabled

  dynamic "dns_options" {
    for_each = var.service_network_association.private_dns.enabled ? [var.service_network_association.private_dns] : []
    iterator = private_dns

    content {
      private_dns_preference        = private_dns.value.preference
      private_dns_specified_domains = private_dns.value.specified_domains
    }
  }

  tags = merge(
    {
      "Name" = coalesce(var.service_network_association.name, "${var.name}/service-network")
    },
    local.module_tags,
    var.tags,
    var.service_network_association.tags,
  )
}


###################################################
# Security Group for Service Network Association
###################################################

module "service_network_security_group" {
  source = "../security-group"

  count = var.service_network_association != null ? (var.service_network_association.default_security_group.enabled ? 1 : 0) : 0

  region = aws_vpc.this.region

  name        = coalesce(var.service_network_association.default_security_group.name, "${var.name}/service-network")
  description = var.service_network_association.default_security_group.description
  vpc_id      = aws_vpc.this.id

  ingress_rules = [
    for i, rule in var.service_network_association.default_security_group.ingress_rules :
    merge(rule, {
      id = coalesce(rule.id, "service-network-ingress-${i}")
    })
  ]

  revoke_rules_on_delete = true
  resource_group = {
    enabled = false
  }
  module_tags_enabled = false

  tags = merge(
    local.module_tags,
    var.tags,
    var.service_network_association.tags,
  )

  telemetry = {
    enabled = false
  }
}
