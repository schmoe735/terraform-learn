provider "aws" {
    region = "ap-southeast-2"
  
}
variable vpc_cidr_block { }
variable subnet_cidr_block { }
variable avail_zone {}
variable env_prefix {}
variable "my_ip" { }
variable "instance_type" {}
variable "public_key_location" { }
variable "private_key_location" { }


resource "aws_vpc" "myapp-vpc" {
    cidr_block = var.vpc_cidr_block
    tags = {
        Name: "${var.env_prefix}-vpc"
    }
}

resource "aws_subnet" "myapp-subnet-1" {
    vpc_id = aws_vpc.myapp-vpc.id
    cidr_block = var.subnet_cidr_block
    availability_zone = var.avail_zone
    tags = {
        Name: "${var.env_prefix}-subnet-1"
    }
}

resource "aws_internet_gateway" "myapp-igw" {
    vpc_id = aws_vpc.myapp-vpc.id
    tags = {
      Name: "${var.env_prefix}-igw"
    }
}

# Create new route table and add internet gateway to it
# resource "aws_route_table" "myapp-route-table" {
#     vpc_id = aws_vpc.myapp-vpc.id
#     route {
#         cidr_block = "0.0.0.0/0"
#         gateway_id = aws_internet_gateway.myapp-igw.id
#     }
#     tags = {
#       Name: "${var.env_prefix}-rtb"
#     }
# }
# Associate new route table with subnet
# resource "aws_route_table_association" "myapp-rtb-subnet" {
#     route_table_id = aws_route_table.myapp-route-table.id
#     subnet_id = aws_subnet.myapp-subnet-1.id  
# }

#  Alternatively Use default route table created by aws and add a internet gateway to it
# Association not required as the associate is automatic by default
resource "aws_default_route_table" "main-rtb" {
    default_route_table_id = aws_vpc.myapp-vpc.default_route_table_id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.myapp-igw.id
    }
    tags = {
        Name: "${var.env_prefix}-main-rtb"
    }
  
}

# Create new security group to allow ssh and http from port 8080

# resource "aws_security_group" "myapp-sg" {
#     name = "myapp-sg"
#     vpc_id = aws_vpc.myapp-vpc.id
#     ingress {
#         from_port = 22
#         to_port = 22
#         protocol = "tcp"
#         cidr_blocks = [var.my_ip]
#     }
#     ingress {
#         from_port = 8080
#         to_port = 8080
#         protocol = "tcp"
#         cidr_blocks = ["0.0.0.0/0"]
#     }

#     egress {
#         from_port = 0
#         to_port = 0
#         protocol = "-1"
#         cidr_blocks = ["0.0.0.0/0"]
#         prefix_list_ids = []
#     }
#     tags = {
#       Name: "${var.env_prefix}-sg"
#     }
  
# }

# Use default security group that is created by aws and allow ssh and http 8080
resource "aws_default_security_group" "default-sg" {
    vpc_id = aws_vpc.myapp-vpc.id
    ingress {
        from_port = 22
        to_port = 22
        protocol = "tcp"
        cidr_blocks = [var.my_ip]
    }
    ingress {
        from_port = 8080
        to_port = 8080
        protocol = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }

    egress {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
        prefix_list_ids = []
    }
    tags = {
      Name: "${var.env_prefix}-default-sg"
    }
  
}

data "aws_ami" "latest-amazon-linux-image" {
    most_recent = true
    owners = ["amazon"]
    filter {
      name = "name"
      values = ["amzn2-ami-hvm-*-x86_64-ebs"]
    }
    filter {
      name = "virtualization-type"
      values = ["hvm"]
    }
}
# output "aws_ami_id" {
#     value = data.aws_ami.latest-amazon-linux-image.id
  
# }

resource "aws_key_pair" "ssh-key" {
    key_name = "server-key"
    public_key = file(var.public_key_location)
}
resource "aws_instance" "myapp-server" {
    ami = data.aws_ami.latest-amazon-linux-image.id
    instance_type = var.instance_type
    subnet_id = aws_subnet.myapp-subnet-1.id
    vpc_security_group_ids = [aws_default_security_group.default-sg.id]
    availability_zone = var.avail_zone
    associate_public_ip_address = true
    key_name = aws_key_pair.ssh-key.key_name
    
    tags = {
        Name = "${var.env_prefix}-server"
    }
    # connection {
    #   type = "ssh"
    #   host = self.public_ip
    #   user = "ec2-user"
    #   private_key = file(var.private_key_location)
    # }
    # provisioner "file" {
    #     source = "entry-script.sh"
    #     destination = "/home/ec2-user/entry-script.sh"
      
    # }
    # provisioner "remote-exec" {
    #     script = file("entry-script.sh")
    # }
    # provisioner "remote-exec" {
    #     inline = [ 
    #         "sudo yum update -y && sudo yum install -y docker",
    #         "sudo systemctl enable docker",
    #         "sudo systemctl start docker",
    #         "sudo usermod -aG docker ec2-user"
    #      ]
      
    # }
# user_data = <<-EOF
# #!/bin/bash
# set -xe
# yum update -y
# amazon-linux-extras install docker -y
# sudo systemctl enable docker
# sudo systemctl start docker
# sleep 5
# until sudo docker info; do
#   sleep 2
# done
# sudo usermod -aG docker ec2-user
# nohup docker run -d --restart always -p 8080:80 nginx >/tmp/nginx.log 2>&1 &
# EOF
}

output "ec2_public_ip" {
    value = aws_instance.myapp-server.public_ip
}
