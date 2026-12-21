################################################################################
# Mock unit tests: fast, free, no real OCI resources.
#
# Exercises input->config mapping logic (AD resolution/round-robin, NAT gateway
# count, VCN DNS label derivation, subnet naming, per-AD tags) against the
# module root with a mocked OCI provider (command = plan). Run on its own:
#   terraform test -filter=tests/unit_mappings.tftest.hcl
################################################################################

mock_provider "oci" {
  mock_data "oci_identity_availability_domains" {
    defaults = {
      availability_domains = [
        { name = "AD-1", id = "ocid1.availabilitydomain.mock.AD-1", compartment_id = "ocid1.tenancy.mock" },
        { name = "AD-2", id = "ocid1.availabilitydomain.mock.AD-2", compartment_id = "ocid1.tenancy.mock" },
        { name = "AD-3", id = "ocid1.availabilitydomain.mock.AD-3", compartment_id = "ocid1.tenancy.mock" },
      ]
    }
  }

  mock_data "oci_core_services" {
    defaults = {
      services = [{ id = "ocid1.service.oc1..aaaaaaaaunit", cidr_block = "all-iad-services-in-oracle-services-network" }]
    }
  }

  # Only read when enable_ipv6 = true (the public Internet Gateway route runs).
  mock_resource "oci_core_vcn" {
    defaults = {
      ipv6cidr_blocks = ["2001:db8:0:ab00::/56"]
    }
  }
}

variables {
  compartment_id = "ocid1.compartment.oc1..aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  name           = "test"
}

# --- Availability domain resolution + round-robin ----------------------------

run "availability_domains_resolve_and_wrap_across_subnets" {
  command = plan

  variables {
    availability_domains = [2, 3]
    public_subnets       = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  }

  assert {
    condition     = oci_core_subnet.public[0].availability_domain == "AD-2"
    error_message = "availability_domains = [2, 3] must resolve subnet 0 to AD-2"
  }

  assert {
    condition     = oci_core_subnet.public[1].availability_domain == "AD-3"
    error_message = "availability_domains = [2, 3] must resolve subnet 1 to AD-3"
  }

  assert {
    condition     = oci_core_subnet.public[2].availability_domain == "AD-2"
    error_message = "a 3rd subnet must wrap back around to AD-2 with only 2 ADs listed"
  }
}

# Regional mode (availability_domains = [], the default) is intentionally not
# asserted here: availability_domain is Optional+Computed on the provider, so
# an explicit null argument is unknown at `plan` time, and a full `apply`
# against the generic mock provider synthesizes a random value for any
# computed attribute rather than preserving the null - neither command can
# observe "the module passed null" for a field shaped like this.

# --- NAT gateway count logic --------------------------------------------------

run "nat_gateway_count_single" {
  command = plan

  variables {
    enable_nat_gateway = true
    private_subnets    = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
    single_nat_gateway = true
  }

  assert {
    condition     = length(oci_core_nat_gateway.this) == 1
    error_message = "single_nat_gateway = true must create exactly 1 NAT gateway regardless of subnet count"
  }
}

run "nat_gateway_count_one_per_ad" {
  command = plan

  variables {
    availability_domains   = [1, 2, 3]
    enable_nat_gateway     = true
    private_subnets        = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24", "10.0.14.0/24", "10.0.15.0/24"]
    one_nat_gateway_per_ad = true
  }

  assert {
    condition     = length(oci_core_nat_gateway.this) == 3
    error_message = "one_nat_gateway_per_ad must create one NAT gateway per listed AD (3), not one per subnet (5)"
  }
}

run "nat_gateway_count_default_one_per_subnet" {
  command = plan

  variables {
    enable_nat_gateway = true
    private_subnets    = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24", "10.0.14.0/24"]
  }

  assert {
    condition     = length(oci_core_nat_gateway.this) == 4
    error_message = "with neither single_nat_gateway nor one_nat_gateway_per_ad set, must default to one NAT gateway per private subnet"
  }
}

# --- VCN DNS label derivation --------------------------------------------------

run "dns_label_strips_punctuation_and_lowercases" {
  command = plan

  variables {
    name = "My-Complex.VCN!"
  }

  assert {
    condition     = oci_core_vcn.this[0].dns_label == "mycomplexvcn"
    error_message = "vcn_dns_label must be derived from name: lowercased with non-alphanumerics stripped"
  }
}

run "dns_label_digit_prefix_gets_letter_prefix" {
  command = plan

  variables {
    name = "123-abc"
  }

  assert {
    condition     = oci_core_vcn.this[0].dns_label == "aabc"
    error_message = "a name whose derived label starts with a digit must get an 'a' prefix substituted (OCI DNS labels can't start with a digit)"
  }
}

