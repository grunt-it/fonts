/**
 * grunt-it/fonts — Worker origin for self-hostable variable web fonts.
 *
 * - Serves /fonts/*.woff2 (+ licenses) from the ASSETS binding.
 * - Adds immutable, 1-year cache headers + permissive CORS on font assets so
 *   any origin can @font-face to fonts.grunt.si.
 * - Privacy-respecting: no logging, no cookies, no tracking.
 * - GET / returns a human-readable index with copy-paste @font-face snippets.
 *
 * Versioning: the woff2 filenames carry the upstream version (e.g.
 * ubuntu-sans-v4-…). Because they're content-stable per version, we serve them
 * `immutable`. Rebuild = new filename (bump the script's VERSION) when glyphs
 * or upstream change, so caches never serve stale bytes.
 */

interface Env {
	ASSETS: Fetcher;
}

const FONT_FACES = [
	{
		family: "Ubuntu Sans Variable",
		file: "/fonts/ubuntu-sans-v4-latin.woff2",
		weights: "200 700",
		license: "Ubuntu Font Licence 1.0 (UFL)",
		licenseFile: "/fonts/UbuntuSans-LICENSE.txt",
	},
	{
		family: "Quicksand",
		file: "/fonts/quicksand-v-latin.woff2",
		weights: "300 700",
		license: "SIL Open Font License 1.1 (OFL)",
		licenseFile: "/fonts/Quicksand-LICENSE.txt",
	},
	{
		family: "Inter Variable",
		file: "/fonts/inter-v4-latin.woff2",
		weights: "200 700",
		license: "SIL Open Font License 1.1 (OFL)",
		licenseFile: "/fonts/Inter-LICENSE.txt",
	},
	{
		family: "Inter Text",
		file: "/fonts/inter-v4-text.woff2",
		weights: "400 800",
		license: "SIL Open Font License 1.1 (OFL)",
		licenseFile: "/fonts/Inter-LICENSE.txt",
	},
];

function corsHeaders(): Record<string, string> {
	return {
		"Access-Control-Allow-Origin": "*",
		"Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
		"Access-Control-Allow-Headers": "*",
		"Timing-Allow-Origin": "*",
	};
}

function faceSnippet(f: (typeof FONT_FACES)[number], origin: string): string {
	return `@font-face {
  font-family: '${f.family}';
  font-style: normal;
  font-display: swap;
  font-weight: ${f.weights};
  src: url('${origin}${f.file}') format('woff2-variations');
}`;
}

function indexHtml(origin: string): string {
	const faces = FONT_FACES.map(
		(f) => `    <section class="face">
      <h2>${f.family}</h2>
      <p class="meta">weights ${f.weights} · ${f.license} · <a href="${f.licenseFile}">licence</a> · <a href="${f.file}">woff2</a></p>
      <pre>${faceSnippet(f, origin).replace(/</g, "&lt;")}</pre>
    </section>`
	).join("\n");

	return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <meta name="robots" content="index" />
  <title>grunt fonts — self-hostable variable web fonts</title>
  <style>
    ${FONT_FACES.map((f) => faceSnippet(f, origin)).join("\n    ")}
    :root { color-scheme: light dark; }
    body { font-family: 'Ubuntu Sans Variable', system-ui, sans-serif; max-width: 720px; margin: 3rem auto; padding: 0 1.25rem; line-height: 1.55; }
    h1 { font-family: 'Quicksand', sans-serif; font-weight: 700; font-size: 2rem; margin-bottom: .25rem; }
    .lede { color: #5b6b5b; margin-top: 0; }
    .face { margin: 2rem 0; }
    .face h2 { font-family: 'Quicksand', sans-serif; font-weight: 600; margin-bottom: .25rem; }
    .meta { font-size: .85rem; color: #6b7280; margin: .25rem 0 .5rem; }
    pre { background: #f4f6f4; padding: 1rem; border-radius: .5rem; overflow-x: auto; font-size: .8rem; }
    a { color: #2f8a3e; }
    footer { margin-top: 3rem; font-size: .8rem; color: #6b7280; }
    @media (prefers-color-scheme: dark) {
      pre { background: #1e1e1e; }
      .lede { color: #9ca3af; }
      .meta, footer { color: #9ca3af; }
      a { color: #4ade80; }
    }
  </style>
</head>
<body>
  <h1>grunt fonts</h1>
  <p class="lede">Privacy-respecting, self-hostable variable web fonts. No tracking, no cookies, no logging. Link these URLs directly, or copy the woff2 into your own <code>static/fonts/</code>.</p>
${faces}
  <footer>
    Fonts are redistributed under their own licences (linked above). Build scripts: MIT.
    Source: <a href="https://github.com/grunt-it/fonts">github.com/grunt-it/fonts</a>.
  </footer>
</body>
</html>`;
}

export default {
	async fetch(request: Request, env: Env): Promise<Response> {
		const url = new URL(request.url);

		// Canonical host is fonts.grunt.si (plural). Permanently redirect the
		// singular alias font.grunt.si → fonts.grunt.si, preserving path + query.
		if (url.hostname === "font.grunt.si") {
			url.hostname = "fonts.grunt.si";
			return Response.redirect(url.toString(), 301);
		}

		if (request.method === "OPTIONS") {
			return new Response(null, { status: 204, headers: corsHeaders() });
		}

		// Friendly index with copy-paste @font-face snippets. Worker runs first
		// only for "/" (see run_worker_first in wrangler.jsonc); the font assets
		// + their cache/CORS headers are served directly from ./public (_headers).
		if (url.pathname === "/" || url.pathname === "/index.html") {
			return new Response(indexHtml(url.origin), {
				headers: {
					"Content-Type": "text/html; charset=utf-8",
					"Cache-Control": "public, max-age=3600",
					...corsHeaders(),
				},
			});
		}

		// Defer to static assets (fonts + licenses), which carry their own
		// immutable cache + CORS via public/_headers.
		return env.ASSETS.fetch(request);
	},
};
