# ACS730 Assignment 2
## Configuration Management and Golden AMI

## 1. Introduction

The objective of this assignment was to separate infrastructure provisioning from configuration management using Terraform, Ansible, GitHub Actions and Packer.

I used Terraform to provision AWS infrastructure, Ansible to configure EC2 instances, and Packer to create a golden AMI containing the application configuration. I also compared the boot-to-ready time of both deployment approaches.

## 2. Dynamic Inventory

I used the amazon.aws.aws_ec2 dynamic inventory plugin to automatically discover EC2 instances in the us-east-1 region.

Terraform assigned tags to the instances, including Project=acs730, Lab=assignment2 and Role=web. These tags allowed Ansible to identify the appropriate web servers without maintaining a static list of IP addresses or instance IDs.

This approach allows instances to be replaced or scaled without manually updating the inventory.

Evidence: evidence/inventory-graph.txt

## 3. Reusable Ansible Role

I organized the application configuration into a reusable Ansible role called webserver.

The role performs the following tasks:

- Installs the required application packages.
- Creates an unprivileged service account.
- Creates the application directory.
- Generates the landing page using a Jinja2 template.
- Installs the systemd service.
- Enables and starts the web service.
- Restarts the service through a handler when required.

The role separates tasks, defaults, handlers and templates, making the configuration easier to maintain and reuse.

Running the application under an unprivileged service account also reduces the security risks associated with running applications as root.

Evidence:
- evidence/role-tree.txt
- evidence/template-rendered.txt

## 4. Idempotency

I executed the Ansible playbook twice consecutively against two EC2 instances.

| Result | First Run | Second Run |
|---|---:|---:|
| Successful tasks per instance | 8 | 7 |
| Changed tasks per instance | 6 | 0 |
| Failed tasks | 0 | 0 |
| Unreachable instances | 0 | 0 |

The first run configured both instances and started the web service. The second run returned changed=0 and failed=0 on both instances.

This demonstrates idempotency because Ansible recognized that the desired configuration was already present and did not make unnecessary changes or restart the service.

Evidence:
- evidence/idempotency-run1.txt
- evidence/idempotency-run2.txt

## 5. GitHub Actions Integration

I integrated Ansible into the GitHub Actions workflow named assignment2-configure.yml.

The workflow installs the required dependencies, configures AWS credentials, initializes Terraform and generates a Terraform plan.

When manually triggered with apply enabled, Terraform provisions the infrastructure and the Ansible convergence step runs immediately afterward.

I selected AWS Systems Manager (SSM) as the connection mechanism between the GitHub Actions runner and the EC2 instances.

SSM allows Ansible to configure instances without opening inbound SSH port 22 or maintaining long-lived SSH keys. The instances use LabInstanceProfile, while the runner authenticates using temporary AWS credentials stored in GitHub Secrets.

The SSM connection also uses an S3 bucket to transfer Ansible files.

The workflow waits for the SSM agent to become available before executing the playbook.

Evidence: evidence/pipeline-run.png

## 6. Golden AMI with Packer

I used HashiCorp Packer to build a golden AMI based on Amazon Linux 2023.

The same reusable Ansible role was used during the image-building process to configure the application, create the service account, render the landing page and enable the systemd service.

Unlike the converge-on-boot approach, the golden AMI already contains the application configuration before an instance is launched.

I validated the image by launching a new EC2 instance and successfully retrieving the application landing page over HTTP without running Ansible again.

Evidence:
- evidence/packer-build.txt
- evidence/ami-describe.json
- evidence/golden-ami.png

## 7. Boot-to-Ready Performance Comparison

I launched two new t3.micro EC2 instances using the same subnet, security group and instance profile to compare the two deployment approaches.

For both approaches, the timer started immediately before the EC2 launch request and stopped when the web application successfully responded to an HTTP request.

| Deployment Approach | Boot-to-Ready Time |
|---|---:|
| Ansible converge-on-boot | 77 seconds |
| Packer golden AMI | 20 seconds |

The golden AMI reduced the boot-to-ready time by 57 seconds, representing approximately a 74% reduction.

The Ansible approach took longer because it included instance initialization, SSM agent registration, configuration tasks and service startup.

The golden AMI already contained the required application configuration and only needed to boot and start the web service.

These measurements represent one trial per approach and exclude the time required to build the golden AMI.

Evidence:
- evidence/boot-to-ready-ansible.txt
- evidence/boot-to-ready-golden.txt

## 8. Deployment Strategy Recommendation

### Frequent deployments: dozens of deployments per day

I would recommend the golden AMI approach for environments that deploy frequently or use Auto Scaling.

My results showed that the golden AMI became available in 20 seconds compared to 77 seconds for Ansible convergence. This faster startup is particularly useful when an Auto Scaling group needs to respond quickly to increased demand.

Golden AMIs also reduce package and configuration drift because instances launched from the same image start with a consistent configuration.

However, security patches require the image to be rebuilt, tested and deployed. Without an automated image-building pipeline, this can increase patch latency.

### Infrequent deployments: approximately once per month

I would recommend Ansible convergence for environments with infrequent deployments and long-lived instances.

Ansible allows administrators to apply configuration changes and security patches to existing instances without rebuilding an entire image or replacing the infrastructure.

Although my Ansible deployment took 77 seconds, the additional 57 seconds would have minimal impact on an environment that deploys only once per month.

However, installing packages at deployment time can introduce package drift if versions are not pinned. Regular Ansible runs can help detect and correct configuration drift.

### Overall recommendation

Both approaches are useful depending on the operational requirements.

For frequently replaced or automatically scaled instances, I would use golden AMIs. For long-lived instances that require regular configuration updates, I would use Ansible.

A hybrid approach can also use Ansible as the common configuration source for both image creation and ongoing configuration management.

## 9. Resource Cleanup

After completing the experiments, I terminated the two timing-test instances and used Terraform destroy to remove the two Terraform-managed EC2 instances and their security group.

I deregistered the golden AMI and separately deleted its underlying EBS snapshot.

Deregistering an AMI alone is insufficient because the associated EBS snapshot can remain in AWS and continue to incur storage charges.

The Assignment 2 Terraform state was empty after destruction.

The cleanup-check script reported no remaining custom AMIs, owned snapshots or unattached EBS volumes. It identified the retained coursework workstation and items associated with earlier coursework, which were outside the scope of this assignment.

Evidence: evidence/teardown.txt

## 10. Conclusion

This assignment demonstrated how Terraform, Ansible, GitHub Actions and Packer can work together to automate infrastructure provisioning, configuration management and application deployment.

Dynamic inventory eliminated the need for manually maintained host lists, while the reusable Ansible role ensured consistent configuration. The second Ansible run confirmed idempotency with changed=0 and failed=0 on both instances.

GitHub Actions automated provisioning and configuration through AWS Systems Manager without opening inbound SSH access.

The golden AMI achieved a 74% reduction in boot-to-ready time in my experiment.

Overall, the choice between Ansible convergence and golden AMIs depends on deployment frequency, scalability, security patching requirements, configuration consistency and the expected lifecycle of the infrastructure.
