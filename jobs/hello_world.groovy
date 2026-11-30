// Job DSL, sandboxed. `gitopsRepoUrl` and `gitopsBranch` are passed in by
// pipelines/seed.Jenkinsfile (additionalParameters).
//
// File names must be identifiers (letters, digits, underscores; no hyphens) or
// Job DSL refuses to run them. The job NAME below may contain hyphens.
//
// One file per job keeps pull requests small and reviewable: adding, changing
// or deleting a job is adding, changing or deleting one file.

// Parameters from the seed arrive as script-level variables. Copy them into
// locals BEFORE using them in nested closures: inside `remote { ... }` a bare
// name is looked up on the DSL delegate first (RemoteContext.getProperty),
// which the sandbox forbids. A local variable is resolved lexically and is not.
// (The local is called repoBranch, not branch: `branch` is also a DSL method.)
def repoUrl    = gitopsRepoUrl
def repoBranch = gitopsBranch

pipelineJob('hello-world') {
  description('Smoke test for the pipeline machinery. Defined in jobs/hello_world.groovy.')

  definition {
    cpsScm {
      scm {
        git {
          remote {
            url(repoUrl)
            credentials('gitops-repo')
          }
          branch('*/' + repoBranch)
        }
      }
      scriptPath('pipelines/hello.Jenkinsfile')
      lightweight(true)
    }
  }
}
