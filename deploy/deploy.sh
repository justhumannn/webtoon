#!/usr/bin/env bash
# 사용법: ./deploy.sh <이미지 태그>   예) ./deploy.sh manual1
#
# GitHub Actions 에서는 GHCR_USER 를 넘기고 표준입력으로 임시 토큰을 보낸다.
# 이때는 임시 폴더에만 로그인 정보를 저장했다가 끝나면 지워서, 서버의 ~/.docker 를 건드리지 않는다.
# 손으로 실행할 때는 GHCR_USER 없이 실행하면 서버에 이미 저장된 로그인(또는 공개 이미지)을 쓴다.
set -euo pipefail

cd /opt/webtoon
TAG="${1:?태그를 넘겨 주세요}"

if [[ -n "${GHCR_USER:-}" ]]; then
  DOCKER_CONFIG="$(mktemp -d)"
  export DOCKER_CONFIG
  trap 'rm -rf "$DOCKER_CONFIG"' EXIT
  docker login ghcr.io -u "$GHCR_USER" --password-stdin > /dev/null
fi

# 이번 실행에서만 이 태그를 쓰도록 환경변수로 지정 (셸 환경변수가 .env 보다 우선)
export TAG

# 1) 먼저 받아 본다: 이미지가 없으면 여기서 멈춤 → .env 는 건드리지 않음
docker compose pull

# 2) 받기에 성공했을 때만 .env 의 TAG 줄을 교체 (롤백 때 "이전 태그" 기록이 틀어지지 않도록)
sed -i "s/^TAG=.*/TAG=${TAG}/" .env

# 3) 교체
docker compose up -d --remove-orphans   # 바뀐 컨테이너만 교체
docker image prune -f                   # 쓰지 않는 이미지 정리 (디스크 절약)
