"""The desktop app has to render without internet access."""

import re

from s4lt.web.paths import get_static_dir, get_templates_dir


def test_templates_load_no_remote_assets():
    for template in get_templates_dir().rglob("*.html"):
        remote = re.findall(r"<(?:script|link)[^>]*https?://[^>]*>", template.read_text())
        assert not remote, f"{template.name} loads {remote}"


def test_base_template_assets_exist():
    base = (get_templates_dir() / "base.html").read_text()
    assets = re.findall(r'(?:src|href)="/static/([^"]+)"', base)
    assert {"tailwind.css", "htmx.min.js", "deck.css"} <= set(assets)
    for asset in assets:
        assert (get_static_dir() / asset).is_file(), asset
