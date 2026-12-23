# VCLbot User Custom Instructions (`VCLfiles/custom_instructions.md`)
#
# Optional standing preferences for your Fastly environment.
# Lines starting with '#' are comments (ignored at runtime — 0 extra tokens when all lines are commented out!).
# Uncomment or add short bullet points below (max ~300 tokens / 1,200 chars; never invalidates VCLbot's KV cache).
# Note: Fastly VCL compiler rules and Priority #1 security guardrails always remain enforced.
#
# Examples (remove leading '# ' to activate):
# - Primary public domain is `www.example.co.uk` and primary origin backend is `F_origin_app`.
# - Origin Shielding is ALWAYS enabled (`lon-uk-shield`); wrap all outer-edge IP/Geo/WAF/ERL logic in `if (fastly.ff.visits_this_service == 0)`.
# - Licensed Fastly entitlements: Next-Gen WAF (NGWAF) and ContentGuard (`fastly.bot.*`). Do NOT use Legacy Edge WAF (`waf.exec`).
# - Synthetic 403/429 error responses should return JSON `{"status":<code>,"error":"<reason>","request_id":"<req.xid>" }`.
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
- Always guard ingress unsets with visits_this_service == 0
