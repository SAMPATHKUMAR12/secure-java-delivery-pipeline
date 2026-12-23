FROM eclipse-temurin:21-jre-alpine

RUN apk upgrade --no-cache \
    && addgroup -S app \
    && adduser -S app -G app

WORKDIR /app
COPY target/welcome-app-*.jar app.jar

USER app
EXPOSE 8081

HEALTHCHECK --interval=10s --timeout=3s --start-period=20s \
    CMD wget -qO- http://127.0.0.1:9090/actuator/health || exit 1

ENTRYPOINT ["java", "-jar", "app.jar"]
