// Cloudflare Pages advanced-mode worker.
//
// Sole job: send www.canmesh.ca to the apex with a 301, preserving path and
// query. Pages `_redirects` matches paths only, so a hostname rule cannot live
// there, and the API token here has no Zone Config/Rulesets to create a zone
// redirect rule. Everything else falls through to the static assets.
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.hostname === 'www.canmesh.ca') {
      url.hostname = 'canmesh.ca';
      url.port = '';
      return Response.redirect(url.toString(), 301);
    }
    return env.ASSETS.fetch(request);
  },
};
