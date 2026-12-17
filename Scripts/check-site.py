#!/usr/bin/env python3
"""Check the static GitHub Pages site without a running server or network."""

import json
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urljoin, urlsplit
from xml.etree import ElementTree

SITE = Path(__file__).resolve().parents[1] / "site"
BASE = "https://rizamohamedt.github.io/keystill/"
DOWNLOAD = "https://github.com/rizamohamedt/keystill/releases/latest/download/KeyStill.dmg"
PAGES = {BASE: "SoftwareApplication", BASE + "setup/": "TechArticle"}


def require(ok, message):
    if not ok:
        raise SystemExit(message)


class Page(HTMLParser):
    def __init__(self, url):
        super().__init__()
        self.url = url
        self.ids, self.links, self.canonicals, self.schemas = set(), [], [], []
        self.in_schema = False

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if "id" in a:
            self.ids.add(a["id"])
        if a.get("rel") == "canonical":
            self.canonicals.append(a.get("href"))
        if tag == "script":
            self.in_schema = a.get("type") == "application/ld+json"
        href = a.get("href", "")
        if tag == "a" and ("download" in a.get("class", "").split() or href.endswith(".dmg")):
            require(href == DOWNLOAD, f"{self.url}: wrong download {href}")
        self.links.extend(a[key] for key in ("href", "src") if key in a)
        if "srcset" in a:
            self.links.extend(item.split()[0] for item in a["srcset"].split(","))
        if a.get("property") == "og:image" or a.get("name") == "twitter:image":
            self.links.append(a["content"])

    def handle_data(self, text):
        if self.in_schema:
            self.schemas.append(json.loads(text))

    def handle_endtag(self, tag):
        if tag == "script":
            self.in_schema = False

    def validate(self):
        require(self.canonicals == [self.url], f"{self.url}: wrong canonical {self.canonicals}")
        require(DOWNLOAD in self.links, f"{self.url}: missing download")
        require(len(self.schemas) == 1, f"{self.url}: expected one JSON-LD block")
        schema = self.schemas[0]
        require(schema.get("@context") == "https://schema.org" and
                schema.get("@type") == PAGES[self.url], f"{self.url}: incorrect JSON-LD schema")
        require(schema.get("url", schema.get("mainEntityOfPage")) == self.url,
                f"{self.url}: JSON-LD URL differs from canonical")
        if self.url == BASE:
            require(schema.get("downloadUrl") == DOWNLOAD, "Incorrect JSON-LD downloadUrl")
        self.links.extend(schema[k] for k in ("image", "screenshot") if k in schema)


def main():
    sitemap = ElementTree.parse(SITE / "sitemap.xml")
    locations = sitemap.findall("s:url/s:loc", {"s": "http://www.sitemaps.org/schemas/sitemap/0.9"})
    require(sorted(loc.text for loc in locations) == sorted(PAGES), "Sitemap must list both pages once")

    # Match the exact case used by GitHub Pages even on case-insensitive Macs.
    files = {path.relative_to(SITE).as_posix(): path for path in SITE.rglob("*") if path.is_file()}
    anchors, pages = {}, []
    for url in PAGES:
        key = url[len(BASE):] + "index.html"
        page = Page(url)
        page.feed(files[key].read_text(encoding="utf-8"))
        page.close()
        page.validate()
        anchors[key] = page.ids
        pages.append(page)

    for page in pages:
        for link in page.links:
            target = urlsplit(urljoin(page.url, link))
            if target.netloc != urlsplit(BASE).netloc:
                continue
            error = f"{page.url}: broken link {link}"
            require(target.path.startswith(urlsplit(BASE).path), error)
            key = unquote(target.path[len(urlsplit(BASE).path):])
            if target.path.endswith("/"):
                key += "index.html"
            require(key in files, error)
            if target.fragment:
                if key.endswith(".svg") and key not in anchors:
                    anchors[key] = {node.get("id") for node in ElementTree.parse(files[key]).iter()}
                require(unquote(target.fragment) in anchors.get(key, set()), error)
    print(f"Verified {len(pages)} pages, sitemap, JSON-LD, links and downloads.")


if __name__ == "__main__":
    main()
