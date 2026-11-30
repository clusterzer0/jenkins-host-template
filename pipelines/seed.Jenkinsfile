// Applies every jobs/*.groovy file to this controller (the "seed" step).
//
// Runs whenever the repo changes (polled by the gitops-seed job). Because it
// runs as a normal pipeline, a bad job script fails visibly here, in a build
// log, instead of silently at 2am.
pipeline {
  agent any

  options {
    timestamps()
    disableConcurrentBuilds()
    buildDiscarder(logRotator(numToKeepStr: '30'))
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
      }
    }

    stage('Apply job definitions') {
      steps {
        // removedJobAction DELETE is the GitOps half of this step: a job whose
        // file is deleted from git is deleted from Jenkins. Only jobs this seed
        // created earlier are considered, so hand-made jobs and the seed itself
        // are never removed.
        //
        // sandbox: true runs the scripts under Jenkins script security, so a
        // pull request cannot use a job file to execute arbitrary Groovy on the
        // controller. The Job DSL API is allowed in the sandbox; most other
        // things are not, and that is intended.
        jobDsl(
          targets: 'jobs/*.groovy',
          removedJobAction: 'DELETE',
          removedViewAction: 'DELETE',
          lookupStrategy: 'SEED_JOB',
          sandbox: true,
          additionalParameters: [
            gitopsRepoUrl: env.GITOPS_REPO_URL,
            gitopsBranch : env.GITOPS_BRANCH ?: 'main'
          ]
        )
      }
    }
  }
}
