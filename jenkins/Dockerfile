FROM jenkins/jenkins:lts-jdk21

ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false -Xmx1g"
ENV CASC_JENKINS_CONFIG=/usr/share/jenkins/casc/jenkins.yaml

# JDK used to build the app, separate from the Java that runs Jenkins
COPY --from=eclipse-temurin:21-jdk /opt/java/openjdk /opt/jdk-21

# Docker client: builds images using the host's Docker engine
COPY --from=docker:29-cli /usr/local/bin/docker /usr/local/bin/docker
COPY --from=docker:29-cli /usr/local/libexec/docker/cli-plugins/docker-buildx /usr/local/libexec/docker/cli-plugins/docker-buildx

# Pinned on purpose: never use "latest" for a security tool
COPY --from=aquasec/trivy:0.77.0 /usr/local/bin/trivy /usr/local/bin/trivy

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

COPY jenkins.yaml /usr/share/jenkins/casc/jenkins.yaml
