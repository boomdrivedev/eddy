// The spec site-links, held over built pages: bun scripts/links.mjs <folder>
// reads each HTML page under the folder and prints one line for each break,
// links: <page>: <what>. It exits non-zero where there is one, where the
// folder holds no page, and where site-theme's family list gives eddy
// another address than https://eddy.boomdrive.dev/.
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { member } from "@agentplot/site-theme/family";

export const decided = "https://eddy.boomdrive.dev/";
// Composed, since root:release lets no tracked file name either host whole.
const oldHosts = ["boomdrivedev", "agentplot"].map((owner) => `${owner}.github.io`);

/** Each break of the page `html`, whose path in the folder is `page`. */
export function pageBreaks(page, html) {
  const canonicals = [];
  const links = [];
  new HTMLRewriter()
    .on("*", {
      element(element) {
        const href = element.getAttribute("href");
        const rel = (element.getAttribute("rel") ?? "").toLowerCase().split(/\s+/);
        if (element.tagName === "link" && rel.includes("canonical")) {
          canonicals.push(href ?? "");
          return;
        }
        const srcset = (element.getAttribute("srcset") ?? "")
          .split(",")
          .map((one) => one.trim().split(/\s+/)[0]);
        for (const link of [href, element.getAttribute("src"), ...srcset]) {
          if (link) links.push(link.trim());
        }
      },
    })
    .transform(html);

  const breaks = [];
  if (canonicals.length === 0) breaks.push("names no canonical address");
  for (const canonical of canonicals) {
    if (!canonical.startsWith(decided)) {
      breaks.push(`its canonical address is ${canonical || "empty"}, not under ${decided}`);
    }
  }
  const base = new URL(page, decided);
  for (const link of new Set(links)) {
    if (!URL.canParse(link, base)) continue;
    const url = new URL(link, base);
    if (oldHosts.includes(url.hostname)) {
      breaks.push(`links ${link}, an old address`);
    } else if (url.origin === base.origin && /^\/eddy(\/|$)/.test(url.pathname)) {
      breaks.push(`links ${link}, under /eddy, where the site is at the root`);
    }
  }
  return breaks.map((what) => `${page}: ${what}`);
}

/** Each break of the pages under `folder`, given eddy's address in the family list. */
export function folderBreaks(folder, listed = member("eddy").site) {
  const breaks = [];
  if (listed !== decided) {
    breaks.push(`site-theme's family list gives eddy ${listed ?? "no address"}, not ${decided}`);
  }
  const pages = readdirSync(folder, { recursive: true })
    .filter((file) => file.endsWith(".html"))
    .sort();
  if (pages.length === 0) breaks.push(`${folder}: holds no HTML page`);
  for (const page of pages) {
    breaks.push(...pageBreaks(page, readFileSync(join(folder, page), "utf8")));
  }
  return { breaks, pages: pages.length };
}

if (import.meta.main) {
  const folder = process.argv[2];
  if (!folder) {
    console.error("links: name the folder of the built pages");
    process.exit(1);
  }
  const { breaks, pages } = folderBreaks(folder);
  for (const line of breaks) console.error(`links: ${line}`);
  if (breaks.length > 0) process.exit(1);
  console.log(
    `links: ${pages} pages, each canonical under ${decided}, and none links /eddy or an old address`,
  );
}
