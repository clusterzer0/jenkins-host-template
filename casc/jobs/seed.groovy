// Job DSL, run by JCasC at load/reload time (so it is trusted, not sandboxed).
//
// This defines exactly one job, `gitops-seed`. The seed polls the repo and, when
// anything changes, runs pipelines/seed.Jenkinsfile, which applies every
// jobs/*.groovy file. Jobs removed from git are deleted from Jenkins.
//
// This is a plain .groovy file on purpose: JCasC substitutes ${...} inside YAML
// but never inside a file it only references, so there is no escaping to get
// wrong. Environment comes from System.getenv.

def repoUrl = System.getenv('GITOPS_REPO_URL')
// Not named `branch`: a local variable of that name would shadow the DSL's own
// branch(...) method inside the closures below.
def gitopsBranch = System.getenv('GITOPS_BRANCH') ?: 'main'

if (!repoUrl) {
  throw new IllegalStateException('GITOPS_REPO_URL is not set')
}

pipelineJob('gitops-seed') {
  description('Applies jobs/*.groovy from git. Do not edit in the UI: this job is recreated from casc/jobs/seed.groovy.')

  definition {
    cpsScm {
      scm {
        git {
          remote {
            url(repoUrl)
            credentials('gitops-repo')
          }
          branch('*/' + gitopsBranch)
        }
      }
      scriptPath('pipelines/seed.Jenkinsfile')
      lightweight(true)
    }
  }

  // Poll every ~2 minutes. Polling needs no inbound network path, which suits a
  // controller that is not reachable from the internet. See the platform repository's docs/OPERATIONS.md
  // for swapping it for a webhook.
  triggers {
    scm('H/2 * * * *')
  }
}
