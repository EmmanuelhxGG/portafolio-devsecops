#!/bin/sh
set -eu

sonar() (
  : "${SONAR_TOKEN:?Falta la credencial de SonarQube}"
  out=reports/sonar-ci
  mkdir -p "$out"
  rm -f "$out/report-task.txt"

  scanner=$(docker create --network container:sonarqube \
    -e SONAR_HOST_URL=http://127.0.0.1:9000 -e SONAR_TOKEN \
    sonarsource/sonar-scanner-cli:latest \
    -Dsonar.projectKey=portafolio-devsecops \
    -Dsonar.projectBaseDir=/usr/src \
    -Dsonar.sources=app.py -Dsonar.tests=test_app.py \
    -Dsonar.python.version=3.12 \
    -Dsonar.scm.disabled=true \
    "-Dsonar.scm.revision=$(git rev-parse HEAD)" \
    -Dsonar.scanner.metadataFilePath=/tmp/report-task.txt)
  trap 'docker rm -fv "$scanner" >/dev/null 2>&1 || true' 0

  docker cp app.py "$scanner:/usr/src/app.py"
  docker cp test_app.py "$scanner:/usr/src/test_app.py"
  docker start -a "$scanner"
  docker cp "$scanner:/tmp/report-task.txt" "$out/"
)

dependencias() (
  : "${IMAGE:?Falta la imagen creada por Jenkins}"
  out=reports/dependency-check-ci
  cache=/home/kali/Desktop/portafolio-devsecops/.dependency-check-data
  mkdir -p "$out"
  rm -f "$out/requirements-ci.txt" \
    "$out/dependency-check-report.html" "$out/dependency-check-report.json"

  tmp=$(mktemp -d)
  fetcher=
  scanner=
  limpiar() {
    for id in "$fetcher" "$scanner"; do
      if [ -n "$id" ]; then docker rm -fv "$id" >/dev/null 2>&1 || true; fi
    done
    rm -rf -- "$tmp"
  }
  trap limpiar 0

  fetcher=$(docker create "$IMAGE" sh -ec '
    mkdir -p /tmp/dc-input
    python -m pip freeze > /tmp/dc-input/requirements-ci.txt
    python -m pip download --no-cache-dir --only-binary=:all: \
      -r /tmp/dc-input/requirements-ci.txt -d /tmp/dc-input
  ')
  docker start -a "$fetcher"
  docker cp "$fetcher:/tmp/dc-input" "$tmp/"
  cp "$tmp/dc-input/requirements-ci.txt" "$out/"

  scanner=$(docker create \
    --mount "type=bind,source=$cache,target=/usr/share/dependency-check/data" \
    owasp/dependency-check:12.2.2 \
    --project portafolio-devsecops --scan /tmp/dc-input \
    --noupdate --enableExperimental --disableOssIndex \
    --format HTML --format JSON --out /report)
  docker cp "$tmp/dc-input" "$scanner:/tmp/"
  docker start -a "$scanner"
  docker cp "$scanner:/report/dependency-check-report.html" "$out/"
  docker cp "$scanner:/report/dependency-check-report.json" "$out/"
)

case "${1:-}" in
  sonar) sonar ;;
  dependencias) dependencias ;;
  *) echo 'Uso: ci/revision-seguridad.sh sonar|dependencias' >&2; exit 2 ;;
esac
