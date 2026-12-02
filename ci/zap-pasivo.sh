#!/bin/sh
set -eu

report_dir=reports/zap-ci
mkdir -p "$report_dir"
rm -f "$report_dir/zap.html" "$report_dir/zap.json"

scan=$(docker create --network container:portafolio-ci \
  ghcr.io/zaproxy/zaproxy:stable sh -c '
    mkdir -p /zap/wrk &&
    exec zap-baseline.py -t "http://127.0.0.1:5000/hello?name=PRUEBA" \
      -m 1 -T 3 -I -r zap.html -J zap.json
  ')
trap 'docker rm -f "$scan" >/dev/null 2>&1 || true' 0

docker start -a "$scan"
docker cp "$scan:/zap/wrk/zap.html" "$report_dir/"
docker cp "$scan:/zap/wrk/zap.json" "$report_dir/"
