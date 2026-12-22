Azure Infrastructure Setup
1. Objective
Provision a secure, shared Linux environment for the FinOps360 Cloud and DevOps portfolio project.
2. Infrastructure Components
Resource	Configuration
Resource Group	rg-finops360-dev
Virtual Network	vnet-finops360-dev
VNet CIDR	10.10.0.0/16
Subnet	snet-devops
Subnet CIDR	10.10.1.0/24
Network Security Group	nsg-finops360-devops
Virtual Machine	vm-finops360-devops
Operating System	Ubuntu Linux
Authentication	SSH public key
Administrator	devopsadmin
Additional User	goldi
3. Network Architecture
flowchart TD
    A[Hridayesh Laptop] -->|SSH TCP 22| C[Azure Public IP]
    B[Goldi Laptop] -->|SSH TCP 22| C
    C --> D

    subgraph RG[Azure Resource Group]
        subgraph VNET[VNet - 10.10.0.0/16]
            subgraph SUBNET[Subnet - 10.10.1.0/24]
                D[Network Security Group] --> E[Ubuntu VM]
                E --> F[devopsadmin]
                E --> G[goldi]
            end
        end
    end

    E -->|Git over SSH| H[GitHub Repository]
4. Network Security
Priority	Rule	Source	Port	Action
100	Allow-SSH-Hridayesh	Authorized IP /32	22	Allow
110	Allow-SSH-Goldie	Authorized IP /32	22	Allow
120	Deny-Other-SSH	Any	22	Deny
The NSG is associated with the subnet to restrict inbound SSH access.
5. Implementation Procedure
1.	Verified Azure subscription access.
2.	Created a dedicated resource group.
3.	Created the virtual network and subnet.
4.	Configured the network security group.
5.	Generated individual ED25519 SSH keys.
6.	Provisioned the Ubuntu virtual machine.
7.	Configured separate Linux user accounts.
8.	Validated SSH connectivity.
9.	Validated outbound HTTPS and DNS connectivity.
10.	Configured individual GitHub SSH authentication.
6. Security Practices
•	Individual Linux user accounts.
•	Public key authentication.
•	Passphrase-protected administrator SSH key.
•	Restricted SSH source IP addresses.
•	Separate Azure and GitHub authentication credentials.
•	Least privilege access.
•	No private keys or credentials stored in Git.
7. Cost Optimization
•	Use appropriately sized virtual machines.
•	Deallocate the VM when not in use.
•	Avoid unnecessary paid networking services.
•	Monitor Azure resource consumption and billing.
•	Review persistent disk and public IP charges.
8. Validation
•	Azure VM provisioning: Successful.
•	Individual SSH access: Successful.
•	DNS resolution: Successful.
•	Outbound HTTPS connectivity: Successful.
•	Linux resource checks: Completed.
•	GitHub authentication: Successful.
9. Lessons Learned
•	Authentication and authorization are different concepts.
•	Subnet-level NSGs provide centralized network filtering.
•	Azure public IP addresses are mapped externally to guest network interfaces.
•	Individual SSH credentials improve accountability.
•	VM deallocation is necessary to avoid idle compute charges.
10. Future Improvements
•	Infrastructure provisioning using Terraform.
•	Automated server configuration using Ansible.
•	Centralized monitoring and alerting.
•	Automated security validation.
