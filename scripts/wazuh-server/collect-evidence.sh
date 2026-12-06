#!/usr/bin/env bash
# Kumpulkan bukti deteksi dari alerts.json menjadi:
#   output/evidence/alerts-<rule>.json   (contoh alert mentah per rule)
#   output/evidence/coverage.md          (tabel detection coverage per skenario)
#   output/evidence/coverage.json        (data yang sama, format mesin)
# Jalankan: vagrant ssh wazuh -c "sudo bash /vagrant/scripts/wazuh-server/collect-evidence.sh [SINCE_ISO]"
#   SINCE_ISO opsional, contoh 2026-12-06T10:00 -> hanya alert setelah waktu itu.
set -euo pipefail

ALERTS="/var/ossec/logs/alerts/alerts.json"
OUT="/vagrant/output/evidence"
SINCE="${1:-1970-01-01}"
mkdir -p "$OUT"

[ -f "$ALERTS" ] || { echo "[-] $ALERTS belum ada"; exit 1; }

# skenario | nama | daftar rule id (dipisah koma) yang membuktikan deteksi
SCENARIOS=$(cat <<'EOF'
01|Brute Force SMB (T1110)|60122,100130,100131
02|Encoded PowerShell (T1059.001, T1027)|100100
03|Persistence: akun + admin + schtask (T1136, T1098, T1053.005)|100101,100102,100103,100105
04|File Integrity Monitoring (T1565.001)|100120
05|Atomic Red Team (beragam)|100100,100103,100104,100105,100107
EOF
)

# Ambil alert sejak SINCE sekali saja supaya cepat
FILTERED="$(mktemp)"
jq -c --arg since "$SINCE" 'select(.timestamp >= $since)' "$ALERTS" > "$FILTERED"

summary_json="[]"
{
  echo "# Detection Coverage - Mini SOC Lab"
  echo
  echo "Dibuat otomatis: $(date -u +%Y-%m-%dT%H:%M:%SZ) dari \`alerts.json\` Wazuh (alert sejak \`$SINCE\`)."
  echo
  echo "| Skenario | Rule | Deskripsi | Level | Jumlah alert | Pertama | Terakhir |"
  echo "|---|---|---|---|---|---|---|"
} > "$OUT/coverage.md"

while IFS='|' read -r sid sname rules; do
  [ -z "$sid" ] && continue
  detected=0
  for r in ${rules//,/ }; do
    hits=$(jq -c --arg r "$r" 'select(.rule.id == $r)' "$FILTERED")
    n=$( [ -z "$hits" ] && echo 0 || wc -l <<< "$hits" )
    if [ "$n" -gt 0 ]; then
      detected=1
      desc=$(head -1 <<< "$hits" | jq -r '.rule.description' | sed 's/|/\\|/g')
      lvl=$(head -1 <<< "$hits" | jq -r '.rule.level')
      first=$(head -1 <<< "$hits" | jq -r '.timestamp')
      last=$(tail -1 <<< "$hits" | jq -r '.timestamp')
      # simpan max 3 contoh alert per rule sebagai bukti
      head -3 <<< "$hits" | jq -s '.' > "$OUT/alerts-$r.json"
      echo "| $sid $sname | $r | $desc | $lvl | $n | $first | $last |" >> "$OUT/coverage.md"
    else
      echo "| $sid $sname | $r | _(tidak ada alert)_ | - | 0 | - | - |" >> "$OUT/coverage.md"
      desc=""; lvl=0; first=""; last=""
    fi
    summary_json=$(echo "$summary_json" | jq --arg s "$sid" --arg r "$r" --argjson n "$n" \
      --arg d "$desc" --argjson l "${lvl:-0}" --arg f "$first" --arg t "$last" \
      '. + [{scenario:$s, rule:$r, count:$n, description:$d, level:$l, first:$f, last:$t}]')
  done
  status=$([ "$detected" = 1 ] && echo "TERDETEKSI" || echo "TIDAK TERDETEKSI")
  echo "[*] Skenario $sid: $status"
done <<< "$SCENARIOS"

{
  echo
  echo "## Ringkasan per skenario"
  echo
  echo "| Skenario | Status |"
  echo "|---|---|"
  echo "$summary_json" | jq -r 'group_by(.scenario)[] | "| \(.[0].scenario) | \(if (map(.count) | add) > 0 then "✅ Terdeteksi" else "❌ Gap deteksi" end) |"'
  echo
  echo "## Top 15 rule (semua alert dalam periode)"
  echo
  echo "| Rule | Level | Deskripsi | Jumlah |"
  echo "|---|---|---|---|"
  jq -r '[.rule.id, (.rule.level|tostring), .rule.description] | @tsv' "$FILTERED" \
    | sort | uniq -c | sort -rn | sed -n '1,15p' \
    | awk -F'\t' '{split($1,a," "); n=a[1]; id=a[2]; printf "| %s | %s | %s | %s |\n", id, $2, $3, n}'
} >> "$OUT/coverage.md"

echo "$summary_json" | jq '.' > "$OUT/coverage.json"
rm -f "$FILTERED"
echo "[+] Bukti tersimpan di output/evidence/ (coverage.md, coverage.json, alerts-*.json)"
