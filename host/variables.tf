variable "gitops_repo_url" {
  description = "The repository Jenkins pulls its configuration from: YOUR FORK of this repository (the one holding casc/, jobs/ and pipelines/). HTTPS URL. For a private fork put a read-only token in <secrets_dir>/gitops_token."
  type        = string
}

variable "gitops_branch" {
  description = "Branch of that repository to follow."
  type        = string
  default     = "main"
}

variable "jenkins_port" {
  description = "Host port the web UI is published on (127.0.0.1 only)."
  type        = number
  default     = 8080
}

variable "secrets_dir" {
  description = "Directory holding the password files, made by ./make-secrets.sh. Resolved against the directory you run terraform from."
  type        = string
  default     = "./secrets"

  # Docker bind-mounts a MISSING file as an empty directory, silently, and the
  # reconciler then fails with "gitops_bot_password is not set" after a 3 minute wait.
  validation {
    condition = alltrue([
      for n in ["jenkins_admin_password", "gitops_bot_password", "build_runner_password", "gitops_token"] :
      fileexists("${var.secrets_dir}/${n}")
    ])
    error_message = "secrets_dir must contain jenkins_admin_password, gitops_bot_password, build_runner_password and gitops_token (the last may be empty). Run ./make-secrets.sh."
  }
}

variable "name_prefix" {
  description = "Prefix for every Docker object created. Change it to run a second copy side by side."
  type        = string
  default     = "jenkins-host"
}

variable "docker_host" {
  description = "Docker daemon. null = DOCKER_HOST or the default socket."
  type        = string
  default     = null
}
