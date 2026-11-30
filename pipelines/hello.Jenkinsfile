// A smoke test for the pipeline machinery. If this runs, the controller can
// check out the repo, schedule a build, and execute a step.
pipeline {
  agent any

  options {
    timestamps()
    buildDiscarder(logRotator(numToKeepStr: '10'))
  }

  stages {
    stage('Hello') {
      steps {
        echo "Running on ${env.NODE_NAME} for ${env.JOB_NAME} #${env.BUILD_NUMBER}"
        sh 'git log -1 --format="repo is at %h: %s"'
        sh 'java -version'
      }
    }
  }

  post {
    always { cleanWs() }
  }
}
