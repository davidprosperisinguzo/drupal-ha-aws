# Drupal High Availability on AWS

Terraform and Ansible project for a short-lived Drupal demonstration environment. The design places the load balancer and application fleet across two Availability Zones, with Docker Compose on EC2, a private Single-AZ RDS database, shared EFS uploads, GitHub Actions CI/CD, CloudWatch Logs, and self-hosted Prometheus/Grafana.

## Important cost and availability notes

- The RDS instance is intentionally **Single-AZ**, per the assignment owner's Free Tier constraint. Automated backups and a restore procedure are included, but there is no automatic database AZ failover.
- Application instances use private subnets and one NAT Gateway. App ingress is multi-AZ; outbound access depends on the NAT Gateway's AZ.
- Private EC2 instances have no public IP or EIP; the NAT Gateway uses one EIP for outbound internet access.
- ALB, NAT Gateway, EFS, RDS, CloudWatch log ingestion/storage, and the monitoring instance may incur charges. Free Tier eligibility depends on account age, region, and usage. Review AWS pricing and budgets before applying.
- This environment is intended to be destroyed after assignment evidence is captured. Preserve the encrypted Terraform state bucket until state is no longer needed.

## Repository layout

```text
terraform/
├── bootstrap/   Encrypted/versioned S3 state bucket and GitHub OIDC role
└── modules/
    ├── networking/  VPC, subnets, gateways, and routes
    ├── security/    Security groups, instance profiles, SSM, and transfer bucket
    ├── database/    Database security group, subnet group, and RDS
    └── compute/     ALB, ASG, EFS, ECR, monitoring, alarms, and deployment role
app/             Drupal image, runtime configuration, and Compose service
ansible/         Dynamic inventory and multi-play deployment roles
.github/         Terraform/application validation and deployment workflows
docs/            Setup, operation, recovery, and assignment documentation
screenshots/     Local deployment evidence; ignored by Git
deliverables/    Generated DOCX/PPTX/PDF; ignored by Git
```

## Operating sequence

1. Review the design and account-specific cost estimate.
2. Create the GitHub repository `drupal-ha-aws`, authenticate the AWS CLI and GitHub CLI locally, then run `bash terraform/bootstrap/setup.sh` once. It creates the encrypted Terraform state bucket, GitHub OIDC trust and provisioning role, `production` environment, repository variables, and secrets.
3. Push the project to `main`. The deployment workflow runs as five ordered jobs: validate; provision with Terraform; publish the Drupal image, runtime configuration, and start the app fleet; configure hosts with Ansible; then verify the public endpoint and healthy load-balancer targets.
4. Never commit live `.tfvars`, inventory, credentials, or state. The bootstrap state file is ignored by Git and must be retained for IAM/state management.
5. On pull requests, pass the Terraform, Docker, and Ansible validation workflow.
6. Merge infrastructure, application, or Ansible changes to `main`; after validation and the protected `production` environment gate, the workflow runs its Terraform, deployment preparation, Ansible, and verification jobs in sequence.
7. Verify the ALB, Drupal site, two-AZ application fleet, EFS, logs, metrics, alarms, and backup evidence.
8. Capture screenshots and complete the report/presentation, then run the **Destroy Drupal Infrastructure** workflow from GitHub Actions and enter `DESTROY` when prompted. It removes the main Terraform stack but preserves the bootstrap state bucket and OIDC role.

See [docs/SETUP.md](docs/SETUP.md) for detailed prerequisites and commands. Do not apply infrastructure until expected AWS charges and cleanup are understood.
