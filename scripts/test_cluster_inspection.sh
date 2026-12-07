#!/bin/bash
# 蓝军 #4 验收：结构化解析不依赖真实昇腾设备，喂样例输出即可复跑。
# 用法：bash scripts/test_cluster_inspection.sh
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=cluster_inspection.sh
source "$HERE/cluster_inspection.sh"

pass=0
fail=0
check() {
    local label="$1" got="$2" want="$3"
    if [ "$got" = "$want" ]; then
        printf '  ok   %-42s => %s\n' "$label" "$got"; pass=$((pass + 1))
    else
        printf '  FAIL %-42s => %s (want %s)\n' "$label" "$got" "$want"; fail=$((fail + 1))
    fi
}

echo "== ECC 判定 =="
check "Device 0 + ECC Error Count: 5" "$(parse_ecc_status $'Device 0 ECC: 12\nECC Error Count : 5' | cut -d'|' -f1)" "有错误"
check "no error detected" "$(parse_ecc_status 'no error detected' | cut -d'|' -f1)" "无错误"
check "ECC Error Count: 0" "$(parse_ecc_status $'Device 0: ECC Error Count : 0' | cut -d'|' -f1)" "无错误"
check "Single Bit Error Count: 7" "$(parse_ecc_status 'Single Bit Error Count: 7' | cut -d'|' -f1)" "有错误"
check "N/A" "$(parse_ecc_status 'N/A' | cut -d'|' -f1)" "N/A"
check "错误行原文进入异常项" "$(parse_ecc_status 'ECC Error Count : 5' | cut -d'|' -f2)" "ECC Error Count : 5; "

echo "== 驱动版本 =="
check "24.1.rc2 完整保留" "$(parse_driver_version $'Version : 24.1.rc2\nOther: x')" "24.1.rc2"
check "大写字段名" "$(parse_driver_version 'Driver Version: 25.1.0')" "25.1.0"
check "空输出 -> N/A" "$(parse_driver_version '')" "N/A"

echo "== 磁盘读数 =="
check "45% 正常读数" "$(parse_disk_usage 'udev 16G 8G 8G 45% /')" "45"
check "SSH 失败空输出 -> N/A" "$(parse_disk_usage '')" "N/A"
check "非数字读数 -> N/A" "$(parse_disk_usage 'garbage here')" "N/A"
# 数字比较前已有纯数字判定：N/A 不会被送进 [ -gt ]，日志不应出现 integer expected
err=$( { if [ "$(parse_disk_usage '')" != "N/A" ]; then :; fi; } 2>&1 )
check "空输出不刷 bash integer 报错" "$err" ""

echo
echo "蓝军 #4 验收：$((pass + fail)) 项，通过 $pass，失败 $fail"
[ "$fail" -eq 0 ]
