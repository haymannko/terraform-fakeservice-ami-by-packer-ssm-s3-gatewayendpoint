# AMI by packer + AWS SSM Session Manager + S3 Gateway Endpoint Demo + Route 53 Private Hosted Zone

## Overview

This repository demonstrates how to set up AWS Systems Manager Session Manager for secure shell access to private EC2 instances without requiring SSH keys, bastion hosts, or direct internet connectivity. The infrastructure is built using Terraform and showcases best practices for secure, private instance management in AWS.

### For Packer

### Run below command to Install packer plugin
```packer plugins install github.com/hashicorp/amazon```
```
Installed plugin github.com/hashicorp/amazon v1.8.4 in "/home/thuthu/.config/packer/plugins/github.com/hashicorp/amazon/packer-plugin-amazon_v1.8.4_x5.0_linux_amd64"
```

### Run below command to verify
```packer plugins installed```

### Expected Output
```
/home/thuthu/.config/packer/plugins/github.com/hashicorp/amazon/packer-plugin-amazon_v1.8.4_x5.0_linux_amd64
```

### Build Packer Image
```
packer build -var-file="variables.pkrvars.hcl" .
```

## What This Repository Is About

This project provides a complete infrastructure-as-code solution for:

- **Secure Remote Access**: Connect to private EC2 instances using AWS Session Manager without exposing them to the internet
- **Zero Trust Architecture**: No SSH keys, no bastion hosts, no direct internet access required
- **Custom AMI Integration**: Builds reproducible custom AMIs with HashiCorp Packer (pre-configuring services, systemd units, and SSM Agent handling) and demonstrates how to install or retain SSM Agent on custom AMIs
- **Private Service Discovery (Route 53 Private Hosted Zone)**: Resolves internal service domain names (such as `profile.helloworld.io`, `account.helloworld.io`, and `statement.helloworld.io`) privately to instance IPs within associated VPCs without relying on public DNS
- **VPC Endpoints**: Private connectivity to AWS services without internet gateway dependency
- **S3 Gateway Endpoint**: Cost-effective S3 access for downloading SSM Agent packages

## High Level Architecture
- VPC Interface Endpoints and S3 Gateway Endpoints work differently:
  - Interface Endpoints use AWS PrivateLink to communicate with AWS services
  - Interface Endpoints create network interfaces in your subnets and use AWS PrivateLink
  - S3 Gateway Endpoint routes traffic directly to S3 buckets via route table entries, not through a centralized endpoint
  - S3 Gateway Endpoint works through route table entries to direct S3 traffic through AWS backbone
- **Custom AMIs with HashiCorp Packer**:
  - Uses Packer (`amazon-ebs` on Ubuntu Noble 24.04) to bake service binaries, `systemd` configurations, environment variables (`LISTEN_ADDR`, `MESSAGE`, `UPSTREAM_URIS`), and AMI tags consistently across service images
  - Supports service-specific provisioning (such as removing `amazon-ssm-agent` only on targeted builds while keeping it on others) and lets Terraform reference the built AMIs via `data "aws_ami"` or a Packer manifest
- **Route 53 Private Hosted Zone**:
  - Hosts internal DNS records (`A` records) mapping service names to private EC2 IP addresses for fakeservice service-to-service communication (e.g., `profile` -> `account` -> `statement`)
  - Associates with the target VPCs (including cross-region VPC associations when `enableDnsHostnames` and `enableDnsSupport` are enabled) so private instances can resolve internal hostnames over AWS DNS


![alt text](images/route53-packer.png
)

