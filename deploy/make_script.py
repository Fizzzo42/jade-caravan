# Builds deploy.js (Worker script upload with the assets completion JWT from r3.json) for the Cloudflare MCP execute tool
import json
cj = json.load(open('r3.json'))['result']['jwt']
code = open('worker.js').read()
meta = {"main_module": "worker.js", "compatibility_date": "2026-11-01", "bindings": [{"type": "assets", "name": "ASSETS"}],
        "assets": {"jwt": cj, "config": {"html_handling": "auto-trailing-slash", "not_found_handling": "none"}}}
open("deploy.js", "w").write(f"""async () => {{
  const code = {json.dumps(code)};
  const metadata = {json.dumps(meta)};
  const form = new FormData();
  form.append("metadata", new Blob([JSON.stringify(metadata)], {{ type: "application/json" }}));
  form.append("worker.js", new Blob([code], {{ type: "application/javascript+module" }}), "worker.js");
  const r = await cloudflare.request({{method:'PUT', path:`/accounts/${{accountId}}/workers/scripts/jade-caravan`, body: form}});
  const s = await cloudflare.request({{method:'POST', path:`/accounts/${{accountId}}/workers/scripts/jade-caravan/subdomain`, body:{{enabled:true, previews_enabled:false}}}});
  return {{deploy: {{errors:r.errors, success:r.success, id:r.result && r.result.id, has_assets:r.result && r.result.has_assets}}, subdomain: s.result}};
}}""")
print("ok")
