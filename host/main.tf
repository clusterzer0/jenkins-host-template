# A Jenkins host on Docker. This is the whole deployment: a module call, pinned.
#
# Nothing here is a copy of the platform. The platform (the Terraform module, the
# images it builds, the reconciler) stays in clusterzer0/jenkins-platform and is
# fetched at the exact version named by `ref` below. The configuration Jenkins
# runs (../casc, ../jobs, ../pipelines) is this repository itself: the
# controller pulls it from `gitops_repo_url`, so your fork configures itself.
#
#   ./make-secrets.sh                              # passwords into ./secrets (git-ignored)
#   cp terraform.tfvars.example terraform.tfvars   # set gitops_repo_url to YOUR fork
#   terraform init && terraform apply
#
# To take a platform update, change `ref`, then `terraform init -upgrade` and
# `terraform plan`. Nothing changes until you do that.

terraform {
  required_version = ">= 1.5"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

# A module cannot configure its own provider. On the local Docker daemon this
# block does no harm (null reads DOCKER_HOST, else the default socket); it is
# here so a remote daemon is one variable away.
provider "docker" {
  host = var.docker_host
}

module "jenkins" {
  # Keep the "//terraform/modules/docker" part exactly: the module finds the files
  # it builds its images from relative to itself, so it needs the whole platform
  # repository checked out around it, which Terraform does for a git source.
  #
  # `ref` is a release tag. A tag does not move, so this deployment cannot change
  # underneath you. (PENDING: the platform has no release tag yet; see the README.)
  source = "git::https://github.com/clusterzer0/jenkins-platform.git//terraform/modules/docker?ref=v0.1.0"

  gitops_repo_url    = var.gitops_repo_url
  gitops_branch      = var.gitops_branch
  jenkins_port       = var.jenkins_port
  jenkins_public_url = "http://localhost:${var.jenkins_port}/"
  secrets_dir        = var.secrets_dir
  name_prefix        = var.name_prefix
}

output "url" {
  value = module.jenkins.url
}

output "admin_login" {
  value = module.jenkins.admin_login
}
