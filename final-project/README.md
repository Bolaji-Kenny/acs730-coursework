# ACS730 Final Project
## Secure Infrastructure and CI/CD

## 1. Project Overview

This project demonstrates an integrated cloud infrastructure
and application deployment solution using Terraform, Ansible,
Docker, Kubernetes and GitHub Actions.

The solution provisions development and production frontend
environments on AWS and connects them to a containerized
backend API running in a kind Kubernetes cluster.

## 2. Architecture

Development EC2 (Nginx)
         |
         +----> Private API Bridge (TCP 30081)
         |               |
Production EC2 (Nginx)   |
                         v
                 Kubernetes Service
                         |
                 Final API Deployment
                    (2 replicas)

Both frontend environments communicate with the shared
Kubernetes backend through an Nginx reverse proxy.

The backend is exposed through a systemd-managed
kubectl port-forward service on the workstation.

## 3. Infrastructure as Code

Terraform provisions reusable infrastructure for the
development and production environments.

Components include:

- Amazon Linux 2023 EC2 instances
- Reusable frontend Terraform module
- Environment-specific security groups
- IAM instance profiles
- CloudWatch status check alarms
- Security group rules for backend communication

The frontend instances use t3.micro instance types.
Inbound SSH is not required for configuration management.

## 4. Configuration Management

Ansible configures both frontend instances using AWS
dynamic inventory and Systems Manager connectivity.

The playbooks install and configure Nginx, deploy the
frontend page, configure the reverse proxy and verify
application connectivity.

Ansible handlers reload Nginx when configuration changes.

## 5. Containerization and Kubernetes

The backend API is packaged using Docker and runs
with Gunicorn on port 8000.

The container runs as a non-root user.

Kubernetes resources include:

- Dedicated final-project namespace
- Deployment with two replicas
- ClusterIP service
- Readiness and liveness probes
- CPU and memory requests and limits
- Namespace-scoped RBAC

The API provides a root endpoint and a health endpoint.

## 6. Security Controls

The implementation uses defense-in-depth through:

- Restricted security group rules
- Systems Manager instead of inbound SSH
- Non-root container execution
- Namespace-scoped Kubernetes permissions
- Automated Terraform security scanning
- Protected main branch
- Pull request validation

The final-deployer service account can update deployments
and perform authorized port forwarding within the
final-project namespace.

Authorization tests confirmed that the account cannot
read secrets, delete cluster nodes or modify Lab 7
deployments.

The tfsec scan reported no unignored findings.
Documented exceptions remain applicable to the
temporary AWS Learner Lab environment.

## 7. CI/CD Pipeline

Workflow: .github/workflows/final-project-deploy.yml

The pipeline performs security validation before
automated application deployment.

Deployment stages include:

1. Verify the restricted Kubernetes identity.
2. Build the Docker image using the commit SHA.
3. Load the image into the kind cluster.
4. Update the Kubernetes deployment.
5. Wait for successful rollout completion.
6. Verify deployment and pod availability.
7. Execute dev and prod end-to-end smoke tests.

Pull request validation runs before merging.
Deployment executes on the trusted main branch
using the self-hosted runner.

## 8. Deployment Results

Pull request: #15
Merge commit: ac36403
Workflow: Final Project CI-CD #2

Results:

- Security gate: Passed
- Automated deployment: Passed
- Total workflow duration: 55 seconds
- Deployment job duration: 25 seconds
- Kubernetes rollout: Successful
- Ready replicas: 2/2
- Dev API: Online
- Prod API: Online
- Dev health endpoint: OK
- Prod health endpoint: OK

## 9. Limitations and Residual Risks

The kind cluster and API bridge run on a single
EC2 workstation. This creates a single point of failure.

Development and production have separate frontend
infrastructure but share the Kubernetes backend.

Temporary HTTP 502 responses occurred during the
automated rollout. The retry mechanism recovered
successfully and the smoke tests passed.

The solution therefore does not guarantee zero-downtime
deployment.

The deployer kubeconfig uses a time-limited service
account token that requires renewal when it expires.

The self-hosted runner has access to local Docker
and workstation resources. Restricting deployment
to trusted branches reduces but does not eliminate
this risk.

A production implementation could use managed
Kubernetes, private networking, separate environments,
controlled egress and highly available load balancing.

## 10. Project Structure

- terraform/ - Infrastructure modules and environments
- ansible/ - Configuration management and integration
- app/ - Backend application and Dockerfile
- k8s/ - Kubernetes manifests and RBAC
- scripts/ - Deployment identity and API bridge setup
- evidence/ - Implementation and verification evidence

## 11. Evidence

Implementation evidence is available in the evidence
directory, including:

- Terraform plans and apply results
- Ansible inventory and configuration results
- Kubernetes deployment verification
- Security scanning results
- RBAC authorization tests
- Backend connectivity tests
- API bridge service verification
- End-to-end application tests

Initial implementation failures are retained as
troubleshooting evidence alongside successful results.

## 12. Conclusion

The project successfully integrates infrastructure
provisioning, configuration management, containerization,
Kubernetes orchestration, security validation and
automated CI/CD deployment.

Both frontend environments successfully communicate
with the Kubernetes backend, and the automated pipeline
verifies application availability after deployment.

## 13. Final Automated Deployment Verification

Pull request #18 was merged successfully into main.

Final Project CI-CD run #11 completed successfully
in 2 minutes and 44 seconds.

Both the security gate and automated deployment
jobs passed.

Additional evidence:

- [Successful CI/CD pipeline](evidence/final-project-deploy-green.png)
- [Automated Terraform provisioning](evidence/final-project-automated-terraform.png)
- [Automated Ansible configuration](evidence/final-project-automated-ansible.png)
- [API integration](evidence/final-project-api-integration.png)
- [Kubernetes rollout](evidence/final-project-rollout.png)
- [End-to-end smoke tests](evidence/final-project-smoke-tests.png)

## 14. Final Project Demo Video

[Watch the Final Project Demonstration](https://drive.google.com/file/d/13RDmaeMdE3VY1iNese78WtRjpASIFf49/view?usp=sharing)

The recorded demonstration shows a live application
update from version 1.0.0 to 1.0.1, required security
checks, automated CI/CD deployment, Kubernetes
verification, CloudWatch monitoring and design decisions.

## 15. Final Infrastructure Teardown

Following the recorded demonstration, all final-project
AWS infrastructure was destroyed.

- Dev: 4 resources destroyed.
- Prod: 4 resources destroyed.
- Both Terraform states are empty.
- No custom AMIs or snapshots remain.
- No unattached EBS volumes remain.
- Final-project Kubernetes namespace deleted.
- API bridge service disabled.
- Workstation and GitHub Actions runner preserved.

Teardown evidence:

- [Dev destroy](evidence/dev-destroy.txt)
- [Prod destroy](evidence/prod-destroy.txt)
- [Final teardown verification](evidence/teardown.txt)
