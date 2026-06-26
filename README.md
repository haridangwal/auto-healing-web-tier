# Auto-healing web tier on AWS

## Goal

Stand up an auto-healing web tier that can lose any single VM without downtime.

This repository creates a small, repeatable web tier using Terraform:

- VPC with two public subnets across two Availability Zones
- Internet Gateway and public route table
- Application Load Balancer listening on HTTP port 80
- Target Group with HTTP health checks
- EC2 Auto Scaling Group with desired capacity of 2
- Launch Template using Amazon Linux 2023 ARM64
- NGINX static welcome page installed by user data
- Optional container bootstrap using Docker and a supplied image
- GitHub Actions workflow for fmt, validate and plan-only

## Why AWS?

I chose AWS because Auto Scaling Groups provide a simple native self-healing pattern: if an EC2 instance is terminated or fails the load balancer health check, the Auto Scaling Group launches a replacement to return to the desired capacity. Application Load Balancer also gives a clear way to spread traffic across at least two instances and health-check them independently. This keeps the assessment small, easy to review, and suitable for Terraform plan-only validation.

## Architecture

```mermaid
flowchart LR
  user[User / Browser] --> alb[Application Load Balancer :80]
  alb --> tg[Target Group + HTTP Health Checks]
  tg --> ec2a[EC2 Instance A / NGINX]
  tg --> ec2b[EC2 Instance B / NGINX]
  asg[Auto Scaling Group desired capacity = 2] -. replaces terminated or unhealthy instance .-> ec2a
  asg -. maintains N + 1 capacity .-> ec2b
  subnets[Two public subnets across two AZs] --- ec2a
  subnets --- ec2b
```

Diagram files are also included in:

- `diagrams/architecture.mmd`
- `diagrams/architecture.drawio`

## How the requirements are met

| Requirement | Implementation |
| --- | --- |
| Self-healing | EC2 Auto Scaling Group has desired capacity of 2. If one instance is terminated or marked unhealthy, ASG launches a replacement. |
| Self-provisioning / IaC only | Terraform creates all infrastructure. One `terraform apply` stands it up. A second run should show no changes. |
| N + 1 capacity | Default desired capacity is 2 instances behind an Application Load Balancer. |
| Static web page | User data installs NGINX and writes a small default welcome page. |
| Templates | Terraform latest, using the AWS provider. |
| Modules | Separate `network` and `web_tier` modules. |
| Variables | Main settings are exposed through variables with a `terraform.tfvars.example`. |
| Tagging and naming | Resources use a consistent `${project}-${environment}` naming convention and default provider tags. |
| Optional container | A Dockerfile is included. If `container_image` is set, user data installs Docker, pulls the image and runs it on port 80. |
| Optional pipeline | GitHub Actions runs Terraform fmt, init, validate and plan-only. |

## Prerequisites

- Terraform latest or Terraform 1.8+
- AWS CLI configured locally
- AWS account credentials with permission to create VPC, ALB, EC2, Launch Template and Auto Scaling resources

## Configure

Copy the example variables file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Review or edit the values:

```hcl
aws_region       = "ap-southeast-2"
project          = "autohealweb"
environment      = "dev"
instance_type    = "t4g.nano"
desired_capacity = 2
min_size         = 2
max_size         = 2
```

## Run a plan

The reviewers only require Terraform plan output, so this is the main command path:

```bash
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=tfplan
```

To view a saved plan:

```bash
terraform show tfplan
```

## Optional apply

Provisioning is optional for this assessment. If you choose to deploy it:

```bash
terraform apply tfplan
```

After apply, get the website URL:

```bash
terraform output website_url
```

Open the URL in a browser. You should see the NGINX welcome page.

## Test self-healing if deployed

Get the Auto Scaling Group name:

```bash
terraform output autoscaling_group_name
```

List instances in the ASG:

```bash
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names $(terraform output -raw autoscaling_group_name) \
  --query "AutoScalingGroups[0].Instances[].{InstanceId:InstanceId,LifecycleState:LifecycleState,HealthStatus:HealthStatus}" \
  --output table
```

Terminate one instance:

```bash
aws ec2 terminate-instances --instance-ids <instance-id>
```

The Auto Scaling Group should launch a replacement and return to the desired capacity of 2. During replacement, the Application Load Balancer should continue routing traffic to the remaining healthy instance.

## Optional containerised page

Build and push the image to a free registry such as GitHub Container Registry:

```bash
docker build -t ghcr.io/<your-github-user>/auto-healing-web:latest .
docker push ghcr.io/<your-github-user>/auto-healing-web:latest
```

Enable container bootstrap in `terraform.tfvars`:

```hcl
container_image = "ghcr.io/<your-github-user>/auto-healing-web:latest"
```

Run a plan again:

```bash
terraform plan -out=tfplan
```

When applied, each EC2 instance installs Docker, pulls the image and runs it on port 80.

## Assumptions

- This is an assessment/demo, not a production landing zone.
- HTTP only is used to keep the solution focused. Production would normally add HTTPS, DNS and certificate management.
- Instances are placed in public subnets to avoid NAT Gateway cost. Only HTTP from the load balancer reaches the instances.
- No SSH access is opened. Operational access can be added later through AWS Systems Manager Session Manager.
- The default instance type is intentionally small and suitable only for a static demo page.
- The Terraform plan is the main deliverable; deploying the stack is optional.
- Cost target assumes AWS Free Tier eligibility or AWS Free Tier credits for the load balancer and related resources. Without free-tier coverage, a managed load balancer can push the monthly cost above AUD 20.

## Estimated monthly cost

Target configuration:

- Region: `ap-southeast-2`
- 2 x `t4g.nano` EC2 instances
- 2 x small EBS root volumes
- 1 x Application Load Balancer
- Minimal assessment traffic

Estimated monthly cost under the above assessment assumptions:

| Item | Estimate |
| --- | ---: |
| 2 x small EC2 instances | Low, depends on region and usage |
| EBS root volumes | Low |
| Application Load Balancer | Covered if eligible for AWS Free Tier / credits; otherwise this is the largest cost item |
| Minimal data transfer | Low |
| Estimated total for assessment account | Target: less than AUD 20 with free-tier/credit coverage |

To avoid accidental spend after review:

```bash
terraform destroy
```

## Notes on idempotency

After the first successful apply, run:

```bash
terraform plan
```

Expected result: no infrastructure changes unless variables or source code have changed.

## Suggested commit history

A clear incremental commit history could look like this:

```text
1. chore: initialise terraform project structure
2. feat: add network module with vpc and public subnets
3. feat: add application load balancer and target group
4. feat: add launch template and nginx user data
5. feat: add auto scaling group for self healing
6. docs: add readme and architecture diagram
7. ci: add terraform fmt validate and plan workflow
8. feat: add optional containerised page support
```

## Effort breakdown

Target effort: approximately 7 to 8 focused hours.

Suggested split:

| Activity | Approx time |
| --- | ---: |
| Requirements review and design | 45 minutes |
| Terraform network module | 60 minutes |
| Terraform web tier module | 90 minutes |
| User data and optional Docker path | 60 minutes |
| README and architecture diagram | 90 minutes |
| Pipeline and validation | 45 minutes |
| Cleanup, formatting and commit history | 60 minutes |
