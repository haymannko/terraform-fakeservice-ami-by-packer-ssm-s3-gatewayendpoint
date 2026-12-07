packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = ">= 1.8.4"
    }
  }
}

variable "owner" {
  type        = string
  description = "Owner prefix used in AMI names and tags"
  default     = "haymann"
}

variable "aws_region" {
  type        = string
  description = "AWS region where AMIs are built"
  default     = "ap-northeast-3"
}

variable "aws_instance_type" {
  type        = string
  description = "EC2 instance type used to build the AMI"
  default     = "t3.micro"
}

source "amazon-ebs" "profile" {
  ami_name      = "${var.owner}-ubuntu-profile-fake-service-{{timestamp}}"
  region        = var.aws_region
  instance_type = var.aws_instance_type
  # ami_groups = ["all"] # makes AMI public

  tags = {
    Name    = "${var.owner}-ubuntu-profile-fake-service"
    Service = "profile"
  }

  source_ami_filter {
    filters = {
      virtualization-type = "hvm"
      name                = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
      root-device-type    = "ebs"
    }
    owners      = ["099720109477"]
    most_recent = true
  }

  communicator = "ssh"
  ssh_username = "ubuntu"
}

source "amazon-ebs" "account" {
  ami_name      = "${var.owner}-ubuntu-account-fake-service-{{timestamp}}"
  region        = var.aws_region
  instance_type = var.aws_instance_type
  # ami_groups = ["all"] # makes AMI public

  tags = {
    Name    = "${var.owner}-ubuntu-account-fake-service"
    Service = "account"
  }

  source_ami_filter {
    filters = {
      virtualization-type = "hvm"
      name                = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
      root-device-type    = "ebs"
    }
    owners      = ["099720109477"]
    most_recent = true
  }

  communicator = "ssh"
  ssh_username = "ubuntu"
}

source "amazon-ebs" "statement" {
  ami_name      = "${var.owner}-ubuntu-statement-fake-service-{{timestamp}}"
  region        = var.aws_region
  instance_type = var.aws_instance_type
  # ami_groups = ["all"] # makes AMI public

  tags = {
    Name    = "${var.owner}-ubuntu-statement-fake-service"
    Service = "statement"
  }

  source_ami_filter {
    filters = {
      virtualization-type = "hvm"
      name                = "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
      root-device-type    = "ebs"
    }
    owners      = ["099720109477"]
    most_recent = true
  }

  communicator = "ssh"
  ssh_username = "ubuntu"
}

build {
  sources = [
    "source.amazon-ebs.profile",
    "source.amazon-ebs.account",
    "source.amazon-ebs.statement"
  ]

  provisioner "shell" {
    execute_command = "sudo -E bash '{{ .Path }}'"
    inline = [
      "set -euo pipefail",
      "sleep 10",
      "if [ \"${source.name}\" = \"profile\" ]; then",
      "  snap remove amazon-ssm-agent || true",
      "fi",
      "apt-get update -y",
      "DEBIAN_FRONTEND=noninteractive apt-get install -y curl unzip ca-certificates",
      "curl -fsSL -o /tmp/fake_service_linux_amd64.zip https://github.com/nicholasjackson/fake-service/releases/download/v0.26.2/fake_service_linux_amd64.zip",
      "unzip -o /tmp/fake_service_linux_amd64.zip -d /tmp/fake-service-extract",
      "BIN_PATH=$(find /tmp/fake-service-extract -type f -name 'fake-service' | head -n 1)",
      "[ -n \"$BIN_PATH\" ]",
      "install -m 0755 \"$BIN_PATH\" /usr/local/bin/${source.name}-service",
      "rm -rf /tmp/fake_service_linux_amd64.zip /tmp/fake-service-extract"
    ]
  }

  provisioner "shell" {
    execute_command = "sudo -E bash '{{ .Path }}'"
    inline = [
      "set -euo pipefail",
      "if [ \"${source.name}\" = \"profile\" ]; then",
      "  cat <<'EOF' > /etc/systemd/system/profile.service",
      "[Unit]",
      "Description=profile-instance-01",
      "After=network-online.target",
      "Wants=network-online.target",
      "",
      "[Service]",
      "Type=simple",
      "Environment=\"LISTEN_ADDR=0.0.0.0:9091\"",
      "Environment=\"NAME=profile-instance-01\"",
      "Environment=\"MESSAGE=HelloCloudBank | Retail Banking | profile Instance 01\"",
      "Environment=\"UPSTREAM_URIS=http://account.helloworld.io:9092\"",
      "ExecStart=/usr/local/bin/profile-service",
      "User=ubuntu",
      "Group=ubuntu",
      "Restart=always",
      "RestartSec=5",
      "",
      "[Install]",
      "WantedBy=multi-user.target",
      "EOF",
      "  systemctl daemon-reload",
      "  systemctl enable profile.service",
      "elif [ \"${source.name}\" = \"account\" ]; then",
      "  cat <<'EOF' > /etc/systemd/system/account.service",
      "[Unit]",
      "Description=account-instance-01",
      "After=network-online.target",
      "Wants=network-online.target",
      "",
      "[Service]",
      "Type=simple",
      "Environment=\"LISTEN_ADDR=0.0.0.0:9092\"",
      "Environment=\"NAME=account-instance-01\"",
      "Environment=\"MESSAGE=HelloCloudBank | Retail Banking | account Instance 01\"",
      "Environment=\"UPSTREAM_URIS=http://statement.helloworld.io:9093\"",
      "ExecStart=/usr/local/bin/account-service",
      "User=ubuntu",
      "Group=ubuntu",
      "Restart=always",
      "RestartSec=5",
      "",
      "[Install]",
      "WantedBy=multi-user.target",
      "EOF",
      "  systemctl daemon-reload",
      "  systemctl enable account.service",
      "elif [ \"${source.name}\" = \"statement\" ]; then",
      "  cat <<'EOF' > /etc/systemd/system/statement.service",
      "[Unit]",
      "Description=statement-instance-01",
      "After=network-online.target",
      "Wants=network-online.target",
      "",
      "[Service]",
      "Type=simple",
      "Environment=\"LISTEN_ADDR=0.0.0.0:9093\"",
      "Environment=\"NAME=statement-instance-01\"",
      "Environment=\"MESSAGE=HelloCloudBank | Retail Banking | statement Instance 01\"",
      "ExecStart=/usr/local/bin/statement-service",
      "User=ubuntu",
      "Group=ubuntu",
      "Restart=always",
      "RestartSec=5",
      "",
      "[Install]",
      "WantedBy=multi-user.target",
      "EOF",
      "  systemctl daemon-reload",
      "  systemctl enable statement.service",
      "fi"
    ]
  }
}
