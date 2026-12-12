# NAT Gateway Terraform Module

## Overview

This reusable Terraform module provisions public AWS NAT Gateways and their associated Elastic IP addresses.

It provides outbound IPv4 internet connectivity for private application instances.

## Supported Modes

| Mode | Description |
|---|---|
| disabled | No NAT Gateways are created |
| single | One NAT Gateway in a selected public subnet |
| per_az | One NAT Gateway per supplied public subnet |

## Resources

- Elastic IP allocations
- Public NAT Gateways
- Terraform configuration validation

## Usage

```hcl
module "nat" {
  source = "../../modules/nat-gateway"

  project_name = "multi-environment-deployment"
  environment  = "prod"

  public_subnet_ids = module.subnet.public_subnet_ids

  nat_gateway_mode      = "single"
  single_nat_subnet_key = "public-1"

  depends_on = [module.igw]
}
```

## Outputs

- NAT Gateway IDs
- NAT Gateway public IP addresses
- Elastic IP allocation IDs
- NAT Gateway subnet IDs
- NAT Gateway count
- NAT Gateway deployment mode

## Dependencies

The caller must provide public subnets, an attached Internet Gateway and appropriate public routing.

Private route tables must route outbound IPv4 internet traffic through the corresponding NAT Gateway.

## Cost and Availability

Single NAT mode reduces fixed infrastructure costs but introduces a shared outbound connectivity dependency.

Per-AZ mode provides better Availability Zone independence when private routes use the corresponding local NAT Gateway.

NAT Gateway hourly charges, public IPv4 charges and data processing charges may apply.
