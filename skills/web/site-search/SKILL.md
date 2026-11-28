---
name: site-search
description: Search a website through its Cloudflare "Search for Agents" endpoint (/.well-known/search) instead of fetching and crawling pages, and turn that endpoint on for the user's own Cloudflare domains. Use before web-fetching docs or blog pages on a site that may have the endpoint (developers.cloudflare.com, blog.cloudflare.com, any site with an agent:endpoint meta tag), when the user says /site-search, or when they want a domain made searchable by agents.
---

# Site search (Cloudflare Search for Agents)

A site with **Search for Agents** turned on answers `https://<host>/.well-known/search?q=<query>` with retrieved page content as Markdown, ranked by score. It returns sources, not a generated answer: you read them and reason yourself. One query replaces many page fetches, and the content is what the site holds today, not what you remember.

Two jobs: **search** a site that has the endpoint, and **enable** it on a domain the user owns.

The helper is `scripts/site-search.sh` (relative to this file). Run it with its full path.

---

## Part 1 — Search a site

### When

Before you web-fetch pages on a site to answer a question about it. Probe first, unless `references/sites.md` already lists the site as having the endpoint. Probing costs two small requests.

### Steps

1. **Probe.** `scripts/site-search.sh probe <host>` prints the endpoint and exits 0, or exits 2 when there is none. It reads the `agent:endpoint` meta tag on the home page first (this follows redirects to the real host), then tests `/.well-known/search` directly. Exit 2 → fall back to normal web fetch, and stop using this skill for that site.
2. **Query.** `scripts/site-search.sh query <host> "<query>" <scratchpad>/<name>.md` saves the full results to the file and prints one heading per hit: `## <source> (score: N)`. Results are large (30–70 KB, often 40+ chunks), so do not cat the whole file. Read the headings, then read only the sections you need (`grep -n`, then `sed -n 'A,Bp'`).
3. **Write good queries.** Keywords or a short natural-language question both work (hybrid vector + keyword search). Name the product and the concept: `durable objects alarm retries`, not `how do retries work`. If the top scores are below ~0.5 or off-topic, rephrase once with other words before you give up.
4. **Cite the page.** The `##` source is either a full URL (blog.cloudflare.com) or a source path (developers.cloudflare.com: `docs/<path>/index.<anchor>.md` → `https://developers.cloudflare.com/<path>/#<anchor>`; `index.md` → `https://developers.cloudflare.com/<path>/`). Give the user page URLs, not source paths. Fetch the full page only when the chunk is cut off or you need the surrounding context.
5. **Record.** When a probe finds a new site with the endpoint, add it to `references/sites.md`.

### Request details

- `GET` with `q` (use `curl --get --data-urlencode "q=..."`; a missing `q` returns 400).
- `QUERY` method also works: `curl -X QUERY -H 'Content-Type: text/plain' --data '<query>'`, or JSON `{"q": "..."}` with `Content-Type: application/json`. Prefer GET; it is simplest.
- No token is needed. The site's WAF and AI Crawl Control rules still apply, so a 403 means the site blocks you. Do not try to get around it.
- Response is `text/markdown`. Each hit starts with `## <source> (score: N)` and its chunks are separated by `---`.

---

## Part 2 — Enable it on the user's domain

This changes a live production zone and, from **2026-12-01**, it uses billed AI Search usage. Confirm the exact domain with the user before you turn it on.

### Check first

1. The domain is on Cloudflare: `curl -sI https://<domain> | grep -i '^server: cloudflare'`.
2. It is not on already: `scripts/site-search.sh probe <domain>` exits 2.
3. Check the cost against the AI Search included usage (all plans, per month): 5M ingestion tokens, 10 GB-month storage, 1,000 semantic + 1,000 full-text queries. On Workers Free, the crawler indexes at most **500 pages a day**, so a large site takes days to index. Current numbers: https://developers.cloudflare.com/ai-search/platform/limits-pricing/
4. The site has a sitemap (`curl -s https://<domain>/sitemap.xml | head`). The crawler uses sitemaps and links, to a depth of 5. A site with no sitemap and few links indexes badly. Add a sitemap first if it is missing.

### Turn it on

The docs give no API for this toggle (checked 2026-11-28). Use the dashboard:

1. Cloudflare dashboard → the zone → **Overview** → **Quick Actions** → **Search for Agents**.
2. Read the defaults and the pricing notice, then confirm.

If you drive the browser for this, hand the login and the final confirm click to the user. Before you claim there is no API, look again in the current docs (the `cloudflare` skill retrieves them): one may exist by now.

Cloudflare creates an AI Search instance `search-for-agents-<ZONE_ID>` in the `default` namespace. Defaults: 100,000 pages, depth 5, sync every 24 h, subdomains off, embedding model `@cf/qwen/qwen3-embedding-0.6b` (fixed at creation). Change the others in AI Search → the instance → **Settings**.

The toggle opens an "Enable Search for Agents" dialog with the namespace and instance name filled in. Keep the defaults; the user clicks **Enable**. The Quick Actions row then shows "Manage Search for Agents instance · Ready".

### Add a rate limit (always)

Every query bills the site owner, and the endpoint needs no token, so cap it in the same session. Security → Security rules → **Rate limiting rules** → Create rule:

- Name: `Rate limit agent search endpoint`
- Expression (Edit expression): `(http.request.uri.path eq "/.well-known/search")`
- Characteristics: IP. Requests: `30`. Period: `10 seconds`. Action: `Block`. Duration: `10 seconds`.

The Free plan allows one rate limiting rule and only the 10-second period and duration. If the zone's one rule is taken, ask the user before you change it. The user clicks **Deploy**. Test: about 40 parallel requests, then the next ones return `429`.

### Verify

1. Wait for the first crawl. Until it is done, the endpoint returns `503` "Search index is being built". See progress in AI Search → the instance.
2. `scripts/site-search.sh probe <domain>` exits 0 (the meta tags appear at once, before the index is ready).
3. Query a phrase that you know is on the site and check that the right page comes first.
4. Check that pages carry the four meta tags: `curl -s https://<domain>/ | grep 'agent:'` shows `agent:instructions`, `agent:endpoint`, `agent:method`, `agent:documentation`. With Markdown for Agents also on, `Accept: text/markdown` requests get the same data as an `agent:` YAML front-matter block.
5. Add the domain to `references/sites.md` with today's date, and to the project's docs (RUNBOOK) if the project has them.

### Turn it off

Same toggle, off. Then check in AI Search that the instance is gone, or delete it, so it stops crawling and storing data.

---

## Docs

- How-to: https://developers.cloudflare.com/ai-search/how-to/search-for-agents/
- Announcement (2026-11-25): https://blog.cloudflare.com/search-for-agents
- Website data source: https://developers.cloudflare.com/ai-search/configuration/data-source/website/
- Markdown for Agents: https://developers.cloudflare.com/fundamentals/reference/markdown-for-agents/
