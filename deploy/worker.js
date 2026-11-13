// Jade Caravan - static Godot web build. /index.wasm is served from a precompressed copy
// (raw wasm is larger than the 25 MiB asset limit). Everything else comes straight from ASSETS.
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/index.wasm") {
      const ae = request.headers.get("accept-encoding") || "";
      const br = /\bbr\b/.test(ae);
      const asset = await env.ASSETS.fetch(new Request(new URL(br ? "/index.wasm.br" : "/index.wasm.gz", url)));
      if (!asset.ok) return asset;
      const h = new Headers({ "content-type": "application/wasm", "content-encoding": br ? "br" : "gzip",
        "cache-control": "public, max-age=3600", "vary": "accept-encoding" });
      const et = asset.headers.get("etag"); if (et) h.set("etag", et);
      return new Response(asset.body, { status: 200, headers: h, encodeBody: "manual" });
    }
    return env.ASSETS.fetch(request);
  },
};
