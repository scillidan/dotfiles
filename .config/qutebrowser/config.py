import os
import sys

userhome = os.environ.get("USERHOME", "")
if userhome and not userhome.endswith(os.sep):
    userhome += os.sep

config.load_autoconfig(False)

c.auto_save.session = True
c.content.blocking.enabled = True
c.content.blocking.method = "both"
c.content.blocking.adblock.lists = [
    "https://easylist.to/easylist/easylist.txt",
    "https://easylist.to/easylist/easyprivacy.txt",
    "https://easylist-downloads.adblockplus.org/easylistchina.txt",
]
c.content.cookies.accept = "all"
c.content.cookies.store = True
c.content.javascript.clipboard = "access"
c.downloads.location.directory = os.path.join(userhome, "Downloads")
c.downloads.location.prompt = True
c.downloads.location.remember = False
c.downloads.location.suggestion = "filename"
c.downloads.remove_finished = 0
c.input.insert_mode.auto_enter = True
c.input.insert_mode.auto_load = False
c.input.insert_mode.plugins = False
c.qt.args = ["remote-debugging-port=9222"]
c.session.default_name = "default"
c.session.lazy_restore = True
c.url.searchengines = {
    "DEFAULT": "https://www.google.com/search?q={}",
    "g": "https://www.google.com/search?q={}",
    "ddg": "https://duckduckgo.com/?q={}",
}

themes_lib = os.path.join(userhome, "Share", "dotfiles", "scripts", "themes", "lib")
sys.path.insert(0, themes_lib)
import config as themes_config
import probe

theme = themes_config.name("qutebrowser", probe.appearance())
config.source(os.path.join("themes", theme))
c.fonts.default_family = "Sarasa Term SC Nerd"
c.scrolling.bar = "never"
c.url.default_page = os.path.join(
    "file:///",
    userhome,
    r"Share/dotfiles/.config/qutebrowser/default-page/qutebrowser-default-bindings.html",
)
c.window.hide_decoration = True
c.zoom.default = "80%"

c.aliases["cc"] = "config-source --clear"
c.aliases["oc"] = "open -t -- {clipboard}"
config.bind(",gc", "spawn --userscript get_cookies --port 9222 --format json")
config.bind(",ic", "spawn --userscript image_catch --webui")
config.bind(",ob", 'spawn --detach brave "{url}"')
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
config.bind(",rf", "spawn --userscript rss_feed_find")
config.bind(",sf", "spawn --userscript screenshot_full_page --preview-in-tab")
config.bind(",ss", "spawn --userscript screenshot --auto-save")
config.bind(",ym", "spawn --userscript yank_select_as_markdown --yank")
