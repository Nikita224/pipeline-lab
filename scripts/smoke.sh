#!/usr/bin/env bash
set -euo pipefail

url="${1:?Укажите адрес приложения}"
version="${2:?Укажите ожидаемую версию}"
response=$(curl -fsS --retry 12 --retry-delay 1 --retry-all-errors --max-time 3 "$url/health")
printf '%s\n' "$response"
jq -e '.status == "ok"' <<< "$response" >/dev/null
response=$(curl -fsS --max-time 3 "$url/")
printf '%s\n' "$response"
jq -e --arg version "$version" '.version == $version' <<< "$response" >/dev/null