run "dns_label_truncates_to_15_chars" {
  command = plan

  variables {
    name = "abcdefghijklmnopqrstuvwxyz"
  }

  assert {
    condition     = oci_core_vcn.this[0].dns_label == "abcdefghijklmno"
    error_message = "a derived dns_label longer than 15 chars must be truncated to OCI's 15-char DNS label limit"
  }
}

# enable_dns_hostnames = false (dns_label resolves to null) is not asserted
# here for the same reason as the regional-AD case above: dns_label is also
# Optional+Computed on oci_core_vcn, so an explicit null is unknown at plan
# time and not observable through this testing tool.

# --- Subnet naming + per-AD tags ----------------------------------------------

run "default_subnet_name_uses_suffix" {
  command = plan

  variables {
    public_subnets       = ["10.0.1.0/24"]
    public_subnet_suffix = "pub"
  }

  assert {
    condition     = oci_core_subnet.public[0].display_name == "test-pub-1"
    error_message = "an unnamed public subnet must be named '<name>-<suffix>-<n>'"
  }
}

run "explicit_subnet_name_overrides_generated" {
  command = plan

  variables {
    public_subnets      = ["10.0.1.0/24"]
    public_subnet_names = ["custom-name"]
  }

  assert {
    condition     = oci_core_subnet.public[0].display_name == "custom-name"
    error_message = "an explicit public_subnet_names entry must override the generated name"
  }
}

run "per_ad_tags_applied_by_resolved_ad_name" {
  command = plan

  variables {
    availability_domains = [1]
    public_subnets       = ["10.0.1.0/24"]
    public_subnet_tags_per_ad = {
      "AD-1" = { team = "networking" }
    }
  }

  assert {
    condition     = oci_core_subnet.public[0].freeform_tags["team"] == "networking"
    error_message = "public_subnet_tags_per_ad must be looked up by the subnet's resolved AD name and merged into freeform_tags"
  }
}

# --- Local peering gateways -------------------------------------------------

run "lpgs_accept_mixed_entry_shapes" {
  command = plan

  # An entry with no attributes and one with peer_id in the same map; both must
  # plan, with peer_id reaching only the LPG that sets it.
  variables {
    local_peering_gateways = {
      to-spoke = {}
      to-hub   = { peer_id = "ocid1.localpeeringgateway.oc1..aaaaaaaapeer" }
    }
  }

  assert {
    condition     = oci_core_local_peering_gateway.lpg["to-hub"].peer_id == "ocid1.localpeeringgateway.oc1..aaaaaaaapeer"
    error_message = "peer_id must reach the LPG resource"
  }
}

# --- NAT route table selection ---------------------------------------------------

run "one_nat_per_ad_without_ads_routes_each_subnet_to_its_own_nat" {
  command = apply

  variables {
    availability_domains   = []
    enable_nat_gateway     = true
    private_subnets        = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
    one_nat_gateway_per_ad = true
  }

  assert {
    condition     = length(oci_core_nat_gateway.this) == 3
    error_message = "with no ADs, one_nat_gateway_per_ad falls back to one NAT gateway per private subnet"
  }
  assert {
    # Mapping, not route_table_id: OpenTofu mocks give every instance of a resource the same id.
    condition     = [for s in local.private_subnet_objects : s.nat_rt_index] == [0, 1, 2]
    error_message = "each private subnet must route through its own NAT route table, not all through the first"
  }
}

# --- Database route table: Internet Gateway vs NAT default route -----------------

run "database_igw_route_replaces_nat_default_route" {
  command = plan

  variables {
    enable_nat_gateway                     = true
    single_nat_gateway                     = true
    create_igw                             = true
    public_subnets                         = ["10.0.1.0/24"]
    private_subnets                        = ["10.0.11.0/24"]
    database_subnets                       = ["10.0.21.0/24"]
    create_database_subnet_route_table     = true
    create_database_internet_gateway_route = true
  }

  assert {
    condition     = length([for r in oci_core_route_table.database[0].route_rules : r if r.destination == "0.0.0.0/0"]) == 1
    error_message = "the database route table must hold exactly one 0.0.0.0/0 rule (the Internet Gateway), not both NAT and IGW"
  }
}

