import os
import sys

userhome = os.environ.get("USERHOME", "")
if userhome and not userhome.endswith(os.sep):
    userhome += os.sep

config.load_autoconfig(False)

## Theme
themes_lib = os.path.join(userhome, "Share", "dotfiles", "scripts", "themes", "lib")
sys.path.insert(0, themes_lib)
import config as themes_config
import probe

theme = themes_config.name("qutebrowser", probe.appearance())
config.source(os.path.join("themes", theme))

c.fonts.default_family = "Sarasa Term SC Nerd"
c.scrolling.bar = "never"
c.window.hide_decoration = True
c.zoom.default = "80%"

## Session
c.auto_save.session = True
c.session.default_name = "default"
c.session.lazy_restore = True

## Content
c.content.cookies.accept = "all"
c.content.cookies.store = True
c.content.javascript.clipboard = "access"
c.content.javascript.enabled = True
c.content.local_storage = True

c.content.blocking.enabled = True
c.content.blocking.method = "both"
c.content.blocking.adblock.lists = [
    "https://easylist.to/easylist/easylist.txt",
    "https://easylist.to/easylist/easyprivacy.txt",
    "https://easylist-downloads.adblockplus.org/easylistchina.txt",
]

c.content.autoplay = False
ALLOW = [
    "*://github.com/*",
    "*://*.github.com/*",
    "*://bilibili.com/*",
    "*://*.bilibili.com/*",
]
PERMISSIONS = {"content.autoplay": True}
for pat in ALLOW:
    for name, value in PERMISSIONS.items():
        config.set(name, value, pat)

## URLs
c.url.searchengines = {
    "DEFAULT": "https://www.google.com/search?q={}",
    "g": "https://www.google.com/search?q={}",
}
c.url.default_page = os.path.join(
    "file:///",
    userhome,
    r"Share/dotfiles/.config/qutebrowser/default-page/index.html",
)

## Download
c.downloads.location.directory = os.path.join(userhome, "Downloads")
c.downloads.location.prompt = True
c.downloads.location.remember = False
c.downloads.location.suggestion = "filename"
c.downloads.remove_finished = 0

## Input
c.input.insert_mode.auto_enter = True
c.input.insert_mode.auto_load = False
c.input.insert_mode.plugins = False
## hints
c.hints.selectors["elements"] = [
    "p",
    "li",
    "blockquote",
    "pre",
    "h1",
    "h2",
    "h3",
    "h4",
    "h5",
    "h6",
    "article",
    "section",
    "td",
    "figcaption",
]

## Aliases
c.aliases["cc"] = "config-source --clear"
c.aliases["hrl"] = "hint --rapid links tab"
c.aliases["ocb"] = "open -t -- {clipboard}"

## Backend
c.qt.args = ["remote-debugging-port=9222"]

## Bindings
config.bind(",mpv", "spawn mpv {url}")
config.bind(",brv", "spawn --detach brave {url}")
config.bind(",csc", "spawn --userscript clear_site_cookies")
config.bind(",gc", "spawn --userscript get_cookies --port 9222 --format json")
config.bind(",ic", "spawn --userscript image_catch --webui")
config.bind(",ka", "spawn --userscript kage_archiver add")
config.bind(",kl", "spawn --userscript kage_archiver list")
config.bind(",kw", "spawn --userscript kage_archiver webui")
config.bind(",ma", "spawn --userscript monolith_archiver add")
config.bind(",ml", "spawn --userscript monolith_archiver list")
config.bind(",mw", "spawn --userscript monolith_archiver webui")
config.bind(",rff", "spawn --userscript rss_feed_find")
config.bind(",ra", "spawn --userscript read_later add")
config.bind(",rl", "spawn --userscript read_later list")
config.bind(",rw", "spawn --userscript read_later webui")
config.bind(",sf", "spawn --userscript screenshot_full_page --preview-in-tab")
config.bind(",ss", "spawn --userscript screenshot --auto-save")
config.bind(",slf", "spawn --userscript stream_link_find")
config.bind(",wpz", "spawn --userscript wappalyzer")
config.bind(",ym", "spawn --userscript yank_select_as_markdown --yank")
config.bind(",tt", "jseval -q -w main document.dispatchEvent(new Event('page-toc-toggle'))")
