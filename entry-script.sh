#!/bin/bash
echo "hellp" >> 1.txt
sudo yum update -y && sudo yum install -y docker
echo "hellp 2" >> 1.txt
sudo systemctl start docker
echo "hellp 3" >> 1.txt
sudo usermod -aG docker ec2-user
echo "hellp 4" >> 1.txt
docker run -p 8080:80 nginx
echo "hellp 5" >> 1.txt