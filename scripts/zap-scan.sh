#!/bin/sh
# Starts the image on a private network, attacks it with OWASP ZAP,
# and fails if ZAP finds a medium or high risk.
set -eu

IMAGE="$1"
ZAP_IMAGE="ghcr.io/zaproxy/zaproxy:2.17.1"
APP="zap-target"
NETWORK="zap-net"
REPORT_DIR="$WORKSPACE/zap-report"

cleanup() {
    docker rm -f "$APP" zap-scanner >/dev/null 2>&1 || true
    docker network rm "$NETWORK" >/dev/null 2>&1 || true
}
trap cleanup EXIT
cleanup

rm -rf "$REPORT_DIR"
mkdir -p "$REPORT_DIR"

# Accepted risk 10106 (HTTP only): the test runs on a private network.
# In production, HTTPS would be handled by a load balancer or ingress.
printf '10106\tIGNORE\t(HTTP Only Site)\n' > "$REPORT_DIR/zap-rules.conf"

# False positive 43 (source code disclosure): the API repeats the name it
# receives, so responses always differ. The app never reads files from input.
# Remove this exception if an endpoint ever loads files.
printf '43\tIGNORE\t(Source Code Disclosure - File Inclusion)\n' >> "$REPORT_DIR/zap-rules.conf"

docker network create "$NETWORK" >/dev/null
docker run -d --name "$APP" --network "$NETWORK" --memory 512m "$IMAGE" >/dev/null

echo "Waiting for the app to become healthy..."
tries=0
until [ "$(docker inspect -f '{{.State.Health.Status}}' "$APP")" = "healthy" ]; do
    tries=$((tries + 1))
    if [ "$tries" -ge 30 ]; then
        echo "The app did not start in time:"
        docker logs "$APP"
        exit 1
    fi
    sleep 3
done

# Share only the report folder with ZAP, not the whole Jenkins volume
docker run --rm --name zap-scanner --network "$NETWORK" --cpus 2 --memory 3g --shm-size 512m \
    --mount "type=volume,src=jenkins_jenkins_home,dst=/zap/wrk,volume-subpath=${REPORT_DIR#/var/jenkins_home/}" \
    "$ZAP_IMAGE" zap-full-scan.py \
    -t "http://$APP:8081/api/welcome?name=Sam&lang=en" \
    -c zap-rules.conf -m 2 -T 15 -I -z "-config scanner.threadPerHost=2" \
    -r zap-report.html -J zap-report.json

if grep -Eq '"riskcode": *"[23]"' "$REPORT_DIR/zap-report.json"; then
    echo "FAILED: ZAP found medium or high risks. Open zap-report.html for details."
    exit 1
fi
echo "PASSED: no medium or high risks found."
