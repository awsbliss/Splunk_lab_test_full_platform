#!/bin/bash
set -e

apt-get update -y
apt-get install -y docker.io
systemctl enable --now docker

# Pull Splunk image once before spawning containers
docker pull splunk/splunk:latest

# Launch 20 isolated Splunk containers on ports 8001-8020
for i in $(seq 1 20); do
  PORT=$((8000 + i))
  NUM=$(printf "%02d" $i)
  docker run -d \
    --name "splunk-sandbox-$NUM" \
    --restart unless-stopped \
    -p "$PORT:8000" \
    -e "SPLUNK_START_ARGS=--accept-license" \
    -e "SPLUNK_GENERAL_TERMS=--accept-sgt-current-at-splunk-com" \
    -e "SPLUNK_PASSWORD=${admin_password}" \
    splunk/splunk:latest
done

