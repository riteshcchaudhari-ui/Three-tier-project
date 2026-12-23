# Three-Tier MERN Todo App 📝🚀

A simple Todo application built with React, Node.js and MongoDB, used to practise a complete DevSecOps and GitOps workflow on AWS.

# Three-Tier DevSecOps Project: End to End Implementation

### In this project we deploy a three-tier MERN application on an Amazon EKS cluster.

### <mark>Project Deployment Flow</mark>

```mermaid
flowchart LR
  Dev["Developer"] -->|git push| GH["GitHub"]
  GH --> CI["Jenkins CI: SonarQube, Trivy, Docker build"]
  CI -->|push images| ECR["Amazon ECR"]
  CI -->|commit new image tag| GH
  GH -->|sync| Argo["Argo CD"]
  Argo --> K8s["Amazon EKS"]
  User["User"] --> ALB["AWS ALB"]
  ALB -->|"/"| FE["Frontend: Nginx + React"]
  ALB -->|"/api"| BE["Backend: Express"]
  BE --> DB[("MongoDB + volume")]
```

## Tech stack used in this project

- GitHub (Code)
- Docker (Containerisation)
- Terraform (Infrastructure as Code)
- Jenkins (CI)
- SonarQube (Code quality)
- Trivy (Filesystem and image scan)
- Amazon ECR (Image registry)
- Argo CD (CD / GitOps)
- AWS EKS (Kubernetes) with AWS Load Balancer Controller
- Helm, Prometheus and Grafana (Monitoring)

### How the pipeline works

- <b>CI:</b> checkout → SonarQube → Trivy filesystem scan → Docker build → push to ECR → Trivy image scan
- <b>Release:</b> Jenkins commits the new image tag to `k8s/`
- <b>CD:</b> Argo CD notices the commit and updates the cluster

### How the pipeline looks after deployment

- <b>CI pipelines for frontend and backend</b>

<img width="1920" height="1200" alt="Jenkins pipeline 1" src="https://github.com/user-attachments/assets/0314c992-8a02-475b-92eb-3c7f831effe9" />

<img width="1920" height="1200" alt="Jenkins pipeline 2" src="https://github.com/user-attachments/assets/97fcc7e8-1cbf-4654-861c-bcf7f5216014" />

- <b>Argo CD application on EKS</b>

<img width="1920" height="1200" alt="Argo CD application" src="https://github.com/user-attachments/assets/f570a6ea-2903-469c-b7ef-becf08116569" />

> [!Important]
> Use this table to jump to a section.

