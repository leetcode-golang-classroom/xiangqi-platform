#!/usr/bin/env bash
# 暫時性 workaround：Pants 的 Go 後端會對 Go>=1.20 設定
# GOEXPERIMENT=nocoverageredesign，但 Go>=1.24 已移除該 experiment，
# 導致所有 go 指令報錯：unknown GOEXPERIMENT coverageredesign。
#
# 本腳本把 Pants vendored sdk.py 的版本判斷收斂為「僅 1.20<=Go<1.24 才設定」，
# 讓舊版 Pants（<= 2.27）可在 Go 1.24 以上運作。
#
# Pants 2.33+ 已在上游修復（改為 Go<1.25 才設定），專案目前使用 2.33.2，
# 搭配 Go 1.27.4 不需要執行本腳本；僅在退回舊版 Pants 時才需要。
#
# 冪等；只修補尚未修復的 sdk.py（含 2.33+ 已修復者會略過）。
# Pants 版本變更（重新下載 venv）後如需再跑一次。
set -euo pipefail

found=0
while IFS= read -r f; do
  found=1
  if ! grep -q 'if goroot.is_compatible_version("1.20"):' "$f"; then
    echo "無需修補（已套用或上游已修復），略過：$f"
    continue
  fi
  sed -i \
    's/if goroot.is_compatible_version("1.20"):/if goroot.is_compatible_version("1.20") and not goroot.is_compatible_version("1.24"):/' \
    "$f"
  echo "已修補：$f"
done < <(find "${HOME}/.cache/nce" -type f -path "*backend/go/util_rules/sdk.py" 2>/dev/null)

if [ "$found" -eq 0 ]; then
  echo "找不到 Pants 的 sdk.py（請先執行 'pants version' 以下載 venv）" >&2
  exit 1
fi
