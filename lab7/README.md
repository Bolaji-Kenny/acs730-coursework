# Lab 7 - Kubernetes Fundamentals and CI/CD

## 1. Installed tools

| Tool | Version |
|---|---|
| kubectl | v1.31.1 |
| kind | v0.24.0 |
| kubeconform | v0.8.0 |
| Docker | v25.0.14 |

The Kubernetes cluster is named acs730, and the
application resources are deployed in the lab7 namespace.

## 2. Why kind on EC2 instead of Amazon EKS?

Although eks:CreateCluster is permitted in the Learner
Lab, I chose kind because of the $50 lab budget.

An EKS cluster under standard support costs $0.10 per
hour for the control plane alone. Running it for 730
hours would cost $73 per month before adding worker
nodes, storage or networking charges.

A Linux t3.large instance in us-east-1 costs approximately
$0.0832 per hour, or $60.74 per month if left running
continuously. Using kind avoids the additional EKS
control-plane charge and allows me to stop the workstation
when it is not needed.

This makes kind more suitable for short-lived learning
environments. However, unlike EKS, kind does not provide
a managed, highly available production control plane.

Pricing references:
- https://aws.amazon.com/eks/pricing/
- https://aws.amazon.com/ec2/pricing/on-demand/

## 3. Labels and selectors

Labels are key-value pairs attached to Kubernetes
resources. Selectors allow other resources to identify
and manage objects with matching labels.

In this lab, the Deployment and Service use the
app=acs730-lab4 label to identify the application Pods.

If a Service selector does not match the Pod labels,
the Pods can still be healthy, but the Service will
have no matching backend endpoints and application
requests will fail.

A Deployment selector must also match the labels in
its Pod template.

## 4. Kubernetes deployment and self-healing

I reused the Flask application from Lab 4 without
creating new application code.

The application image was built using Docker and loaded
into kind because the kind node uses its own containerd
image store.

The application was deployed declaratively using a
Namespace, ConfigMap, Secret, Deployment and Service.

Readiness probes determine whether a Pod should receive
traffic, while liveness probes determine whether a
container needs to be restarted.

I tested scaling and deleted a Pod to demonstrate that
the Deployment automatically creates a replacement.

The application was accessible through NodePort 30080.

## 5. Why a self-hosted runner?

The kind Kubernetes API server is bound to the local
loopback interface of the EC2 workstation.

A GitHub-hosted runner runs on a separate machine and
cannot reach this local API endpoint. Giving it
additional Kubernetes permissions would not solve
the network reachability problem.

I registered a self-hosted runner on the EC2 workstation
as a systemd service. This allows the runner to access
the local Docker daemon and Kubernetes cluster.

## 6. Security and residual risk

Using a self-hosted runner with a public repository
creates a security risk because untrusted workflow code
could execute directly on the workstation and potentially
access local files, Docker and AWS instance-profile
credentials.

The following mitigations were applied:

- The self-hosted deployment workflow does not run
  automatically on pull requests.
- Automatic deployments are restricted to pushes to main.
- Pull request manifest validation uses a separate
  GitHub-hosted runner.
- GitHub workflow token permissions are restricted to
  contents: read.
- Kubernetes deployment uses a dedicated ServiceAccount
  with a namespace-scoped Role and RoleBinding.
- The deployment kubeconfig is stored outside the
  repository with restricted file permissions.
- RBAC tests confirm that the deployer can patch
  deployments in lab7 but cannot read or delete Secrets
  or list cluster nodes.

Residual risk:

These controls reduce the attack surface but do not
eliminate the risk. A compromised maintainer account,
malicious code merged into main, or a compromised
workflow dependency could still execute code on the
self-hosted runner.

Access to the Docker daemon can provide root-equivalent
access to the workstation. Kubernetes RBAC does not
restrict operating system or AWS permissions. Permission
to modify Deployments may also allow indirect access
to Secrets through workloads.

The runner must therefore be stopped and deregistered
after the lab, and the EC2 workstation must be stopped
to avoid unnecessary charges.

## 7. CI/CD and rollout verification

The deployment workflow builds the application image,
tags it with the Git commit SHA, loads it into kind,
updates the Deployment and verifies the rollout using
kubectl rollout status with a timeout.

I demonstrated a successful deployment and then
introduced an invalid readiness probe to simulate
a failed rollout.

The invalid probe prevented the new Pod from becoming
Ready. The rollout exceeded its progress deadline,
causing the GitHub Actions workflow to fail.

The previous healthy replicas continued serving traffic.

I used kubectl rollout undo to restore the previously
working Deployment configuration.

A Kubernetes rollback changes the live cluster state,
not the Git repository. Therefore, I also restored the
working workflow configuration to prevent the same
failure from being deployed again.

## 8. Evidence

### Week 9

- week09-nodes.txt
- week09-pods.txt
- week09-curl.txt
- week09-scaling.txt
- week09-self-healing.txt
- week09-app-response.txt
- week09-kubectl-get-all.txt

### Week 10

- week10-runner-idle.png
- week10-deploy-green.png
- week10-deploy-red.png
- week10-rollout-undo.txt
- week10-auth-can-i.txt

Additional evidence includes deployer authentication,
RBAC verification, failed rollout diagnostics and
successful deployment from GitHub Container Registry.