```
┌───────────────────────────────────────────────────────────────┐
│                        AWS Region (ap-southeast-1)            │
│                                                               │
│  ┌────────────────────────────────────────────────────────┐   │
│  │                    VPC (10.0.0.0/16)                   │   │
│  │                                                        │   │
│  │  ┌─────────────────┐  ┌─────────────────┐              │   │
│  │  │ Private Subnet  │  │ Private Subnet  │              │   │
│  │  │   10.0.253.0/24 │  │   10.0.254.0/24 │              │   │
│  │  │                 │  │                 │              │   │
│  │  │ ┌─────────────┐ │  │ ┌─────────────┐ │              │   │
│  │  │ │EC2 Instance │ │  │ │EC2 Instance │ │              │   │
│  │  │ │(Custom AMI) │ │  │ │(Ubuntu 24.04)││              │   │
│  │  │ │SSM Agent    │ │  │ │SSM Agent    │ │              │   │
│  │  │ └─────────────┘ │  │ └─────────────┘ │              │   │
│  │  └─────────────────┘  └─────────────────┘              │   │
│  │           │                     │                      │   │
│  │           └─────────┬───────────┘                      │   │
│  │                     │                                  │   │
│  │                     ▼                                  │   │
│  │  ┌─────────────────────────────────────────────────┐   │   │
│  │  │          Interface VPC Endpoints                │───┼───┼─▶ ┌────────────────┐
│  │  │         (AWS PrivateLink)                       │   │   │   │ AWS PrivateLink│
│  │  │  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐│   │   │   │                │
│  │  │  │     SSM     │ │ SSM Messages│ │EC2 Messages ││   │   │   │ ┌─────────────┐│
│  │  │  │  Interface  │ │  Interface  │ │  Interface  ││   │   │   │ │    SSM      ││
│  │  │  │  Endpoint   │ │  Endpoint   │ │  Endpoint   ││   │   │   │ │   Service   ││
│  │  │  └─────────────┘ └─────────────┘ └─────────────┘│   │   │   │ │             ││
│  │  └─────────────────────────────────────────────────┘   │   │   │ └─────────────┘│
│  │                                                        │   │   └────────────────┘
│  │                                                        │   │            │
│  │  ┌─────────────────────────────────────────────────┐   │   │            ▼
│  │  │            Route Tables                         │   │   │   ┌────────────────┐
│  │  │      (S3 Gateway Endpoint Routes)               │   │   │   │  User's Laptop │
│  │  │                                                 │   │   │   │  AWS CLI +     │
│  │  │  Private Route Tables:                          │   │   │   │  Session Mgr   │
│  │  │  • 10.0.253.0/24                                │   │   │   │  Plugin        │
│  │  │  • 10.0.254.0/24                                │   │   │   └────────────────┘
│  │  │  • 10.0.255.0/24                                │   │   │
│  │  │                                                 │   │   │
│  │  │          ┌─────────────┐                        │   │   │
│  │  │          │ S3 Gateway  │                        │   │   │   ┌─────────────┐
│  │  │          │   Routes    │────────────────────────┼───┼───┼─▶ │ S3 Buckets  │
│  │  │          └─────────────┘                        │   │   │   │             │
│  │  └─────────────────────────────────────────────────┘   │   │   │ (Direct     │
│  └────────────────────────────────────────────────────────┘   │   │  Routing)   │
└───────────────────────────────────────────────────────────────┘   └─────────────┘

```

## Terraform Resources

### Core Infrastructure

- **VPC and Networking**
  - `aws_vpc.frontend_vpc` - Main VPC with DNS support enabled
  - `aws_subnet.frontend_private_subnet01/02/03` - Private subnets across AZs
  - `aws_route_table.frontend_private_rtb01/02/03` - Route tables for private subnets

### IAM and Security

- **IAM Resources**
  - `aws_iam_role.session_manager_role` - EC2 service role for Session Manager
  - `aws_iam_role_policy_attachment.session_manager_policy` - AmazonSSMManagedInstanceCore policy
  - `aws_iam_instance_profile.session_manager_profile` - Instance profile for EC2

- **Security Groups**
  - `aws_security_group.session_manager_sg` - Security group for EC2 instances
  - `aws_security_group.vpc_endpoint_sg` - Security group for VPC endpoints
  - Egress rules for HTTPS (443) and HTTP (80) traffic

### VPC Endpoints

- **Interface Endpoints (AWS PrivateLink)**
  - `aws_vpc_endpoint.ssm` - SSM service endpoint
  - `aws_vpc_endpoint.ssm_messages` - SSM messages endpoint  
  - `aws_vpc_endpoint.ec2_messages` - EC2 messages endpoint
  - These create ENIs in your subnets and use AWS PrivateLink for secure communication

- **Gateway Endpoint (Route Table Integration)**
  - `aws_vpc_endpoint.s3_gateway` - S3 gateway endpoint for cost-effective S3 access
  - This adds routes to your route tables directing S3 traffic to AWS backbone

### EC2 Instances

- **Instance 01** (`aws_instance.frontend_private_instance01`)
  - Custom AMI without pre-installed SSM Agent
  - User data script installs SSM Agent
  - Demonstrates manual SSM Agent installation

