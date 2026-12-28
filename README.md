# OCI VCN Terraform Module

Terraform module which creates VCN resources on Oracle Cloud Infrastructure (OCI).

Available on the [Terraform Registry](https://registry.terraform.io/modules/terraform-oci-modules/vcn/oci) and the [OpenTofu Registry](https://search.opentofu.org/module/terraform-oci-modules/vcn/oci). The same `source` works with `terraform init` and `tofu init`.

## Usage

```hcl
module "vcn" {
  source = "terraform-oci-modules/vcn/oci"

  name           = "my-vcn"
  compartment_id = var.compartment_id
  vcn_cidr_block = "10.0.0.0/16"

  private_subnets = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]

  enable_nat_gateway = true
  single_nat_gateway = true

  tags = {
    Terraform   = "true"
    Environment = "dev"
  }
}
```

## Regional vs AD-specific Subnets

OCI has a concept with no direct AWS equivalent: subnets can be **regional** (default) or **AD-specific**.

- **Regional subnets** (recommended): `availability_domains = []` (the default). Subnets span all Availability Domains in the region automatically. Most resilient, simplest.
- **AD-specific subnets**: `availability_domains = [1, 2, 3]`. Each subnet is pinned to one AD. Use this only when you need workload-level AD affinity (e.g. bare metal instances, local NVMe, AD-local services).

When `availability_domains` is set, subnets are distributed round-robin across the listed ADs, so you can create more subnets than ADs (e.g. 6 subnets across 3 ADs = 2 subnets per AD).

```hcl
# Regional subnets (default - no availability_domains needed)
module "vcn" {
  source = "terraform-oci-modules/vcn/oci"
  # ...
  # availability_domains = []  <-- this is the default
}

# AD-specific subnets
module "vcn" {
  source = "terraform-oci-modules/vcn/oci"
  # ...
  availability_domains = [1, 2, 3]
}
```

## NAT Gateway Scenarios

This module supports three scenarios for creating NAT Gateways:

- **One NAT Gateway per private subnet** (default):
  - `enable_nat_gateway = true`
  - `single_nat_gateway = false`
  - `one_nat_gateway_per_ad = false`

- **Single NAT Gateway** (cost-optimised for dev/test):
  - `enable_nat_gateway = true`
  - `single_nat_gateway = true`

- **One NAT Gateway per AD** (HA with AD-specific subnets):
  - `enable_nat_gateway = true`
  - `single_nat_gateway = false`
  - `one_nat_gateway_per_ad = true`
  - `availability_domains = [1, 2, 3]`

> **Note:** `one_nat_gateway_per_ad` has no effect when `availability_domains = []` (regional subnets). Regional subnets already span all ADs automatically, so a single NAT Gateway is sufficient.

## Service Gateway (OCI-specific)

OCI's Service Gateway allows private connectivity to Oracle Services Network (Object Storage, etc.) without going through the internet. Enable it with:

```hcl
module "vcn" {
  source = "terraform-oci-modules/vcn/oci"
  # ...
  create_service_gateway = true
}
```

When a Service Gateway is enabled, NAT Gateway route tables automatically include a route to Oracle Services via the SGW.

> **Without a NAT Gateway, private subnets do not use the Service Gateway by default**: they stay on the VCN default route table, and nothing reports it. Set `create_private_service_gateway_route = true` to give them a route table with that route. On an existing VCN, rules you added to the default route table stop applying to those subnets.
>
> The subnets also need a security list or NSG that allows outbound traffic. The default security list allows none (`lockdown_default_security_list`), so set for example `private_dedicated_security_list = true`. Set `private_inbound_security_rules` with it: by default that list allows all inbound traffic.

## Tags

OCI supports two tag types, both mapped:

| Variable       | OCI tag type    |
| -------------- | --------------- |
| `tags`         | `freeform_tags` |
| `defined_tags` | `defined_tags`  |

## Examples

- [simple](examples/simple) - Minimal VCN: public + private + database subnets, NAT + SGW, IGW
- [complete](examples/complete) - All features: 4 tiers, dedicated security lists, multiple CIDRs, flow logs, DHCP options, DRG, LPGs
- [flow-log](examples/flow-log) - Standalone `modules/flow-log` usage at VCN and subnet level
- [ipv6-dualstack](examples/ipv6-dualstack) - Dual-stack VCN with explicit IPv6 CIDRs (two-step workflow)
- [network-acls](examples/network-acls) - Per-tier dedicated security lists with custom ingress/egress rules
- [secondary-cidr-blocks](examples/secondary-cidr-blocks) - Multiple CIDR blocks, subnets spread across CIDRs
- [separate-route-tables](examples/separate-route-tables) - Database subnet with dedicated route table
- [dhcp-options](examples/dhcp-options) - Custom search domain + custom DNS servers
- [local-peering](examples/local-peering) - Hub-and-spoke LPG topology between two VCNs
- [service-gateway](examples/service-gateway) - Fully-private VCN with Oracle Services routing via SGW
- [drg-peering](examples/drg-peering) - Cross-region DRG + Remote Peering Connection (us-ashburn-1 ↔ us-chicago-1)
- [issues](examples/issues) - Regression tests for reported bugs (scaffold, empty until the first bug lands)

## Submodules

- [modules/flow-log](modules/flow-log) - standalone flow log for a single subnet or VCN

## Wrappers

- [wrappers](wrappers) - Terragrunt-style `for_each` wrapper for the root module
- [wrappers/flow-log](wrappers/flow-log) - `for_each` wrapper for the flow-log submodule

## Testing

Each example ships with a [`terraform test`](https://developer.hashicorp.com/terraform/language/tests) file that applies real OCI resources, asserts key outputs, then destroys on completion. See [docs/testing.md](docs/testing.md) for prerequisites, OCI auth setup, and how to run the tests.

## Coming from AWS

Designed to be familiar to users of the [terraform-aws-modules/vpc/aws](https://github.com/terraform-aws-modules/terraform-aws-vpc) module: the same subnet-tier interface and file structure, with OCI resource names where the two clouds differ.

See [docs/feature_parity.md](docs/feature_parity.md) for the full comparison against
`terraform-aws-modules/vpc/aws`: feature, variable and output mapping, what is not applicable to
OCI, what is out of scope, and what is not yet implemented.

## Related Projects

### Other OCI modules

Oracle maintains an official Terraform module for OCI VCN:
[oracle-terraform-modules/terraform-oci-vcn](https://github.com/oracle-terraform-modules/terraform-oci-vcn)

**When to use the official module:**
- You prefer OCI-native variable naming conventions
- You are already familiar with OCI concepts and do not need AWS parity
- You want a module maintained directly by Oracle

**When to use this module:**
- You are migrating from AWS and want the same variable names (`create_igw`, `enable_nat_gateway`, `secondary_cidr_blocks`, etc.)
- You want to use the same mental model and `.tf` structure as `terraform-aws-modules/vpc/aws`
- You are managing both AWS and OCI infrastructure and want consistent module interfaces

### Disclaimer

This is an independent community module and is **not affiliated with, endorsed by, or supported by Oracle Corporation**. Oracle Cloud Infrastructure (OCI) is a trademark of Oracle Corporation. This module uses the publicly available [OCI Terraform provider](https://registry.terraform.io/providers/oracle/oci/latest) under its Mozilla Public License 2.0.

## License

[Apache 2.0](LICENSE)

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.7 |
| <a name="requirement_oci"></a> [oci](#requirement\_oci) | >= 5.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_oci"></a> [oci](#provider\_oci) | >= 5.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [oci_core_default_security_list.lockdown](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_default_security_list) | resource |
| [oci_core_default_security_list.restore_default](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_default_security_list) | resource |
| [oci_core_dhcp_options.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_dhcp_options) | resource |
| [oci_core_internet_gateway.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_internet_gateway) | resource |
| [oci_core_local_peering_gateway.lpg](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_local_peering_gateway) | resource |
| [oci_core_nat_gateway.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_nat_gateway) | resource |
| [oci_core_public_ip.nat](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_public_ip) | resource |
| [oci_core_route_table.database](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_route_table) | resource |
| [oci_core_route_table.ig](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_route_table) | resource |
| [oci_core_route_table.intra](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_route_table) | resource |
| [oci_core_route_table.nat](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_route_table) | resource |
| [oci_core_route_table.private](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_route_table) | resource |
| [oci_core_security_list.database](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_security_list) | resource |
| [oci_core_security_list.intra](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_security_list) | resource |
| [oci_core_security_list.private](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_security_list) | resource |
| [oci_core_security_list.public](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_security_list) | resource |
| [oci_core_service_gateway.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_service_gateway) | resource |
| [oci_core_subnet.database](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_subnet) | resource |
| [oci_core_subnet.intra](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_subnet) | resource |
| [oci_core_subnet.private](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_subnet) | resource |
| [oci_core_subnet.public](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_subnet) | resource |
| [oci_core_vcn.this](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/core_vcn) | resource |
| [oci_logging_log.vcn_flow_logs](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/logging_log) | resource |
| [oci_logging_log_group.vcn_flow_logs](https://registry.terraform.io/providers/oracle/oci/latest/docs/resources/logging_log_group) | resource |
| [oci_core_services.all_oci_services](https://registry.terraform.io/providers/oracle/oci/latest/docs/data-sources/core_services) | data source |
| [oci_identity_availability_domains.ads](https://registry.terraform.io/providers/oracle/oci/latest/docs/data-sources/identity_availability_domains) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_attached_drg_id"></a> [attached\_drg\_id](#input\_attached\_drg\_id) | OCID of a DRG already attached to the VCN. Used for symbolic 'drg' route rules | `string` | `null` | no |
| <a name="input_availability_domains"></a> [availability\_domains](#input\_availability\_domains) | List of availability domain numbers (e.g. [1, 2, 3]) to pin subnets to specific ADs.<br/><br/>OCI supports two subnet placement modes:<br/>  - Regional (default, recommended): leave availability\_domains = [] - subnets<br/>    span all ADs in the region automatically. This is the simplest and most<br/>    resilient choice for most workloads.<br/>  - AD-specific: set availability\_domains = [1, 2, 3] - each subnet is pinned to<br/>    one AD. Use this only when you need workload-level AD affinity (e.g. bare<br/>    metal, local NVMe, AD-local services).<br/><br/>When set, subnets are distributed round-robin across the listed ADs, so you can<br/>create more subnets than ADs (e.g. 6 subnets across 3 ADs gives two subnets per AD). | `list(number)` | `[]` | no |
| <a name="input_compartment_id"></a> [compartment\_id](#input\_compartment\_id) | The OCID of the compartment where the VCN and all resources will be created | `string` | n/a | yes |
| <a name="input_create_database_internet_gateway_route"></a> [create\_database\_internet\_gateway\_route](#input\_create\_database\_internet\_gateway\_route) | Controls if an Internet Gateway route is added to the database route table. Requires create\_database\_subnet\_route\_table = true and create\_igw = true. Use with caution - database subnets are normally private | `bool` | `false` | no |
| <a name="input_create_database_subnet_route_table"></a> [create\_database\_subnet\_route\_table](#input\_create\_database\_subnet\_route\_table) | Controls if a dedicated route table for database subnets should be created. When false, database subnets use the private route table | `bool` | `false` | no |
| <a name="input_create_igw"></a> [create\_igw](#input\_create\_igw) | Controls if an Internet Gateway is created for public subnets | `bool` | `true` | no |
| <a name="input_create_multiple_intra_route_tables"></a> [create\_multiple\_intra\_route\_tables](#input\_create\_multiple\_intra\_route\_tables) | When true, creates a dedicated route table for each intra subnet. When false, all intra subnets share a single route table | `bool` | `false` | no |
| <a name="input_create_multiple_public_route_tables"></a> [create\_multiple\_public\_route\_tables](#input\_create\_multiple\_public\_route\_tables) | When true, creates a dedicated route table for each public subnet. When false, all public subnets share a single route table | `bool` | `false` | no |
| <a name="input_create_private_service_gateway_route"></a> [create\_private\_service\_gateway\_route](#input\_create\_private\_service\_gateway\_route) | Controls if private subnets get a route table with the Service Gateway route when<br/>there is no NAT Gateway. Database subnets without their own route table use it too.<br/>Requires create\_service\_gateway = true. Has no effect when enable\_nat\_gateway =<br/>true: the NAT route tables always include that route.<br/>On an existing VCN, this moves those subnets off the VCN default route table, so<br/>any rules you added there stop applying to them. | `bool` | `false` | no |
| <a name="input_create_public_internet_gateway_route"></a> [create\_public\_internet\_gateway\_route](#input\_create\_public\_internet\_gateway\_route) | Controls if the default routes (0.0.0.0/0, and ::/0 when enable\_ipv6 = true) to the Internet Gateway are added to the public route table(s). Set to false to manage the default route yourself, e.g. through internet\_gateway\_route\_rules or a firewall appliance | `bool` | `true` | no |
| <a name="input_create_service_gateway"></a> [create\_service\_gateway](#input\_create\_service\_gateway) | Controls if an OCI Service Gateway is created (routes traffic to Oracle Services Network without going to the internet) | `bool` | `false` | no |
| <a name="input_create_vcn"></a> [create\_vcn](#input\_create\_vcn) | Controls if VCN should be created (it affects almost all resources) | `bool` | `true` | no |
| <a name="input_database_acl_tags"></a> [database\_acl\_tags](#input\_database\_acl\_tags) | Additional freeform tags for the database dedicated security list | `map(string)` | `{}` | no |
| <a name="input_database_dedicated_security_list"></a> [database\_dedicated\_security\_list](#input\_database\_dedicated\_security\_list) | Whether to create a dedicated security list for database subnets and attach it | `bool` | `false` | no |
| <a name="input_database_inbound_security_rules"></a> [database\_inbound\_security\_rules](#input\_database\_inbound\_security\_rules) | Inbound (ingress) security rules for the database dedicated security list | <pre>list(object({<br/>    protocol    = string<br/>    source      = string<br/>    source_type = optional(string, "CIDR_BLOCK")<br/>    description = optional(string, null)<br/>    stateless   = optional(bool, false)<br/>    tcp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    udp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    icmp_options = optional(object({<br/>      type = number<br/>      code = optional(number, null)<br/>    }), null)<br/>  }))</pre> | <pre>[<br/>  {<br/>    "description": "Allow all inbound traffic",<br/>    "protocol": "all",<br/>    "source": "0.0.0.0/0",<br/>    "source_type": "CIDR_BLOCK"<br/>  }<br/>]</pre> | no |
| <a name="input_database_outbound_security_rules"></a> [database\_outbound\_security\_rules](#input\_database\_outbound\_security\_rules) | Outbound (egress) security rules for the database dedicated security list | <pre>list(object({<br/>    protocol         = string<br/>    destination      = string<br/>    destination_type = optional(string, "CIDR_BLOCK")<br/>    description      = optional(string, null)<br/>    stateless        = optional(bool, false)<br/>    tcp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    udp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    icmp_options = optional(object({<br/>      type = number<br/>      code = optional(number, null)<br/>    }), null)<br/>  }))</pre> | <pre>[<br/>  {<br/>    "description": "Allow all outbound traffic",<br/>    "destination": "0.0.0.0/0",<br/>    "destination_type": "CIDR_BLOCK",<br/>    "protocol": "all"<br/>  }<br/>]</pre> | no |
| <a name="input_database_route_table_tags"></a> [database\_route\_table\_tags](#input\_database\_route\_table\_tags) | Additional freeform tags for the database route tables | `map(string)` | `{}` | no |
| <a name="input_database_subnet_defined_tags"></a> [database\_subnet\_defined\_tags](#input\_database\_subnet\_defined\_tags) | Additional defined tags for the database subnets, merged with var.defined\_tags | `map(string)` | `{}` | no |
| <a name="input_database_subnet_ipv6_prefixes"></a> [database\_subnet\_ipv6\_prefixes](#input\_database\_subnet\_ipv6\_prefixes) | Assigns IPv6 database subnet id based on the Oracle provided /56 prefix base 10 integer (0-255). Must be of equal length to the corresponding IPv4 subnet list. Leave empty to use the default offsets. Only used when enable\_ipv6 = true | `list(number)` | `[]` | no |
| <a name="input_database_subnet_names"></a> [database\_subnet\_names](#input\_database\_subnet\_names) | Explicit display names for database subnets. If empty, names are generated | `list(string)` | `[]` | no |
| <a name="input_database_subnet_suffix"></a> [database\_subnet\_suffix](#input\_database\_subnet\_suffix) | Suffix to append to database subnet names | `string` | `"db"` | no |
| <a name="input_database_subnet_tags"></a> [database\_subnet\_tags](#input\_database\_subnet\_tags) | Additional freeform tags for the database subnets | `map(string)` | `{}` | no |
| <a name="input_database_subnet_tags_per_ad"></a> [database\_subnet\_tags\_per\_ad](#input\_database\_subnet\_tags\_per\_ad) | Additional freeform tags for the database subnets where the primary key is the AD name (e.g. "NATD:US-ASHBURN-AD-1") | `map(map(string))` | `{}` | no |
| <a name="input_database_subnets"></a> [database\_subnets](#input\_database\_subnets) | A list of database subnet CIDR blocks inside the VCN (private + service gateway route) | `list(string)` | `[]` | no |
| <a name="input_defined_tags"></a> [defined\_tags](#input\_defined\_tags) | A map of defined tags (namespace.key = value) to add to all resources | `map(string)` | `{}` | no |
| <a name="input_dhcp_options_domain_name"></a> [dhcp\_options\_domain\_name](#input\_dhcp\_options\_domain\_name) | A domain name to append to DNS search for instances in the VCN. Only used when enable\_dhcp\_options = true | `string` | `""` | no |
| <a name="input_dhcp_options_domain_name_servers"></a> [dhcp\_options\_domain\_name\_servers](#input\_dhcp\_options\_domain\_name\_servers) | List of custom DNS server IP addresses. Required when dhcp\_options\_server\_type = 'CustomDnsServer'. Only used when enable\_dhcp\_options = true | `list(string)` | `[]` | no |
| <a name="input_dhcp_options_server_type"></a> [dhcp\_options\_server\_type](#input\_dhcp\_options\_server\_type) | DNS server type for the DHCP options set. 'VcnLocalPlusInternet' uses the OCI VCN resolver (equivalent to AmazonProvidedDNS). 'CustomDnsServer' uses the IPs in dhcp\_options\_domain\_name\_servers. Only used when enable\_dhcp\_options = true | `string` | `"VcnLocalPlusInternet"` | no |
| <a name="input_dhcp_options_tags"></a> [dhcp\_options\_tags](#input\_dhcp\_options\_tags) | Additional freeform tags for the DHCP options set. Only used when enable\_dhcp\_options = true | `map(string)` | `{}` | no |
| <a name="input_enable_dhcp_options"></a> [enable\_dhcp\_options](#input\_enable\_dhcp\_options) | Controls if a custom DHCP options set is created and associated with all subnets. When false, subnets use the VCN default DHCP options (VcnLocalPlusInternet resolver) | `bool` | `false` | no |
| <a name="input_enable_dns_hostnames"></a> [enable\_dns\_hostnames](#input\_enable\_dns\_hostnames) | Should be true to enable DNS hostnames in the VCN (sets vcn\_dns\_label) | `bool` | `true` | no |
| <a name="input_enable_flow_log"></a> [enable\_flow\_log](#input\_enable\_flow\_log) | Whether or not to enable VCN Flow Logs (OCI Logging service) | `bool` | `false` | no |
| <a name="input_enable_ipv6"></a> [enable\_ipv6](#input\_enable\_ipv6) | Requests an Oracle-provided IPv6 /56 CIDR block for the VCN. The module derives a /64 for each subnet from that /56. By default public subnet 0 gets offset 0, private subnet 0 gets offset N\_public, etc.; set <tier>\_subnet\_ipv6\_prefixes to choose the offsets yourself. | `bool` | `false` | no |
| <a name="input_enable_nat_gateway"></a> [enable\_nat\_gateway](#input\_enable\_nat\_gateway) | Should be true if you want to provision NAT Gateways for each of your private networks | `bool` | `false` | no |
| <a name="input_flow_log_retention_duration"></a> [flow\_log\_retention\_duration](#input\_flow\_log\_retention\_duration) | Log retention duration in days for VCN flow logs. Allowed values: 30, 60, 90, 180, 365 | `number` | `30` | no |
| <a name="input_flow_log_tags"></a> [flow\_log\_tags](#input\_flow\_log\_tags) | Additional freeform tags for the flow log resources | `map(string)` | `{}` | no |
| <a name="input_igw_tags"></a> [igw\_tags](#input\_igw\_tags) | Additional freeform tags for the Internet Gateway | `map(string)` | `{}` | no |
| <a name="input_internet_gateway_route_rules"></a> [internet\_gateway\_route\_rules](#input\_internet\_gateway\_route\_rules) | Additional route rules to add to the Internet Gateway route table. Use symbolic network\_entity\_id values: 'drg', 'internet\_gateway', 'lpg@<key>' | `list(map(string))` | `null` | no |
| <a name="input_intra_acl_tags"></a> [intra\_acl\_tags](#input\_intra\_acl\_tags) | Additional freeform tags for the intra dedicated security list | `map(string)` | `{}` | no |
| <a name="input_intra_dedicated_security_list"></a> [intra\_dedicated\_security\_list](#input\_intra\_dedicated\_security\_list) | Whether to create a dedicated security list for intra subnets and attach it | `bool` | `false` | no |
| <a name="input_intra_inbound_security_rules"></a> [intra\_inbound\_security\_rules](#input\_intra\_inbound\_security\_rules) | Inbound (ingress) security rules for the intra dedicated security list | <pre>list(object({<br/>    protocol    = string<br/>    source      = string<br/>    source_type = optional(string, "CIDR_BLOCK")<br/>    description = optional(string, null)<br/>    stateless   = optional(bool, false)<br/>    tcp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    udp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    icmp_options = optional(object({<br/>      type = number<br/>      code = optional(number, null)<br/>    }), null)<br/>  }))</pre> | <pre>[<br/>  {<br/>    "description": "Allow all inbound traffic",<br/>    "protocol": "all",<br/>    "source": "0.0.0.0/0",<br/>    "source_type": "CIDR_BLOCK"<br/>  }<br/>]</pre> | no |
| <a name="input_intra_outbound_security_rules"></a> [intra\_outbound\_security\_rules](#input\_intra\_outbound\_security\_rules) | Outbound (egress) security rules for the intra dedicated security list | <pre>list(object({<br/>    protocol         = string<br/>    destination      = string<br/>    destination_type = optional(string, "CIDR_BLOCK")<br/>    description      = optional(string, null)<br/>    stateless        = optional(bool, false)<br/>    tcp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    udp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    icmp_options = optional(object({<br/>      type = number<br/>      code = optional(number, null)<br/>    }), null)<br/>  }))</pre> | <pre>[<br/>  {<br/>    "description": "Allow all outbound traffic",<br/>    "destination": "0.0.0.0/0",<br/>    "destination_type": "CIDR_BLOCK",<br/>    "protocol": "all"<br/>  }<br/>]</pre> | no |
| <a name="input_intra_route_table_tags"></a> [intra\_route\_table\_tags](#input\_intra\_route\_table\_tags) | Additional freeform tags for the intra route table | `map(string)` | `{}` | no |
| <a name="input_intra_subnet_defined_tags"></a> [intra\_subnet\_defined\_tags](#input\_intra\_subnet\_defined\_tags) | Additional defined tags for the intra subnets, merged with var.defined\_tags | `map(string)` | `{}` | no |
| <a name="input_intra_subnet_ipv6_prefixes"></a> [intra\_subnet\_ipv6\_prefixes](#input\_intra\_subnet\_ipv6\_prefixes) | Assigns IPv6 intra subnet id based on the Oracle provided /56 prefix base 10 integer (0-255). Must be of equal length to the corresponding IPv4 subnet list. Leave empty to use the default offsets. Only used when enable\_ipv6 = true | `list(number)` | `[]` | no |
| <a name="input_intra_subnet_names"></a> [intra\_subnet\_names](#input\_intra\_subnet\_names) | Explicit display names for intra subnets. If empty, names are generated | `list(string)` | `[]` | no |
| <a name="input_intra_subnet_suffix"></a> [intra\_subnet\_suffix](#input\_intra\_subnet\_suffix) | Suffix to append to intra subnet names | `string` | `"intra"` | no |
| <a name="input_intra_subnet_tags"></a> [intra\_subnet\_tags](#input\_intra\_subnet\_tags) | Additional freeform tags for the intra subnets | `map(string)` | `{}` | no |
| <a name="input_intra_subnet_tags_per_ad"></a> [intra\_subnet\_tags\_per\_ad](#input\_intra\_subnet\_tags\_per\_ad) | Additional freeform tags for the intra subnets where the primary key is the AD name (e.g. "NATD:US-ASHBURN-AD-1") | `map(map(string))` | `{}` | no |
| <a name="input_intra_subnets"></a> [intra\_subnets](#input\_intra\_subnets) | A list of intra subnet CIDR blocks inside the VCN. Each gets a dedicated empty route table (no rules - fully isolated, no NAT/IGW/SGW routes) | `list(string)` | `[]` | no |
| <a name="input_local_peering_gateways"></a> [local\_peering\_gateways](#input\_local\_peering\_gateways) | Map of Local Peering Gateways to attach to the VCN. Key is the LPG name, value is an object with optional peer\_id and route\_table\_id | <pre>map(object({<br/>    peer_id        = optional(string)<br/>    route_table_id = optional(string)<br/>  }))</pre> | `null` | no |
| <a name="input_lockdown_default_security_list"></a> [lockdown\_default\_security\_list](#input\_lockdown\_default\_security\_list) | Whether to remove all default security rules from the VCN Default Security List. Recommended true for security best practice | `bool` | `true` | no |
| <a name="input_name"></a> [name](#input\_name) | Name to be used on all the resources as identifier | `string` | `""` | no |
| <a name="input_nat_eip_names"></a> [nat\_eip\_names](#input\_nat\_eip\_names) | Explicit display name (and Name tag) for the reserved NAT public IP created when nat\_gateway\_public\_ip\_id = "RESERVED". Only the first element is used, since only the first NAT Gateway gets a reserved IP. If empty, the name is generated | `list(string)` | `[]` | no |
| <a name="input_nat_gateway_destination_cidr_block"></a> [nat\_gateway\_destination\_cidr\_block](#input\_nat\_gateway\_destination\_cidr\_block) | Used to pass a custom destination route for private NAT Gateway. If not specified, the default 0.0.0.0/0 is used as a destination route | `string` | `"0.0.0.0/0"` | no |
| <a name="input_nat_gateway_names"></a> [nat\_gateway\_names](#input\_nat\_gateway\_names) | Explicit display names (and Name tags) for the NAT Gateways, by index. If empty, or shorter than the number of NAT Gateways, the remaining names are generated | `list(string)` | `[]` | no |
| <a name="input_nat_gateway_public_ip_id"></a> [nat\_gateway\_public\_ip\_id](#input\_nat\_gateway\_public\_ip\_id) | Controls the public IP attached to the first (or only) NAT Gateway:<br/>  - null (default): OCI assigns an ephemeral public IP automatically.<br/>  - "RESERVED": the module creates a new reserved public IP and attaches it.<br/>    Use this to get a stable, predictable outbound IP (e.g. for firewall allowlisting).<br/>  - "<ocid>": attach an existing reserved public IP by OCID.<br/>Has no effect when enable\_nat\_gateway = false.<br/>When multiple NAT gateways are created, only the first one gets this IP.<br/>Set this when the NAT Gateway is created. OCI cannot change a NAT Gateway's<br/>IP, so changing this later replaces the gateway, which a single apply cannot<br/>do. For a stable IP that survives rebuilding the VCN, pass your own reserved<br/>IP's OCID. | `string` | `null` | no |
| <a name="input_nat_gateway_route_rules"></a> [nat\_gateway\_route\_rules](#input\_nat\_gateway\_route\_rules) | Additional route rules to add to the NAT Gateway route table(s). Use symbolic network\_entity\_id values: 'drg', 'nat\_gateway', 'lpg@<key>' | `list(map(string))` | `null` | no |
| <a name="input_nat_gateway_tags"></a> [nat\_gateway\_tags](#input\_nat\_gateway\_tags) | Additional freeform tags for the NAT Gateways | `map(string)` | `{}` | no |
| <a name="input_one_nat_gateway_per_ad"></a> [one\_nat\_gateway\_per\_ad](#input\_one\_nat\_gateway\_per\_ad) | Should be true if you want one NAT Gateway per availability domain. Requires availability\_domains to be set and single\_nat\_gateway to be false. Has no effect when availability\_domains = [] (regional subnets), since those already span all ADs and a single NAT Gateway is sufficient | `bool` | `false` | no |
| <a name="input_private_acl_tags"></a> [private\_acl\_tags](#input\_private\_acl\_tags) | Additional freeform tags for the private dedicated security list | `map(string)` | `{}` | no |
| <a name="input_private_dedicated_security_list"></a> [private\_dedicated\_security\_list](#input\_private\_dedicated\_security\_list) | Whether to create a dedicated security list for private subnets and attach it | `bool` | `false` | no |
| <a name="input_private_inbound_security_rules"></a> [private\_inbound\_security\_rules](#input\_private\_inbound\_security\_rules) | Inbound (ingress) security rules for the private dedicated security list | <pre>list(object({<br/>    protocol    = string<br/>    source      = string<br/>    source_type = optional(string, "CIDR_BLOCK")<br/>    description = optional(string, null)<br/>    stateless   = optional(bool, false)<br/>    tcp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    udp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    icmp_options = optional(object({<br/>      type = number<br/>      code = optional(number, null)<br/>    }), null)<br/>  }))</pre> | <pre>[<br/>  {<br/>    "description": "Allow all inbound traffic",<br/>    "protocol": "all",<br/>    "source": "0.0.0.0/0",<br/>    "source_type": "CIDR_BLOCK"<br/>  }<br/>]</pre> | no |
| <a name="input_private_outbound_security_rules"></a> [private\_outbound\_security\_rules](#input\_private\_outbound\_security\_rules) | Outbound (egress) security rules for the private dedicated security list | <pre>list(object({<br/>    protocol         = string<br/>    destination      = string<br/>    destination_type = optional(string, "CIDR_BLOCK")<br/>    description      = optional(string, null)<br/>    stateless        = optional(bool, false)<br/>    tcp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    udp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    icmp_options = optional(object({<br/>      type = number<br/>      code = optional(number, null)<br/>    }), null)<br/>  }))</pre> | <pre>[<br/>  {<br/>    "description": "Allow all outbound traffic",<br/>    "destination": "0.0.0.0/0",<br/>    "destination_type": "CIDR_BLOCK",<br/>    "protocol": "all"<br/>  }<br/>]</pre> | no |
| <a name="input_private_route_table_tags"></a> [private\_route\_table\_tags](#input\_private\_route\_table\_tags) | Additional freeform tags for the private route tables | `map(string)` | `{}` | no |
| <a name="input_private_subnet_defined_tags"></a> [private\_subnet\_defined\_tags](#input\_private\_subnet\_defined\_tags) | Additional defined tags for the private subnets, merged with var.defined\_tags | `map(string)` | `{}` | no |
| <a name="input_private_subnet_ipv6_prefixes"></a> [private\_subnet\_ipv6\_prefixes](#input\_private\_subnet\_ipv6\_prefixes) | Assigns IPv6 private subnet id based on the Oracle provided /56 prefix base 10 integer (0-255). Must be of equal length to the corresponding IPv4 subnet list. Leave empty to use the default offsets. Only used when enable\_ipv6 = true | `list(number)` | `[]` | no |
| <a name="input_private_subnet_names"></a> [private\_subnet\_names](#input\_private\_subnet\_names) | Explicit display names for private subnets. If empty, names are generated | `list(string)` | `[]` | no |
| <a name="input_private_subnet_suffix"></a> [private\_subnet\_suffix](#input\_private\_subnet\_suffix) | Suffix to append to private subnet names | `string` | `"private"` | no |
| <a name="input_private_subnet_tags"></a> [private\_subnet\_tags](#input\_private\_subnet\_tags) | Additional freeform tags for the private subnets | `map(string)` | `{}` | no |
| <a name="input_private_subnet_tags_per_ad"></a> [private\_subnet\_tags\_per\_ad](#input\_private\_subnet\_tags\_per\_ad) | Additional freeform tags for the private subnets where the primary key is the AD name (e.g. "NATD:US-ASHBURN-AD-1") | `map(map(string))` | `{}` | no |
| <a name="input_private_subnets"></a> [private\_subnets](#input\_private\_subnets) | A list of private subnet CIDR blocks inside the VCN | `list(string)` | `[]` | no |
| <a name="input_public_acl_tags"></a> [public\_acl\_tags](#input\_public\_acl\_tags) | Additional freeform tags for the public dedicated security list | `map(string)` | `{}` | no |
| <a name="input_public_dedicated_security_list"></a> [public\_dedicated\_security\_list](#input\_public\_dedicated\_security\_list) | Whether to create a dedicated security list for public subnets and attach it (instead of relying solely on the VCN default security list) | `bool` | `false` | no |
| <a name="input_public_inbound_security_rules"></a> [public\_inbound\_security\_rules](#input\_public\_inbound\_security\_rules) | Inbound (ingress) security rules for the public dedicated security list | <pre>list(object({<br/>    protocol    = string<br/>    source      = string<br/>    source_type = optional(string, "CIDR_BLOCK")<br/>    description = optional(string, null)<br/>    stateless   = optional(bool, false)<br/>    tcp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    udp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    icmp_options = optional(object({<br/>      type = number<br/>      code = optional(number, null)<br/>    }), null)<br/>  }))</pre> | <pre>[<br/>  {<br/>    "description": "Allow all inbound traffic",<br/>    "protocol": "all",<br/>    "source": "0.0.0.0/0",<br/>    "source_type": "CIDR_BLOCK"<br/>  }<br/>]</pre> | no |
| <a name="input_public_outbound_security_rules"></a> [public\_outbound\_security\_rules](#input\_public\_outbound\_security\_rules) | Outbound (egress) security rules for the public dedicated security list | <pre>list(object({<br/>    protocol         = string<br/>    destination      = string<br/>    destination_type = optional(string, "CIDR_BLOCK")<br/>    description      = optional(string, null)<br/>    stateless        = optional(bool, false)<br/>    tcp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    udp_options = optional(object({<br/>      min = number<br/>      max = number<br/>    }), null)<br/>    icmp_options = optional(object({<br/>      type = number<br/>      code = optional(number, null)<br/>    }), null)<br/>  }))</pre> | <pre>[<br/>  {<br/>    "description": "Allow all outbound traffic",<br/>    "destination": "0.0.0.0/0",<br/>    "destination_type": "CIDR_BLOCK",<br/>    "protocol": "all"<br/>  }<br/>]</pre> | no |
| <a name="input_public_route_table_tags"></a> [public\_route\_table\_tags](#input\_public\_route\_table\_tags) | Additional freeform tags for the public route table | `map(string)` | `{}` | no |
| <a name="input_public_subnet_defined_tags"></a> [public\_subnet\_defined\_tags](#input\_public\_subnet\_defined\_tags) | Additional defined tags for the public subnets, merged with var.defined\_tags | `map(string)` | `{}` | no |
| <a name="input_public_subnet_ipv6_prefixes"></a> [public\_subnet\_ipv6\_prefixes](#input\_public\_subnet\_ipv6\_prefixes) | Assigns IPv6 public subnet id based on the Oracle provided /56 prefix base 10 integer (0-255). Must be of equal length to the corresponding IPv4 subnet list. Leave empty to use the default offsets. Only used when enable\_ipv6 = true | `list(number)` | `[]` | no |
| <a name="input_public_subnet_names"></a> [public\_subnet\_names](#input\_public\_subnet\_names) | Explicit display names for public subnets. If empty, names are generated | `list(string)` | `[]` | no |
| <a name="input_public_subnet_suffix"></a> [public\_subnet\_suffix](#input\_public\_subnet\_suffix) | Suffix to append to public subnet names | `string` | `"public"` | no |
| <a name="input_public_subnet_tags"></a> [public\_subnet\_tags](#input\_public\_subnet\_tags) | Additional freeform tags for the public subnets | `map(string)` | `{}` | no |
| <a name="input_public_subnet_tags_per_ad"></a> [public\_subnet\_tags\_per\_ad](#input\_public\_subnet\_tags\_per\_ad) | Additional freeform tags for the public subnets where the primary key is the AD name (e.g. "NATD:US-ASHBURN-AD-1") | `map(map(string))` | `{}` | no |
| <a name="input_public_subnets"></a> [public\_subnets](#input\_public\_subnets) | A list of public subnet CIDR blocks inside the VCN | `list(string)` | `[]` | no |
| <a name="input_secondary_cidr_blocks"></a> [secondary\_cidr\_blocks](#input\_secondary\_cidr\_blocks) | List of secondary IPv4 CIDR blocks to associate with the VCN | `list(string)` | `[]` | no |
| <a name="input_service_gateway_tags"></a> [service\_gateway\_tags](#input\_service\_gateway\_tags) | Additional freeform tags for the Service Gateway | `map(string)` | `{}` | no |
| <a name="input_single_nat_gateway"></a> [single\_nat\_gateway](#input\_single\_nat\_gateway) | Should be true if you want to provision a single shared NAT Gateway across all private networks | `bool` | `false` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | A map of freeform tags to add to all resources | `map(string)` | `{}` | no |
| <a name="input_vcn_cidr_block"></a> [vcn\_cidr\_block](#input\_vcn\_cidr\_block) | The primary IPv4 CIDR block for the VCN | `string` | `"10.0.0.0/16"` | no |
| <a name="input_vcn_dns_label"></a> [vcn\_dns\_label](#input\_vcn\_dns\_label) | A DNS label for the VCN. When null and enable\_dns\_hostnames is true, derived from var.name. Set to empty string to disable DNS | `string` | `null` | no |
| <a name="input_vcn_tags"></a> [vcn\_tags](#input\_vcn\_tags) | Additional freeform tags for the VCN | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_availability_domain_names"></a> [availability\_domain\_names](#output\_availability\_domain\_names) | Resolved availability domain names for the ADs specified in var.availability\_domains |
| <a name="output_availability_domains"></a> [availability\_domains](#output\_availability\_domains) | The availability domain numbers passed to this module |
| <a name="output_database_route_table_ids"></a> [database\_route\_table\_ids](#output\_database\_route\_table\_ids) | List of OCIDs of the dedicated database route tables (one per NAT GW when one\_nat\_gateway\_per\_ad=true) |
| <a name="output_database_security_list_id"></a> [database\_security\_list\_id](#output\_database\_security\_list\_id) | The OCID of the dedicated database security list (null if not created) |
| <a name="output_database_subnet_objects"></a> [database\_subnet\_objects](#output\_database\_subnet\_objects) | A list of all database subnet objects (full attributes) |
| <a name="output_database_subnets"></a> [database\_subnets](#output\_database\_subnets) | List of OCIDs of database subnets |
| <a name="output_database_subnets_cidr_blocks"></a> [database\_subnets\_cidr\_blocks](#output\_database\_subnets\_cidr\_blocks) | List of CIDR blocks of database subnets |
| <a name="output_database_subnets_ipv6_cidr_blocks"></a> [database\_subnets\_ipv6\_cidr\_blocks](#output\_database\_subnets\_ipv6\_cidr\_blocks) | List of IPv6 CIDR blocks of database subnets |
| <a name="output_default_dhcp_options_id"></a> [default\_dhcp\_options\_id](#output\_default\_dhcp\_options\_id) | The OCID of the VCN default DHCP options |
| <a name="output_default_route_table_id"></a> [default\_route\_table\_id](#output\_default\_route\_table\_id) | The OCID of the VCN default route table |
| <a name="output_default_security_list_id"></a> [default\_security\_list\_id](#output\_default\_security\_list\_id) | The OCID of the VCN default security list |
| <a name="output_dhcp_options_id"></a> [dhcp\_options\_id](#output\_dhcp\_options\_id) | The OCID of the custom DHCP options set created by this module. Null when enable\_dhcp\_options = false |
| <a name="output_flow_log_group_ids"></a> [flow\_log\_group\_ids](#output\_flow\_log\_group\_ids) | Map of subnet type to flow log group OCID |
| <a name="output_flow_log_ids"></a> [flow\_log\_ids](#output\_flow\_log\_ids) | Map of subnet key to flow log OCID |
| <a name="output_internet_gateway_all_attributes"></a> [internet\_gateway\_all\_attributes](#output\_internet\_gateway\_all\_attributes) | All attributes of the created Internet Gateway (full object, auto-updating) |
| <a name="output_internet_gateway_id"></a> [internet\_gateway\_id](#output\_internet\_gateway\_id) | The OCID of the Internet Gateway |
| <a name="output_intra_route_table_id"></a> [intra\_route\_table\_id](#output\_intra\_route\_table\_id) | The OCID of the intra (isolated) route table |
| <a name="output_intra_security_list_id"></a> [intra\_security\_list\_id](#output\_intra\_security\_list\_id) | The OCID of the dedicated intra security list (null if not created) |
| <a name="output_intra_subnet_objects"></a> [intra\_subnet\_objects](#output\_intra\_subnet\_objects) | A list of all intra subnet objects (full attributes) |
| <a name="output_intra_subnets"></a> [intra\_subnets](#output\_intra\_subnets) | List of OCIDs of intra subnets |
| <a name="output_intra_subnets_cidr_blocks"></a> [intra\_subnets\_cidr\_blocks](#output\_intra\_subnets\_cidr\_blocks) | List of CIDR blocks of intra subnets |
| <a name="output_intra_subnets_ipv6_cidr_blocks"></a> [intra\_subnets\_ipv6\_cidr\_blocks](#output\_intra\_subnets\_ipv6\_cidr\_blocks) | List of IPv6 CIDR blocks of intra subnets |
| <a name="output_local_peering_gateway_all_attributes"></a> [local\_peering\_gateway\_all\_attributes](#output\_local\_peering\_gateway\_all\_attributes) | All attributes of created Local Peering Gateways (full objects, auto-updating) |
| <a name="output_local_peering_gateway_ids"></a> [local\_peering\_gateway\_ids](#output\_local\_peering\_gateway\_ids) | Map of LPG name to OCID for all created Local Peering Gateways |
| <a name="output_name"></a> [name](#output\_name) | The name specified as argument to this module |
| <a name="output_nat_gateway_all_attributes"></a> [nat\_gateway\_all\_attributes](#output\_nat\_gateway\_all\_attributes) | All attributes of created NAT Gateways (full objects, auto-updating) |
| <a name="output_nat_ids"></a> [nat\_ids](#output\_nat\_ids) | List of OCIDs of NAT Gateways |
| <a name="output_nat_public_ips"></a> [nat\_public\_ips](#output\_nat\_public\_ips) | List of public IP addresses of NAT Gateways |
| <a name="output_nat_reserved_public_ip_id"></a> [nat\_reserved\_public\_ip\_id](#output\_nat\_reserved\_public\_ip\_id) | OCID of the reserved public IP created for the NAT Gateway (null when nat\_gateway\_public\_ip\_id != 'RESERVED') |
| <a name="output_private_route_table_all_attributes"></a> [private\_route\_table\_all\_attributes](#output\_private\_route\_table\_all\_attributes) | Attributes of the private route tables, excluding route\_rules (a deprecated attribute lives inside it - see comment in source) |
| <a name="output_private_route_table_ids"></a> [private\_route\_table\_ids](#output\_private\_route\_table\_ids) | List of OCIDs of the route tables used by private subnets: one per NAT Gateway, or the Service Gateway route table (create\_private\_service\_gateway\_route) |
| <a name="output_private_security_list_id"></a> [private\_security\_list\_id](#output\_private\_security\_list\_id) | The OCID of the dedicated private security list (null if not created) |
| <a name="output_private_subnet_objects"></a> [private\_subnet\_objects](#output\_private\_subnet\_objects) | A list of all private subnet objects (full attributes) |
| <a name="output_private_subnets"></a> [private\_subnets](#output\_private\_subnets) | List of OCIDs of private subnets |
| <a name="output_private_subnets_cidr_blocks"></a> [private\_subnets\_cidr\_blocks](#output\_private\_subnets\_cidr\_blocks) | List of CIDR blocks of private subnets |
| <a name="output_private_subnets_ipv6_cidr_blocks"></a> [private\_subnets\_ipv6\_cidr\_blocks](#output\_private\_subnets\_ipv6\_cidr\_blocks) | List of IPv6 CIDR blocks of private subnets |
| <a name="output_public_route_table_all_attributes"></a> [public\_route\_table\_all\_attributes](#output\_public\_route\_table\_all\_attributes) | Attributes of the Internet Gateway route table, excluding route\_rules (a deprecated attribute lives inside it - see comment in source) |
| <a name="output_public_route_table_id"></a> [public\_route\_table\_id](#output\_public\_route\_table\_id) | The OCID of the Internet Gateway route table (used by public subnets) |
| <a name="output_public_security_list_id"></a> [public\_security\_list\_id](#output\_public\_security\_list\_id) | The OCID of the dedicated public security list (null if not created) |
| <a name="output_public_subnet_objects"></a> [public\_subnet\_objects](#output\_public\_subnet\_objects) | A list of all public subnet objects (full attributes) |
| <a name="output_public_subnets"></a> [public\_subnets](#output\_public\_subnets) | List of OCIDs of public subnets |
| <a name="output_public_subnets_cidr_blocks"></a> [public\_subnets\_cidr\_blocks](#output\_public\_subnets\_cidr\_blocks) | List of CIDR blocks of public subnets |
| <a name="output_public_subnets_ipv6_cidr_blocks"></a> [public\_subnets\_ipv6\_cidr\_blocks](#output\_public\_subnets\_ipv6\_cidr\_blocks) | List of IPv6 CIDR blocks of public subnets |
| <a name="output_service_gateway_all_attributes"></a> [service\_gateway\_all\_attributes](#output\_service\_gateway\_all\_attributes) | All attributes of the created Service Gateway (full object, auto-updating) |
| <a name="output_service_gateway_id"></a> [service\_gateway\_id](#output\_service\_gateway\_id) | The OCID of the Service Gateway (OCI-specific) |
| <a name="output_vcn_all_attributes"></a> [vcn\_all\_attributes](#output\_vcn\_all\_attributes) | All attributes of the created VCN (full object, auto-updating) |
| <a name="output_vcn_cidr_block"></a> [vcn\_cidr\_block](#output\_vcn\_cidr\_block) | The primary CIDR block of the VCN |
| <a name="output_vcn_cidr_blocks"></a> [vcn\_cidr\_blocks](#output\_vcn\_cidr\_blocks) | All CIDR blocks (primary + secondary) of the VCN |
| <a name="output_vcn_dns_label"></a> [vcn\_dns\_label](#output\_vcn\_dns\_label) | The DNS label of the VCN |
| <a name="output_vcn_id"></a> [vcn\_id](#output\_vcn\_id) | The OCID of the VCN |
| <a name="output_vcn_ipv6_cidr_blocks"></a> [vcn\_ipv6\_cidr\_blocks](#output\_vcn\_ipv6\_cidr\_blocks) | The IPv6 CIDR blocks assigned to the VCN |
<!-- END_TF_DOCS -->