| Section | Link |
|---|---|
| Pre-requisites | [Go](#prereq) |
| AWS infrastructure with Terraform | [Go](#terraform) |
| Bastion and Load Balancer Controller | [Go](#bastion) |
| Jenkins and SonarQube | [Go](#jenkins) |
| Argo CD | [Go](#argocd) |
| Monitoring | [Go](#monitor) |
| App screenshots | [Go](#app) |
| Clean up | [Go](#clean) |
| Troubleshooting | [Go](#trouble) |

#
## Repository layout

```
backend/  frontend/     App code and Dockerfiles
docker-compose.yml      Compose file for development
k8s/                    Manifests and ALB Ingress (Argo CD watches this)
k8s-eks/                EKS-only StorageClass
argocd/                 Argo CD Application
terraform/              VPC, IAM, EKS, ECR, ALB role, bastion
frontend-jenkinsfile    Frontend pipeline
backend-jenkinsfile     Backend pipeline
```

#
<a id="prereq"></a>
## Pre-requisites to implement this project

> [!Note]
> This project uses the Mumbai region (`ap-south-1`).

- <b>AWS account</b> and an EC2 key pair named `my-key-pair`
- <b>Git, Terraform 1.5+ and AWS CLI v2</b> on your laptop

On Windows you can install the tools from PowerShell:

```powershell
winget install Git.Git Hashicorp.Terraform Amazon.AWSCLI
```

Verify, then clone:

```bash
git --version && terraform -version && aws --version
git clone https://github.com/riteshcchaudhari-ui/Three-tier-project.git
cd Three-tier-project
```

#
## Deploy on AWS EKS

> [!Warning]
> EKS, the NAT gateway, the ALB and the EC2 instances are billed while they exist. Destroy them after practice.

#
<a id="terraform"></a>
### Step 1: Create the AWS infrastructure (laptop)

```bash
aws configure                                  # region: ap-south-1
aws sts get-caller-identity

cd terraform
cat > terraform.tfvars <<VARS
key_name         = "my-key-pair"
allowed_ssh_cidr = "$(curl -s https://checkip.amazonaws.com)/32"
VARS

terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan                         # about 15-20 minutes
terraform output
```

Do not commit `terraform.tfvars`, `tfplan`, `.terraform/` or `*.tfstate`. Add them to `.gitignore`.

#
<a id="bastion"></a>
### Step 2: Log in to the bastion (Jenkins server)

It installs Docker, Jenkins, kubectl, Helm, Terraform, AWS CLI and Trivy on first boot.

Terraform opens only SSH. Open the tool ports **to your own IP only** (from your laptop):

```bash
export MY_IP=$(curl -s https://checkip.amazonaws.com)
export SG_ID=$(aws ec2 describe-security-groups --region ap-south-1 \
  --filters "Name=group-name,Values=*-tools-sg" \
  --query 'SecurityGroups[0].GroupId' --output text)

for port in 8080 9000 8081 3000; do
  aws ec2 authorize-security-group-ingress --region ap-south-1 \
    --group-id $SG_ID --protocol tcp --port $port --cidr $MY_IP/32
done
```

> [!Note]
> These pages use plain HTTP, so use them for practice only. Running `terraform apply` again removes these rules; re-run the commands if needed. Never open these ports to `0.0.0.0/0`.

Then log in:

```bash
chmod 400 ~/.ssh/my-key-pair.pem
ssh -i ~/.ssh/my-key-pair.pem ubuntu@<BASTION_IP>

# on the bastion
cloud-init status --wait
ls /var/log/user-data-done        # if missing: sudo tail -50 /var/log/cloud-init-output.log
exit                              # log in again so the docker group applies
```

```bash
# on the bastion
aws eks update-kubeconfig --region ap-south-1 --name mern-eks
kubectl get nodes                 # 2 nodes, Ready
git clone https://github.com/riteshcchaudhari-ui/Three-tier-project.git
cd Three-tier-project
kubectl apply -f k8s-eks/storageclass.yml
```


<details>
<summary><b>Installation steps (only if a tool is missing on the server)</b></summary>

- <b>Base packages, Docker and Java 21</b>
```bash
sudo apt-get update
sudo apt-get install -y curl wget unzip gnupg git lsb-release fontconfig openjdk-21-jre docker.io
sudo usermod -aG docker ubuntu
```

- <b>Jenkins</b>
```bash
sudo wget -O /usr/share/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" | sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null
sudo apt-get update && sudo apt-get install -y jenkins
sudo usermod -aG docker jenkins && sudo systemctl restart jenkins
```

- <b>AWS CLI</b>
```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o awscliv2.zip
unzip awscliv2.zip && sudo ./aws/install
```

- <b>kubectl and Helm</b>
```bash
curl -LO "https://dl.k8s.io/release/$(curl -Ls https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -m 0755 kubectl /usr/local/bin/kubectl
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
```

- <b>Trivy</b>
```bash
wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | gpg --dearmor | sudo tee /usr/share/keyrings/trivy.gpg > /dev/null
echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" | sudo tee /etc/apt/sources.list.d/trivy.list
sudo apt-get update && sudo apt-get install -y trivy
```

</details>

Verify the tools:

```bash
docker --version; java -version; aws --version; kubectl version --client; helm version; trivy --version
systemctl is-active jenkins
```

#
<a id="alb"></a>
### Step 3: Install the AWS Load Balancer Controller

Take both values from `terraform output` on your laptop.

```bash
export ALB_ROLE_ARN=<alb_controller_role_arn>
export VPC_ID=<vpc_id>

helm repo add eks https://aws.github.io/eks-charts && helm repo update
helm upgrade --install aws-load-balancer-controller eks/aws-load-balancer-controller \
  -n kube-system \
  --set clusterName=mern-eks --set region=ap-south-1 --set vpcId=$VPC_ID \
  --set serviceAccount.create=true \
  --set serviceAccount.name=aws-load-balancer-controller \
  --set "serviceAccount.annotations.eks\.amazonaws\.com/role-arn=$ALB_ROLE_ARN"

kubectl rollout status deploy/aws-load-balancer-controller -n kube-system
```

#
<a id="jenkins"></a>
### Step 4: Set up Jenkins and SonarQube

Open `http://<BASTION_IP>:8080` in your browser.

```bash
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
sudo sysctl -w vm.max_map_count=262144
docker run -d --name sonar --restart unless-stopped -p 9000:9000 sonarqube:lts-community
hostname -I | awk '{print $1}'     # bastion private IP, used for the webhook
```

1. **Plugins:** the suggested ones, plus SonarQube Scanner.
2. **SonarQube** (`http://<BASTION_IP>:9000`, first login `admin` / `admin`): create a token, create a webhook `http://<BASTION_PRIVATE_IP>:8080/sonarqube-webhook/`.

   <img width="1297" height="378" alt="SonarQube webhook" src="https://github.com/user-attachments/assets/3312610b-ec58-4993-9e83-4f57f842f5a9" />

3. **Jenkins → Tools:** add a SonarQube Scanner named `sonar-scanner`. **Jenkins → System:** add a SonarQube server named `sonar-server`, URL `http://<BASTION_PRIVATE_IP>:9000`, token `sonar-token`.
4. **Credentials** (IDs must match exactly):

| ID | Type | Value |
|---|---|---|
| `ACCOUNT_ID` | Secret text | 12-digit AWS account ID |
| `ECR_REPO1` | Secret text | `three-tier-project-frontend` |
| `ECR_REPO2` | Secret text | `three-tier-project-backend` |
| `GITHUB-Creds` | Username with password | GitHub user and a token with write access to this repo |
| `sonar-token` | Secret text | SonarQube token |

5. **Jobs** (Pipeline script from SCM, branch `main`):

| Job | Script path |
|---|---|
| `frontend` | `frontend-jenkinsfile` |
| `backend` | `backend-jenkinsfile` |

Run `frontend`, wait for it to finish, then run `backend`. Each builds, scans, pushes to ECR and commits the new image tag to `k8s/`. Run `git pull` on your laptop afterwards.

#
<a id="argocd"></a>
### Step 5: Deploy with Argo CD

```bash
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl rollout status deploy/argocd-server -n argocd

kubectl apply -f argocd/application.yml
kubectl get application -n argocd          # Synced / Healthy

kubectl get ingress -n todo-app-ns         # open the ADDRESS after 2-3 minutes
```

Argo CD UI (run on the bastion, then open `https://<BASTION_IP>:8081` and accept the certificate warning):

```bash
kubectl get secret argocd-initial-admin-secret -n argocd -o jsonpath='{.data.password}' | base64 -d; echo
kubectl port-forward --address 0.0.0.0 svc/argocd-server -n argocd 8081:443   # user: admin
```

<img width="1920" height="1200" alt="Argo CD login" src="https://github.com/user-attachments/assets/6664dac6-b61e-40d4-9f66-4b25b2e0812b" />

#
<a id="monitor"></a>
### Step 6: Monitoring with Prometheus and Grafana

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts && helm repo update
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack -n monitoring --create-namespace
kubectl get secret monitoring-grafana -n monitoring -o jsonpath='{.data.admin-password}' | base64 -d; echo
kubectl port-forward --address 0.0.0.0 svc/monitoring-grafana -n monitoring 3000:80
# open http://<BASTION_IP>:3000  (user: admin)
```

#
<a id="app"></a>
## Your app will look like this

Frontend service::

<img width="1880" height="1037" alt="Todo app" src="https://github.com/user-attachments/assets/6861989c-310a-4315-bc21-ea5f7847b5ec" />

Backend service:

<img width="745" height="492" alt="Todo app tasks" src="https://github.com/user-attachments/assets/7d1c2be9-32cf-4b68-ab8e-3d256ee45b02" />

#
<a id="clean"></a>
## Clean Up

> [!Important]
> Follow this order, otherwise the ALB or EBS volume can be left behind and keep costing money.

```bash
# bastion: remove the ALB and EBS volume first, or they are left behind / block the destroy
kubectl delete application todo-app -n argocd
kubectl delete ingress mainlb -n todo-app-ns
kubectl delete namespace todo-app-ns

# laptop, after the ALB has disappeared
cd terraform && terraform destroy
```

#
<a id="trouble"></a>
## Troubleshooting

| Symptom | Check |
|---|---|
| `ImagePullBackOff` | The image tag in the manifest exists in ECR |
| PVC `Pending` | `kubectl get sc`; on EKS apply `k8s-eks/storageclass.yml` and check the EBS CSI pods |
| UI loads, tasks do not | The frontend URL is fixed at build time; rebuild with the right `REACT_APP_BACKEND_URL` |
| Ingress has no address | `kubectl logs -n kube-system deploy/aws-load-balancer-controller` |
| `kubectl` times out on the bastion | `terraform apply` finished, including the port 443 security group rule |
| Backend not Ready, `Authentication failed` | MongoDB sets the password only on an empty volume: delete the deployment and `mongodb-pvc`, then apply again (this erases data) |
| Pod crashes | `kubectl describe pod <name> -n todo-app-ns`, then `kubectl logs <name> -n todo-app-ns` |

#
## Known limitations (learning setup)

- MongoDB runs as a single Deployment with no backups.
- The bastion role has `AdministratorAccess`.
- Node 14 is end-of-life; upgrading needs a `react-scripts` upgrade too.
- No resource limits, no probes on the frontend or MongoDB, and no HTTPS.
- Terraform state is local; use an S3 backend for team work.
- `k8s/secrets.yml` holds the MongoDB password in base64, which is not encryption. This repo is public: use AWS Secrets Manager or Sealed Secrets for anything real.
- The Trivy and SonarQube stages report only; they do not block the build.

#
## Before using this in production

- Add user login to the app. Today anyone with the URL can change every task.
- Serve it over HTTPS with your own domain and an ACM certificate.
- Move the database to a managed service with backups, and keep passwords out of Git.
- Store Terraform state in S3, and use on-demand nodes.
- Upgrade Node.js, and restrict the bastion role and the EKS public endpoint.

#
## 🎉 Done

Your three-tier application is now running on EKS with CI/CD and GitOps.

<b>Author:</b> [riteshcchaudhari-ui](https://github.com/riteshcchaudhari-ui)
