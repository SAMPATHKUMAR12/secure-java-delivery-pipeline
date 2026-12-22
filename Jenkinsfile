pipeline {
    agent any

    environment {
        JAVA_HOME = '/opt/jdk-21'
    }

    options {
        timeout(time: 20, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
        disableConcurrentBuilds(abortPrevious: true)
    }

    stages {
        stage('Build and Test') {
            steps {
                sh './mvnw -B clean verify'
            }
            post {
                always {
                    junit 'target/surefire-reports/*.xml'
                }
            }
        }

        stage('SonarQube Quality Gate') {
            when {
                anyOf {
                    branch 'main'
                    changeRequest()
                }
            }
            environment {
                SONAR_TOKEN = credentials('sonar-token')
            }
            steps {
                sh '''
                    if [ -n "${CHANGE_ID:-}" ]; then
                        set -- "-Dsonar.pullrequest.key=$CHANGE_ID" \
                               "-Dsonar.pullrequest.branch=$CHANGE_BRANCH" \
                               "-Dsonar.pullrequest.base=$CHANGE_TARGET"
                    else
                        set -- "-Dsonar.branch.name=$BRANCH_NAME"
                    fi
                    ./mvnw -B org.sonarsource.scanner.maven:sonar-maven-plugin:sonar \
                        -Dsonar.qualitygate.wait=true "$@"
                '''
            }
        }
    }
}
