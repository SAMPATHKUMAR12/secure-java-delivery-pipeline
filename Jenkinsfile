pipeline {
    agent any

    environment {
        JAVA_HOME = '/opt/jdk-21'
    }

    options {
        timeout(time: 45, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '10'))
        disableConcurrentBuilds(abortPrevious: true)
    }

    stages {
        stage('Trivy Code Scan') {
            steps {
                sh '''
                    trivy fs --scanners vuln,secret \
                        --severity HIGH,CRITICAL --ignore-unfixed \
                        --skip-dirs target --timeout 15m \
                        --exit-code 1 .
                '''
            }
        }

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

        stage('Build Image') {
            steps {
                script {
                    env.IMAGE = "welcome-app:${env.BUILD_NUMBER}-${env.GIT_COMMIT.substring(0, 7)}"
                }
                sh 'docker build --pull -t "$IMAGE" .'
            }
        }


        stage('Trivy Image Scan') {
            steps {
                sh '''
                    trivy image --scanners vuln \
                        --severity HIGH,CRITICAL --ignore-unfixed \
                        --timeout 15m --exit-code 1 "$IMAGE"
                '''
            }
        }

        stage('Generate SBOM') {
            steps {
                sh 'trivy image --format cyclonedx --output sbom.cdx.json "$IMAGE"'
                archiveArtifacts artifacts: 'sbom.cdx.json', fingerprint: true
            }
        }

        stage('ZAP Dynamic Scan') {
            steps {
                sh 'sh scripts/zap-scan.sh "$IMAGE"'
            }
            post {
                always {
                    archiveArtifacts artifacts: 'zap-report/*', allowEmptyArchive: true
                }
            }
        }

        stage('Publish Image') {
            when {
                branch 'main'
            }
            environment {
                GHCR = credentials('ghcr-token')
            }
            steps {
                sh '''
                    set +x
                    export DOCKER_CONFIG="$(mktemp -d)"
                    trap 'rm -rf "$DOCKER_CONFIG"' EXIT
                    TARGET="ghcr.io/sampathkumar12/$IMAGE"

                    printf '%s' "$GHCR_PSW" | docker login ghcr.io -u "$GHCR_USR" --password-stdin
                    docker tag "$IMAGE" "$TARGET"
                    docker push "$TARGET"
                    docker image rm "$TARGET"
                '''
            }
            post {
                success {
                    echo "Published ghcr.io/sampathkumar12/${env.IMAGE}"
                }
            }
        }
    }

    post {
        cleanup {
            sh '[ -z "${IMAGE:-}" ] || docker image rm -f "$IMAGE" || true'
        }
    }
}
