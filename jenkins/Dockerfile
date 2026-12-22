FROM jenkins/jenkins:lts-jdk21

ENV JAVA_OPTS="-Djenkins.install.runSetupWizard=false -Xmx1g"
ENV CASC_JENKINS_CONFIG=/usr/share/jenkins/casc/jenkins.yaml

# JDK used to build the app, separate from the Java that runs Jenkins
COPY --from=eclipse-temurin:21-jdk /opt/java/openjdk /opt/jdk-21

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

COPY jenkins.yaml /usr/share/jenkins/casc/jenkins.yaml
