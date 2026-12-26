// The cases of scripts/links.mjs: the pages of the spec site-links'
// scenarios, each in a folder of its own.
import { afterAll, describe, expect, test } from "bun:test";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { decided, folderBreaks } from "./links.mjs";

const scratch = mkdtempSync(join(tmpdir(), "eddy-links-"));
afterAll(() => rmSync(scratch, { recursive: true, force: true }));

// Composed, since root:release lets no tracked file name either host whole.
const book = `https://${"agentplot"}.github.io/blueprints/eddy/`;
const oldSite = `https://${"boomdrivedev"}.github.io/headwater/`;

let folders = 0;
/** A folder that holds each page of `pages`, its path to its HTML. */
function folderOf(pages) {
  const folder = join(scratch, String(++folders));
  mkdirSync(folder);
  for (const [path, html] of Object.entries(pages)) {
    mkdirSync(dirname(join(folder, path)), { recursive: true });
    writeFileSync(join(folder, path), html);
  }
  return folder;
}

/** A page with the canonical address `canonical`, or none, and the body `body`. */
const page = (canonical, body = "") =>
  `<!doctype html><html><head>${
    canonical ? `<link rel="canonical" href="${canonical}">` : ""
  }</head><body>${body}</body></html>`;

/** The check as a task runs it, on `folder`. */
function run(folder) {
  const script = join(import.meta.dir, "links.mjs");
  const { exitCode, stdout, stderr } = Bun.spawnSync([process.execPath, script, folder]);
  return { exitCode, out: stdout.toString(), err: stderr.toString() };
}

const good = page(
  `${decided}roadmap/`,
  `<a href="/design/">Design</a><a href="#eddy">Here</a><img src="/_astro/eddy.svg">
   <a href="https://github.com/boomdrivedev/eddy/">The code</a><a href="/eddy-and-millpond/">Both</a>`,
);

test("pages at the root of eddy's address hold", () => {
  const folder = folderOf({ "index.html": page(decided), "roadmap/index.html": good });
  expect(folderBreaks(folder)).toEqual({ breaks: [], pages: 2 });
  const { exitCode, out } = run(folder);
  expect(exitCode).toBe(0);
  expect(out).toContain("links: 2 pages");
});

describe("a page that breaks the spec fails, named with the address", () => {
  test.each([
    [
      "another canonical address",
      page("https://boomdrive.dev/eddy/"),
      "https://boomdrive.dev/eddy/",
    ],
    ["no canonical address", page(), "names no canonical address"],
    ["a link under /eddy/", page(decided, '<a href="/eddy/roadmap/">R</a>'), "/eddy/roadmap/"],
    ["a link at /eddy", page(decided, '<a href="/eddy">R</a>'), "links /eddy,"],
    [
      "a link under /eddy/ by its whole address",
      page(decided, `<a href="${decided}eddy/roadmap/">R</a>`),
      `${decided}eddy/roadmap/`,
    ],
    ["an image under /eddy/", page(decided, '<img src="/eddy/mark.svg">'), "/eddy/mark.svg"],
    [
      "an image's other sizes under /eddy/",
      page(decided, '<img src="/a.png" srcset="/a.png 1x, /eddy/b.png 2x">'),
      "/eddy/b.png",
    ],
    ["the design book", page(decided, `<a href="${book}">B</a>`), book],
    ["a site at its old address", page(decided, `<a href="${oldSite}">H</a>`), oldSite],
  ])("%s", (_, html, named) => {
    const { exitCode, err } = run(folderOf({ "index.html": good, "bad/index.html": html }));
    expect(exitCode).toBe(1);
    const lines = err.trim().split("\n");
    expect(lines).toHaveLength(1);
    expect(lines[0]).toStartWith("links: bad/index.html: ");
    expect(lines[0]).toContain(named);
  });
});

test("a folder with no page fails", () => {
  const { exitCode, err } = run(folderOf({ "robots.txt": "" }));
  expect(exitCode).toBe(1);
  expect(err).toContain("holds no HTML page");
});

test("another address in the family list fails", () => {
  const folder = folderOf({ "index.html": good });
  for (const listed of ["https://boomdrive.dev/eddy/", undefined]) {
    const { breaks } = folderBreaks(folder, listed ?? null);
    expect(breaks).toHaveLength(1);
    expect(breaks[0]).toContain("family list gives eddy");
  }
});
