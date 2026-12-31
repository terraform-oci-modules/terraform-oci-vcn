# Changelog

All notable changes to this project will be documented in this file.

## [0.10.1](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.10.0...v0.10.1) (2026-12-31)

### Bug Fixes

* Check the private service gateway route input on the VCN ([#11](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/11)) ([50ad615](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/50ad615b893b0f173086dd6b88eb9056f8e75feb))

## [0.10.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.9.0...v0.10.0) (2026-12-28)

### Features

* Add an opt-in service gateway route for private subnets without NAT ([#10](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/10)) ([8abaa54](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/8abaa546f783e8358caa56acba399505a4974843))

## [0.9.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.8.1...v0.9.0) (2026-12-21)

### Features

* Add NAT gateway names and a toggle for the public default route ([#7](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/7)) ([64942f1](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/64942f11bf9156e8a341449774c4b736a886fd49))

## [0.8.1](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.8.0...v0.8.1) (2026-11-12)

### Bug Fixes

* Republish 0.8.0 so the Terraform Registry can download it ([#6](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/6)) ([077f5d4](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/077f5d4bc6893a27a4d5b162fb49d524db94b426))

## [0.8.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.7.2...v0.8.0) (2026-10-18)

### Features

* Choose subnet IPv6 prefixes and fix turning NAT, DHCP options or security lists off ([#5](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/5)) ([51b8566](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/51b85666a84cc67ca303e701b9b35f834886c769))

## [0.7.2](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.7.1...v0.7.2) (2026-08-16)

### Bug Fixes

* Exclude deprecated route_rules from route table outputs ([6a3260f](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/6a3260f5420bf5d17beb324715dc730df8e0f7d8))

## [0.7.1](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.7.0...v0.7.1) (2026-08-16)

### Bug Fixes

* Bump required_version to 1.7, add free mock_provider unit tests ([7805062](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/78050622c6a0ed5514adf4f4b66acfd50e837126))

## [0.7.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.6.0...v0.7.0) (2026-08-08)

### Features

* Rename availability domain and OCI-only outputs for clarity ([#2](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/2)) ([a149191](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/a1491914a7bb12b3350b036cc4a5231a3c4b41d1))

## [0.6.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.5.0...v0.6.0) (2026-08-03)

### Features

* Scaffold examples/issues for bug regression tests ([#1](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/1)) ([e09a92d](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/e09a92da68645a9722da4e5e8fcd470bd35a68ee))

## [0.5.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.4.0...v0.5.0) (2026-05-26)

### Features

* rename variables, consolidate tests, and harden CI ([19df0f2](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/19df0f296550cca2f4b7676909517373fc450172))

## [0.4.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.3.0...v0.4.0) (2026-05-10)

### Features

* support 365-day flow log retention and fix release history ([43e8fc9](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/43e8fc9df176c1e3d54fc5aa4ab905ace26b6b9d))

## [0.3.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.2.0...v0.3.0) (2026-05-09)

### Features

* Add diagrams for all examples and fix code/doc accuracy ([#2](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/2)) ([152d452](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/152d4520a476c7642000ebe29b1b58a0f24a1157))

## [0.2.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.1.0...v0.2.0) (2026-03-02)

### Features

* Align variable names with terraform-aws-modules/vpc/aws interface ([#1](https://github.com/terraform-oci-modules/terraform-oci-vcn/issues/1)) ([24e2305](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/24e230528fe691e4283d9f8b5f3e0ae5c2a1a00b))

## [0.1.0](https://github.com/terraform-oci-modules/terraform-oci-vcn/compare/v0.0.0...v0.1.0) (2026-03-01)

### Features

* initial implementation ([4d86fc3](https://github.com/terraform-oci-modules/terraform-oci-vcn/commit/4d86fc3eb75195893325886a726368acbf8980e0))
