#!/bin/bash
    set -eux

    # 1. Base packages + Java (needed for Jenkins)
    apt-get update -y
    apt-get install -y \
    ca-certificates curl gnupg lsb-release unzip git jq wget \
    apt-transport-https software-properties-common \
    openjdk-17-jre

    # 2. Docker
    apt-get install -y docker.io
    systemctl enable docker
    systemctl start docker
    usermod -aG docker ubuntu
    usermod -aG docker jenkins 2>/dev/null || true   # jenkins user may not exist yet; safe

    # 3. Terraform
    curl -fsSL https://releases.hashicorp.com/terraform/1.9.5/terraform_1.9.5_linux_amd64.zip -o /tmp/tf.zip
    unzip -o /tmp/tf.zip -d /usr/local/bin
    rm -f /tmp/tf.zip

    # 4. kubectl
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm -f kubectl

    # 5. Helm
    curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

    # 6. AWS CLI v2
    curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
    unzip -o /tmp/awscliv2.zip -d /tmp
    /tmp/aws/install
    rm -rf /tmp/awscliv2.zip /tmp/aws

    # 7. Jenkins (Java already installed)
    wget -qO /usr/share/keyrings/jenkins-keyring.asc \
    https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key
    echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc]" \
    https://pkg.jenkins.io/debian-stable binary/ \
    | tee /etc/apt/sources.list.d/jenkins.list > /dev/null
    apt-get update -y
    apt-get install -y jenkins
    systemctl enable jenkins
    systemctl start jenkins
    usermod -aG docker jenkins
    systemctl restart jenkins

    # 8. Trivy (for the CI "Image Scan" stage)
    wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key \
    | gpg --dearmor -o /usr/share/keyrings/trivy.gpg
    echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] \
    https://aquasecurity.github.io/trivy-repo/deb $(lsb_release -sc) main" \
    | tee /etc/apt/sources.list.d/trivy.list > /dev/null
    apt-get update -y
    apt-get install -y trivy

    # Signal completion
    echo "TOOLS_INSTALL_DONE" > /var/log/user-data-done