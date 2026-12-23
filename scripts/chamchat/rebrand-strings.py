#!/usr/bin/env python3
"""Replace SimpleX's name and link colour with ChamChat's in the app's strings.

Run it again after merging a new upstream release: it is idempotent.
Statements of fact about SimpleX Chat Ltd (audits, server operator agreements,
its names registry, its fundraising) are left as they are, see KEEP.
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "apps/multiplatform/common/src/commonMain/moko-resources"
KEEP = re.compile(
    r"^(v4_2_security_assessment_desc|v6_1_better_security_descr|v6_5_non_profit_governance_descr"
    r"|v7_.*|invest_.*|badge.*|onboarding_network_operators_simplex_flux_agreement"
    r"|onboarding_network_operators_app_will_use_for_routing|follow_simplex_network_news"
    r"|install_simplex_chat_for_terminal|use_simplex_chat_servers__question|using_simplex_chat_servers"
    r"|.*simplex_name.*|open_simplex_domains|why_simplex_is_built|core_simplexmq_version)$")
LINK = "#0B7A55"
STR = re.compile(r'(<string name="([^"]+)"[^>]*>)(.*?)(</string>)', re.S)

def sub(m):
    head, key, body, tail = m.groups()
    if key == "theme_simplex":
        return head + "Navy" + tail
    body = re.sub("#0088ff", LINK, body, flags=re.I)
    if not KEEP.match(key):
        body = re.sub(r"SimpleX[ \u00a0]Chat|SimpleX-Chat|SimpleX", "ChamChat", body)
        body = body.replace("Simplex", "ChamChat") if "Simplex" in body and "://" not in body else body
    return head + body + tail

n = 0
for f in sorted(RES.glob("*/strings.xml")):
    s = f.read_text(encoding="utf-8")
    t = STR.sub(sub, s)
    if t != s:
        f.write_text(t, encoding="utf-8"); n += 1
print(n, "files changed")
