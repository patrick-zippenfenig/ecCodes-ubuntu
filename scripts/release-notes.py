"""Generate Markdown from ECMWF's version-specific release announcement."""
import html
import json
import re
import sys
from html.parser import HTMLParser
from urllib.error import HTTPError
from urllib.request import urlopen

API = "https://api.github.com/repos/ecmwf/eccodes"
REPO = "https://github.com/ecmwf/eccodes"


def markdown_title(title):
    text = html.escape(" ".join(title.split()), quote=False)
    return re.sub(r"([\\`*_\[\]])", r"\\\1", text)


class Changes(HTMLParser):
    def __init__(self):
        super().__init__()
        self.section = "Changes"
        self.items = {}
        self.parts = []

    def handle_starttag(self, tag, attrs):
        if tag in ("h2", "h3", "li"):
            self.parts = []

    def handle_data(self, data):
        self.parts.append(data)

    def handle_endtag(self, tag):
        if tag not in ("h2", "h3", "li"):
            return
        text = " ".join("".join(self.parts).split())
        if tag != "li":
            self.section = "Bug fixes" if "fix" in text.lower() else "Improvements"
            return
        match = re.fullmatch(r"\[?(ECC-\d+)\]?\s*[-–:]\s*(.+)", text)
        if match:
            ticket, title = match.groups()
            self.items.setdefault(self.section, []).append(
                f"- {markdown_title(title)} ([{ticket}](https://jira.ecmwf.int/browse/{ticket}))"
            )


def fetch(url):
    with urlopen(url, timeout=10) as response:
        return response.read().decode()


def upstream(version):
    for tag in (version, f"v{version}"):
        try:
            release = json.loads(fetch(f"{API}/releases/tags/{tag}"))
        except HTTPError as error:
            if error.code == 404:
                continue
            raise
        match = re.search(r"https://confluence\.ecmwf\.int/[\w./%+~-]+", release.get("body") or "")
        return tag, match.group() if match else None
    return None, None


def previous_tag(tag):
    def version_key(name):
        return tuple(map(int, name.lstrip("v").split(".")))

    candidates = []
    for page in range(1, 11):
        releases = json.loads(fetch(f"{API}/releases?per_page=100&page={page}"))
        for release in releases:
            name = release["tag_name"]
            if release["draft"] or release["prerelease"] or not re.fullmatch(r"v?\d+\.\d+\.\d+", name):
                continue
            if version_key(name) < version_key(tag):
                candidates.append(name)
        if candidates or len(releases) < 100:
            break
    return max(candidates, key=version_key, default=None)


def pull_requests(comparison):
    # ECMWF uses both squash titles and GitHub merge commits.
    entries = {}
    for page in range(1, 11):
        data = json.loads(fetch(f"{API}/compare/{comparison}?per_page=100&page={page}"))
        for commit in data["commits"]:
            title, _, body = commit["commit"]["message"].partition("\n")
            match = re.search(r"\(#(\d+)\)$|\bMerge pull request #(\d+)\b", title)
            if match:
                number = int(match[1] or match[2])
                summary = title[:match.start()].strip() if match[1] else body.strip().partition("\n")[0]
                entries[number] = (summary or title, None)
        if len(data["commits"]) < 100:
            break
    # Fetch titles and authors in batches. Keep commit summaries if GitHub
    # cannot return the PR metadata (for example, when rate limited).
    pending = set(entries)
    for page in range(1, 11):
        if not pending:
            break
        try:
            pulls = json.loads(fetch(f"{API}/pulls?state=closed&sort=created&direction=desc&per_page=100&page={page}"))
        except (OSError, ValueError) as error:
            print(f"Using commit summaries for remaining PRs ({error}).", file=sys.stderr)
            break
        for pull in pulls:
            number = pull["number"]
            if number in pending:
                pending.remove(number)
                if pull["merged_at"]:
                    entries[number] = (pull["title"], (pull.get("user") or {}).get("login"))
                else:
                    del entries[number]
        if len(pulls) < 100 or (pending and pulls[-1]["number"] < min(pending)):
            break

    lines = []
    for number, (title, author) in sorted(entries.items()):
        credit = f" by @{author}" if author else ""
        lines.append(f"- {markdown_title(title)}{credit} in [#{number}]({REPO}/pull/{number})")
    return lines


def main(version):
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise SystemExit("Expected an X.Y.Z version")
    tag = version
    announcement = None
    changes = Changes()
    try:
        tag, announcement = upstream(version)
        if announcement:
            changes.feed(fetch(announcement))
    except (OSError, ValueError) as error:
        print(f"Could not retrieve ECMWF notes ({error}). Keeping the source link.", file=sys.stderr)

    print(f"## ecCodes {version}\n")
    for section, items in changes.items.items():
        print(f"### {section}\n")
        print("\n".join(items), end="\n\n")
    links = []
    if announcement:
        links.append(f"[ECMWF release notes]({announcement})")
    if tag:
        links.append(f"[ECMWF GitHub release]({REPO}/releases/tag/{tag})")
        try:
            previous = previous_tag(tag)
            if previous:
                comparison = f"{previous}...{tag}"
                links.append(f"[All commits ({comparison})]({REPO}/compare/{comparison})")
                entries = pull_requests(comparison)
                if entries:
                    print(f"### Upstream pull requests ({len(entries)})\n")
                    print("\n".join(entries), end="\n\n")
        except (OSError, ValueError) as error:
            print(f"Could not retrieve ECMWF commit history ({error}).", file=sys.stderr)
    else:
        links.append(f"[ECMWF source]({REPO}/tree/{version})")
    print(" · ".join(links))


if __name__ == "__main__":
    main(sys.argv[1])
