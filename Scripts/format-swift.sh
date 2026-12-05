#!/bin/bash

set -euo pipefail

cd "$(dirname "$0")/.."

SOURCE_DIRS=(
  "CSUSTPlanet"
  "CSUSTPlanetWidget"
)

echo "开始格式化以下目录中的 Swift 文件: ${SOURCE_DIRS[*]}"

swift-format format --recursive --in-place --parallel "${SOURCE_DIRS[@]}"

echo "开始检查以下目录中的 Swift 文件: ${SOURCE_DIRS[*]}"

swift-format lint --recursive --strict --parallel "${SOURCE_DIRS[@]}"

echo "项目 Swift 文件格式化与检查完毕。"
