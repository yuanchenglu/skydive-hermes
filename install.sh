#!/usr/bin/env bash
# freefall-hermes 一键安装：
#   1) 克隆上游 Freefall 并打上无头 drive 补丁
#   2) 编译 Linux 客户端（绕开官方二进制的 glibc 2.39 门槛）
#   3) 装 Python 大脑，写配置，装 ff 命令
# 依赖：git、cargo(rustup)、uv、X11 桌面。用法：
#   bash install.sh                          # 默认装到 ~/freefall
#   FF_PIP_MIRROR=https://pypi.tuna.tsinghua.edu.cn/simple bash install.sh   # 国内镜像
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
FREEFALL_HOME="${FREEFALL_HOME:-$HOME/freefall}"
VERSION="${FREEFALL_VERSION:-v0.3.0}"

command -v cargo >/dev/null || { echo "缺 cargo：先装 rustup (https://rustup.rs)"; exit 1; }
command -v uv    >/dev/null || { echo "缺 uv：curl -LsSf https://astral.sh/uv/install.sh | sh"; exit 1; }

if [ ! -d "$FREEFALL_HOME/.git" ]; then
  echo ">> 克隆 Freefall $VERSION 到 $FREEFALL_HOME"
  git clone --depth 1 --branch "$VERSION" https://github.com/walidboulanouar/freefall "$FREEFALL_HOME"
fi
cd "$FREEFALL_HOME"

if ! grep -q "LOCAL PATCH (bluth/AIPC)" clients/core/src/runner.rs; then
  echo ">> 应用无头 drive 补丁（--yes 即操作员同意）"
  git apply "$HERE/patches/drive-consent.patch"
fi

echo ">> 编译 Linux 客户端（约 2 分钟）"
cargo build --release -j 4 --manifest-path clients/Cargo.toml -p freefall-linux >/dev/null && echo "   编译完成"

if [ ! -x .venv/bin/freefall ]; then
  echo ">> 安装 Python 大脑"
  uv venv .venv >/dev/null
  INDEX=(--index-url https://pypi.org/simple)
  [ -n "${FF_PIP_MIRROR:-}" ] && INDEX=(--index-url "$FF_PIP_MIRROR")
  uv pip install -p .venv/bin/python -e ".[dev]" "${INDEX[@]}"
fi

CFG="$HOME/.config/freefall/config.toml"
if [ ! -f "$CFG" ]; then
  mkdir -p "$(dirname "$CFG")"
  cat > "$CFG" <<'EOF'
drive_allowed = true
confirmations = false
max_turns = 6

# 规划模型端点（OpenAI 兼容），按需修改；密钥用环境变量 OPENAI_COMPATIBLE_API_KEY
[base_urls]
openai-compatible = "https://dashscope.aliyuncs.com/compatible-mode/v1"
EOF
  echo ">> 已写默认配置 $CFG（请确认 base_urls 与你的模型端点一致）"
fi

mkdir -p "$HOME/.local/bin"
cp "$HERE/ff" "$HOME/.local/bin/ff" && chmod +x "$HOME/.local/bin/ff"
grep -q 'FREEFALL_HOME' "$HOME/.bashrc" 2>/dev/null || echo "export FREEFALL_HOME=$FREEFALL_HOME" >> "$HOME/.bashrc"
echo ">> 完成。下一步："
echo "   export OPENAI_COMPATIBLE_API_KEY=<你的视觉模型密钥>"
echo "   ff \"双击桌面左上角第一个图标\" --demo"
