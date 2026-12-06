#!/usr/bin/env python3
"""Uji regex custom rule (rules/local_rules.xml) terhadap command line ASLI
yang sudah tercatat di alerts.json (event 4688 / rule 67027).

Berguna untuk cek cepat setelah edit rule, tanpa mengulang serangan:
  vagrant ssh wazuh -c "sudo python3 /vagrant/scripts/wazuh-server/test-rules-offline.py"

Catatan: modul re Python dipakai sebagai pendekatan PCRE2 (cukup untuk regex di lab ini).
"""
import json
import re
import xml.etree.ElementTree as ET

RULES = "/vagrant/rules/local_rules.xml"
ALERTS = "/var/ossec/logs/alerts/alerts.json"

root = ET.fromstring("<root>" + open(RULES, encoding="utf-8").read() + "</root>")
rules = []
for r in root.iter("rule"):
    f = r.find("field[@name='win.eventdata.commandLine']")
    if f is not None:
        rx = f.text.replace("(?i)", "")
        rules.append((r.get("id"), re.compile(rx, re.I), r.findtext("description")))

cmdlines = set()
with open(ALERTS, encoding="utf-8", errors="replace") as fh:
    for line in fh:
        try:
            a = json.loads(line)
        except ValueError:
            continue
        cl = a.get("data", {}).get("win", {}).get("eventdata", {}).get("commandLine")
        if cl:
            cmdlines.add(cl)

print(f"{len(cmdlines)} command line unik dari alerts.json, {len(rules)} rule diuji\n")
for rid, rx, desc in rules:
    hits = [c for c in cmdlines if rx.search(c)]
    print(f"[{rid}] {len(hits):3d} cocok  - {desc}")
    for c in sorted(hits)[:3]:
        print("        " + c[:110])