- **Instance 02** (`aws_instance.frontend_private_instance02`)
  - Ubuntu 24.04 LTS with pre-installed SSM Agent
  - Ready-to-use Session Manager connectivity

- **Instance 03** (`aws_instance.frontend_private_instance03`)
  - Amazon Linux 2 with pre-installed SSM Agent
  - Alternative Linux distribution example

### Route 53 Private Hosted Zone
  - Hosted Zone(`aws_route53_zone.main`)
  - Profile Record(`aws_route53_record.profile`)
  - Account Record(`aws_route53_record.account`)
  - Statement Record(`aws_route53_record.statement`)

### AMI Resources

- **Data Sources**
  - `data.aws_ami.fe_private_instance1_ami` - Custom AMI lookup # baked by packer
  - `data.aws_ami.fe_private_instance2_ami` - Custom AMI lookup # baked by packer
  - `data.aws_ami.fe_private_instance3_ami` - Custom AMI lookup # baked by packer

## Key Features

### 1. **Private Instance Access**
- No SSH keys required
- No bastion host needed
- No direct internet connectivity
- IAM-based access control

### 2. **Custom AMI Support (Baked by Packer)**
- Custom AMIs baked with HashiCorp Packer (`amazon-ebs`) pre-configuring application binaries, `systemd` services, and environment variables (`LISTEN_ADDR`, `MESSAGE`, `UPSTREAM_URIS`)
- Supports selective SSM Agent handling across builds (such as removing `amazon-ssm-agent` on targeted builds to test installation/recovery) alongside automated SSM Agent installation via user data
- S3 Gateway Endpoint for package downloads

### 3. **Private DNS & Service Discovery (Route 53 Private Hosted Zone)**
- Private hosted zone (`helloworld.io`) with internal `A` records for service endpoints (`profile.helloworld.io`, `account.helloworld.io`, `statement.helloworld.io`)
- VPC association support (including cross-region VPC associations when DNS hostnames and DNS support are enabled)
- Private name resolution strictly within associated VPCs without public DNS exposure

### 4. **Cost Optimization**
- S3 Gateway Endpoint (no data transfer charges)
- Interface endpoints only where necessary
- Minimal security group rules

### 5. **Security Best Practices**
- Least privilege IAM policies
- Private subnets with no internet gateway
- VPC endpoints for AWS service communication
- Security group restrictions



1. **Deploy Infrastructure**
  ```bash
   # in amis directory
   packer init .
   packer fmt .
   packer validate .
   packer build .
   ```

   ```bash
   terraform init
   terraform plan
   terraform validate
   terraform apply --auto-approve
   terraform state list
   ```

2. **Connect to Instances**
   ```bash
   # Get instance IDs from Terraform output
   terraform output instance_ids
   
   # Connect using Session Manager
   aws ssm start-session --target i-0f1f4f8508a361118

   #ssm-agent status
   sudo systemctl status amazon-ssm-agent

   ### systemd service
   sudo systemctl status profile.service
   ```

## Prerequisites

- AWS CLI configured with appropriate permissions
- Session Manager plugin installed locally
- Terraform >= 1.12.0
- HashiCorp Packer installed (with the `amazon` plugin initialized)
- IAM permissions for EC2, SSM, VPC, S3, and Route 53 (including hosted zone management, record sets, and VPC associations)

## Clean Up

```bash
terraform destroy --auto-approve
```

This will remove all created resources and associated costs.

## Note
 - for window, need to fix in /etc/hosts
 ```
 127.0.0.1 profile.helloworld.io:9091
 127.0.0.1 ip-10-0-253-150.ap-northeast-3.compute.internal
 myIP profile.helloworld.io:9091
 myIP ip-10-0-253-150.ap-northeast-3.compute.internal
 ```
 - in cmd command prompt
 ```
 ipconfig /flushdns
 ```
 - for background run
 ```
 nohup aws ssm start-session --target i-0a5c2c8a03f77d64f --region ap-northeast-3 --document-name AWS-StartPortForwardingSession --parameters '{"portNumber":["9091"],"localPortNumber":["9091"]}' > /dev/null 2>&1 &
 ```

 ###

 ![alt text](images/image-1.png)
 ###
 ![alt text](images/image-2.png)
 ###
 ![alt text](images/image-3.png)
 ###
 ![alt text](images/image-4.png)
 ###
 ![alt text](images/image-5.png)
 ###
 ![alt text](images/image.png)