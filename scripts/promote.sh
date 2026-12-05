#!/usr/bin/env bash
set -euo pipefail

tag="${1:?Укажите версию образа}"
registry=localhost:8081
source_image="${SOURCE_IMAGE:-$registry/docker/nikita224/pipeline-lab:$tag}"
staging="$registry/docker-staging-local/pipeline-lab:$tag"
docker pull "$source_image"
docker tag "$source_image" "$staging"
docker push "$staging"
jf rt docker-promote pipeline-lab docker-staging-local docker-release-local \
  --source-tag "$tag" --target-tag "$tag" --copy --server-id pipeline-dz3