run "database_route_table_keeps_nat_route_by_default" {
  command = plan

  variables {
    enable_nat_gateway                 = true
    single_nat_gateway                 = true
    private_subnets                    = ["10.0.11.0/24"]
    database_subnets                   = ["10.0.21.0/24"]
    create_database_subnet_route_table = true
  }

  assert {
    condition     = length([for r in oci_core_route_table.database[0].route_rules : r if r.destination == "0.0.0.0/0"]) == 1
    error_message = "without the IGW route, the database route table must keep its NAT default route"
  }
}

# --- Public route table: default Internet Gateway routes toggle ------------------

run "public_internet_gateway_routes_created_by_default" {
  # The VCN's IPv6 /56 is only known after apply, so this runs apply against the mock.
  command = apply

  variables {
    enable_ipv6    = true
    public_subnets = ["10.0.1.0/24"]
  }

  assert {
    condition     = length([for r in oci_core_route_table.ig[0].route_rules : r if contains(["0.0.0.0/0", "::/0"], r.destination)]) == 2
    error_message = "by default the public route table must hold both the IPv4 and IPv6 default routes to the Internet Gateway"
  }
}

run "public_internet_gateway_routes_can_be_disabled" {
  # The VCN's IPv6 /56 is only known after apply, so this runs apply against the mock.
  command = apply

  variables {
    enable_ipv6                          = true
    public_subnets                       = ["10.0.1.0/24"]
    create_public_internet_gateway_route = false
    internet_gateway_route_rules = [
      { destination = "192.168.0.0/16", destination_type = "CIDR_BLOCK", network_entity_id = "internet_gateway" },
    ]
  }

  assert {
    condition     = length(oci_core_route_table.ig) == 1
    error_message = "create_public_internet_gateway_route = false must keep the public route table itself"
  }

  assert {
    condition     = length([for r in oci_core_route_table.ig[0].route_rules : r if contains(["0.0.0.0/0", "::/0"], r.destination)]) == 0
    error_message = "create_public_internet_gateway_route = false must drop both default routes from the public route table"
  }

  assert {
    condition     = length([for r in oci_core_route_table.ig[0].route_rules : r if r.destination == "192.168.0.0/16"]) == 1
    error_message = "create_public_internet_gateway_route = false must keep user-supplied internet_gateway_route_rules"
  }
}

# --- NAT Gateway and reserved NAT IP names ---------------------------------------

run "nat_gateway_names_override_by_index_with_generated_fallback" {
  command = plan

  variables {
    enable_nat_gateway = true
    private_subnets    = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
    nat_gateway_names  = ["egress-a", "egress-b"]
  }

  assert {
    condition     = oci_core_nat_gateway.this[0].display_name == "egress-a" && oci_core_nat_gateway.this[1].display_name == "egress-b"
    error_message = "nat_gateway_names entries must set the display_name of the NAT gateway at the same index"
  }

  assert {
    condition     = oci_core_nat_gateway.this[2].display_name == "test-nat-3"
    error_message = "a NAT gateway past the end of nat_gateway_names must fall back to the generated name"
  }

  assert {
    condition     = oci_core_nat_gateway.this[0].freeform_tags["Name"] == "egress-a"
    error_message = "the Name freeform tag must follow the nat_gateway_names override"
  }
}

run "nat_gateway_names_default_single_gateway" {
  command = plan

  variables {
    enable_nat_gateway = true
    single_nat_gateway = true
    private_subnets    = ["10.0.11.0/24"]
  }

  assert {
    condition     = oci_core_nat_gateway.this[0].display_name == "test-nat"
    error_message = "with nat_gateway_names empty, a single NAT gateway keeps the generated name <name>-nat"
  }
}

run "nat_eip_names_override_reserved_ip_name" {
  command = plan

  variables {
    enable_nat_gateway       = true
    single_nat_gateway       = true
    private_subnets          = ["10.0.11.0/24"]
    nat_gateway_public_ip_id = "RESERVED"
    nat_eip_names            = ["egress-ip"]
  }

  assert {
    condition     = oci_core_public_ip.nat[0].display_name == "egress-ip" && oci_core_public_ip.nat[0].freeform_tags["Name"] == "egress-ip"
    error_message = "nat_eip_names[0] must name the reserved NAT public IP (display_name and Name tag)"
  }
}

run "nat_eip_names_default" {
  command = plan

  variables {
    enable_nat_gateway       = true
    single_nat_gateway       = true
    private_subnets          = ["10.0.11.0/24"]
    nat_gateway_public_ip_id = "RESERVED"
  }

  assert {
    condition     = oci_core_public_ip.nat[0].display_name == "test-nat-ip"
    error_message = "with nat_eip_names empty, the reserved NAT public IP keeps the generated name <name>-nat-ip"
  }
}
