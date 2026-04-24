#!/bin/bash

set -e  # Exit on error

echo "===== Installing kubectl ====="

# Download kubectl
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.32.0/2024-12-20/bin/linux/amd64/kubectl

# Make executable
chmod +x ./kubectl

# Move to PATH
mkdir -p $HOME/bin
cp ./kubectl $HOME/bin/kubectl
export PATH=$HOME/bin:$PATH

# Persist PATH
echo 'export PATH=$HOME/bin:$PATH' >> ~/.bashrc

# Reload bashrc
source ~/.bashrc

# Verify kubectl
kubectl version --client

echo "===== Installing eksctl ====="

ARCH=amd64
PLATFORM=$(uname -s)_$ARCH

# Download eksctl
curl -sLO "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_${PLATFORM}.tar.gz"

# Extract and install
tar -xzf eksctl_${PLATFORM}.tar.gz -C /tmp
rm eksctl_${PLATFORM}.tar.gz

sudo mv /tmp/eksctl /usr/local/bin

# Verify eksctl
eksctl version

echo "===== Creating EKS Cluster ====="

eksctl create cluster \
  --name=ekswithbalu \
  --version=1.31 \
  --region=us-east-1 \
  --zones=us-east-1a,us-east-1b \
  --nodegroup-name=ng-default \
  --node-type=t3.small \
  --nodes=3 \
  --managed \
  --spot

echo "===== Associating IAM OIDC Provider ====="

# Check OIDC URL
OIDC_URL=$(aws eks describe-cluster \
  --name ekswithbalu \
  --region us-east-1 \
  --query "cluster.identity.oidc.issuer" \
  --output text)

echo "OIDC URL: $OIDC_URL"

# Associate OIDC provider
eksctl utils associate-iam-oidc-provider \
  --region us-east-1 \
  --cluster ekswithbalu \
  --approve

echo "===== Verifying IAM OIDC Provider ====="

aws iam list-open-id-connect-providers | grep $(aws eks describe-cluster \
  --name ekswithbalu \
  --region us-east-1 \
  --query "cluster.identity.oidc.issuer" \
  --output text | sed 's|https://||')

echo "===== Setup Completed Successfully ====="
