#!/usr/bin/env python3
"""Sisipkan blok <integration> ke ossec.conf sebelum </ossec_config> terakhir.
Pemakaian: add-integration-block.py <nama-integrasi> <file-blok-xml>
Kalau integrasi dengan nama yang sama sudah ada, blok lama diganti."""
import re
import sys

CONF = "/var/ossec/etc/ossec.conf"

name, block_file = sys.argv[1], sys.argv[2]
block = open(block_file).read().strip()
conf = open(CONF).read()

# hapus blok lama dengan nama yang sama
pattern = re.compile(
    r"\s*<integration>\s*<name>" + re.escape(name) + r"</name>.*?</integration>",
    re.S,
)
conf = pattern.sub("", conf)

idx = conf.rfind("</ossec_config>")
if idx == -1:
    sys.exit("ossec.conf tidak valid: </ossec_config> tidak ditemukan")
conf = conf[:idx] + "\n  " + block + "\n" + conf[idx:]
open(CONF, "w").write(conf)
print(f"[+] Integrasi {name} ditulis ke {CONF}")
