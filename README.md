# Secure Java Delivery Pipeline

[![Quality Gate](https://sonarcloud.io/api/project_badges/measure?project=SAMPATHKUMAR12_secure-java-delivery-pipeline&metric=alert_status)](https://sonarcloud.io/project/overview?id=SAMPATHKUMAR12_secure-java-delivery-pipeline)
[![Coverage](https://sonarcloud.io/api/project_badges/measure?project=SAMPATHKUMAR12_secure-java-delivery-pipeline&metric=coverage)](https://sonarcloud.io/project/overview?id=SAMPATHKUMAR12_secure-java-delivery-pipeline)

A Jenkins pipeline that checks every pull request for bugs, vulnerable libraries, leaked secrets and runtime weaknesses, and only publishes a container image once every check has passed.

The app is a small Spring Boot welcome page. The pipeline around it is the point of the project.

![Pipeline stages in Jenkins](docs/images/pipeline.png)

## How it works

```mermaid
flowchart LR
    A[Trivy<br/>code scan] --> B[Maven<br/>build and test]
    B --> C[SonarQube<br/>quality gate]
    C --> D[Docker<br/>build image]
    D --> E[Trivy<br/>image scan]
    E --> F[SBOM]
    F --> G[OWASP ZAP<br/>dynamic scan]
    G -->|main only| H[Publish<br/>to GHCR]
```

If a stage fails, the pipeline stops there. Every stage except publishing also runs on pull requests, and a failed check blocks the merge.

| Stage | Tool | Fails when |
|---|---|---|
| Code scan | Trivy | A library has a fixable high or critical vulnerability, or a secret is found |
| Build and test | Maven, JUnit, JaCoCo | The build or a test fails |
| Quality and SAST | SonarQube Cloud | The quality gate fails |
| Image scan | Trivy | The image has a fixable high or critical vulnerability |
| SBOM | Trivy (CycloneDX) | The SBOM cannot be generated |
| DAST | OWASP ZAP full scan | A medium or high risk is found in the running app |
| Publish | GitHub Container Registry | Runs only on `main`, after all other stages |

## The gates in action

**[PR #4](https://github.com/SAMPATHKUMAR12/secure-java-delivery-pipeline/pull/4): SonarQube caught a bug that the unit tests missed.**
I planted a common Java mistake to test the gate: comparing strings with `==`. The unit tests passed because Java reuses string literals, but real requests would have failed. SonarQube rated the new code C for reliability, failed the quality gate, and passed only after the fix in the same PR.

![SonarQube quality gate and Jenkins check failing on PR #4](docs/images/failed-checks.png)

**[PR #6](https://github.com/SAMPATHKUMAR12/secure-java-delivery-pipeline/pull/6): ZAP tested the running app.**
The first scan failed the build with one high and three medium risks, although every earlier stage had passed. Adding security headers and moving the health endpoint to a private port cleared the medium ones.

![Summary of the first ZAP scan: one high, three medium and five low risks](docs/images/zap-first-scan.png)

The high one was a reported source code disclosure. I traced it to the rule's logic and found a false positive: the API repeats the visitor's name, so its responses always differ. That one rule is ignored, with the reason recorded in [`zap-scan.sh`](scripts/zap-scan.sh).

**[PR #8](https://github.com/SAMPATHKUMAR12/secure-java-delivery-pipeline/pull/8): Fixing an unstable scan.**
ZAP crashed on `main` during its browser-based XSS test, after passing on the PR. I limited its threads and gave it more memory instead of turning the test off.

Sample reports: [ZAP report](docs/reports/zap-report.html) (download to view) and [SBOM](docs/reports/sbom-sample.json).

## Design decisions

- **Trunk-based development.** `main` is the only long-lived branch. Changes arrive through short-lived branches and small, squashed PRs.
- **Jenkins as code.** Plugins, users, credentials and the job are defined in [`jenkins/`](jenkins), so there is no manual setup in the UI.
- **Build once.** The image contains the same JAR that was tested, and the image that was scanned is the one that gets published.
- **One tool for several checks.** Trivy covers dependencies, secrets, the image and the SBOM, which keeps the pipeline simple.
- **Pinned scanner versions.** Trivy was hit by a supply chain attack in March 2026 that also affected its `latest` image, so scanner versions are fixed.
- **No builds from forks.** This is a public repo, and building a stranger's PR would run their code on my machine.
- **Secrets stay out of Git.** They are read from a local `.env` file and stored as Jenkins credentials.
- **Hardened container.** It runs as a non-root user on a small JRE image, and the health endpoint is only reachable from inside the container.

## Run the app

No login is needed. Newer tags are on the [package page](https://github.com/users/SAMPATHKUMAR12/packages/container/package/welcome-app).

```bash
docker run --rm -p 127.0.0.1:8081:8081 ghcr.io/sampathkumar12/welcome-app:7-239407c
```

Then open http://localhost:8081.

To build it yourself with Java 21:

```bash
./mvnw clean verify
./mvnw spring-boot:run
```

## Run the pipeline

You need Docker with about 8 GB of memory, a GitHub account and a free SonarQube Cloud account.

1. Fork this repo and import it into SonarQube Cloud. Turn off automatic analysis.
2. Replace my GitHub username and repo URL in `jenkins/jenkins.yaml`, the `Jenkinsfile` and the `Dockerfile`, and the Sonar keys in `pom.xml`.
3. Create the settings file and fill in your own values:
   ```bash
   cd jenkins
   cp .env.example .env
   ```
4. Start Jenkins and open http://localhost:8080:
   ```bash
   docker compose up -d --build
   ```

| Token | Permissions |
|---|---|
| `GITHUB_TOKEN` | Fine-grained: contents (read), pull requests (read), commit statuses (write) |
| `SONAR_TOKEN` | SonarQube Cloud personal token |
| `GHCR_TOKEN` | Classic: `write:packages` |

## Limitations and next steps

This setup runs on one laptop. For a team, I would change the following:

- **Isolated build agents.** Jenkins currently builds on its own node and uses the host's Docker socket, which gives it full control of Docker.
- **Webhooks instead of polling.** GitHub cannot reach a local Jenkins, so it checks for changes every two minutes.
- **HTTPS**, handled by a load balancer or ingress.
- **Signed images** with Cosign, and a Kubernetes policy that rejects unsigned ones.
- **Pinning by digest** for base images and tools, because tags can be moved.
