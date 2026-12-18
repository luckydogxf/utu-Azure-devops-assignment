# utu-Azure-devops-assignment

 Set up an Azure subscription context, provision two Virtual Networks (VNets) with non-overlapping IP address spaces, and configure bidirectional VNet peering between them. Build a containerised sample application with Kubernetes manifests, and implement a CI/CD pipeline to build, push and deploy the application to an Azure Kubernetes Service (AKS) cluster.
Scope and deliverables
1.	Subscription and governance: select or create the target Azure subscription, register the required resource providers, and group resources logically under a resource group.
2.	Networking and VNet peering: create two VNets (for example, 10.10.0.0/16 and 10.20.0.0/16) and configure peering in both directions (allow-vnet-access), so workloads can communicate privately over the Azure backbone.
3.	Application codebase and Kubernetes manifests: develop a lightweight service with a Dockerfile and declarative Kubernetes manifests (Deployment and Service, with optional Ingress or health probes).
4.	CI/CD pipeline: automate code checks, container image builds, registry pushes (such as Azure Container Registry), and rolling deployments to Kubernetes on code changes.

