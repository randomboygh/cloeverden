"""The README's news for tools/doc_index.py: the week in brief with its videos, the earlier weeks folded under it.

The texts and the videos are those of docs/WEEKLY_NEWS.md (its header tells the format), the same weeks the
game shows under «What's new», so nothing is written twice. Of each README (PAGES) the part between the lines
BEGIN and END is written anew; the weeks' icons are the interface's own (src/client/common/ui_icons_later.gd),
drawn into docs/media/icons/. A video and its poster lie in docs/media/weeks/ (tools/promo/week_media.py puts
them there). GitHub only downloads a video kept in a repository, so its link leads to the same file on the
game's site, which plays it: main's build copies the videos there (.github/workflows/build.yml, `export`).

`python3 tools/doc_index.py` writes these files with its own; its --check, CI's `lint`, fails when a week
changed and a README did not, and names the videos no week shows any more (`left_over`).
"""

import datetime
import html
import os
import re

import build_info

LANGS = ("ru", "es", "pt", "fr", "de", "it", "pl", "tr", "uk")  # the game's (src/shared/content/lang.gd), English aside
PAGES = {"README.md": "en", **{"docs/readme/README.%s.md" % lang: lang for lang in LANGS}}
BEGIN = "<!-- news: written by tools/doc_index.py from docs/WEEKLY_NEWS.md, do not edit -->"
END = "<!-- /news -->"
ICONS = "src/client/common/ui_icons_later.gd"
STYLE = "src/client/common/ui_style.gd"
MEDIA = "docs/media/"
ICON_DIR = MEDIA + "icons/"
WEEK_DIR = MEDIA + "weeks/"
SITE = "https://randomboygh.github.io/cloeverden/video/"  # the videos of WEEK_DIR on the game's site
ICON = 16  # the side of an icon's tile in the interface's pixels
SCENE = 108  # how wide a scene of a poster stands on the page: three in a row on a phone
VIDEO = re.compile(r"^\[!\[([^\]]+)\]\(media/weeks/([\w-]+)\.jpg\)\]")
MONTHS = {
    "en": "January February March April May June July August September October November December".split(),
    "ru": "января февраля марта апреля мая июня июля августа сентября октября ноября декабря".split(),
    "es": "enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre".split(),
    "pt": "janeiro fevereiro março abril maio junho julho agosto setembro outubro novembro dezembro".split(),
    "fr": "janvier février mars avril mai juin juillet août septembre octobre novembre décembre".split(),
    "de": "Januar Februar März April Mai Juni Juli August September Oktober November Dezember".split(),
    "it": "gennaio febbraio marzo aprile maggio giugno luglio agosto settembre ottobre novembre dicembre".split(),
    "pl": "stycznia lutego marca kwietnia maja czerwca lipca sierpnia września października listopada grudnia".split(),
    "tr": "Ocak Şubat Mart Nisan Mayıs Haziran Temmuz Ağustos Eylül Ekim Kasım Aralık".split(),
    "uk": "січня лютого березня квітня травня червня липня серпня вересня жовтня листопада грудня".split(),
}
OF = {"es": " de ", "pt": " de "}  # between the day, the month and the year; a space in the other languages
EARLIER = {
    "en": "Earlier weeks", "ru": "Прошлые недели", "es": "Semanas anteriores", "pt": "Semanas anteriores",
    "fr": "Semaines précédentes", "de": "Frühere Wochen", "it": "Settimane precedenti",
    "pl": "Wcześniejsze tygodnie", "tr": "Önceki haftalar", "uk": "Попередні тижні",
}


def video_line(title: str, name: str) -> str:
    """How a video of WEEK_DIR stands in docs/WEEKLY_NEWS.md: its poster, a link to it on the site."""
    return "[![%s](media/weeks/%s.jpg)](%s%s.mp4)" % (title, name, SITE, name)


def poster_of(name: str) -> str:
    return WEEK_DIR + name + ".jpg"


def film_of(name: str) -> str:
    return WEEK_DIR + name + ".mp4"


def videos() -> dict:
    """The videos of the weeks the README lists, by the week's Monday: [(title, name)], in the file's order."""
    out, week = {w["from"]: [] for w in build_info.weeks()}, ""
    with open(build_info.NEWS, encoding="utf-8") as f:
        lines = f.read().splitlines()
    for line in lines:
        if line.startswith("#"):
            w = build_info.WEEK.match(line)
            week = w.group(1) if w else ""
        elif line.startswith("[![") and week in out:
            v = VIDEO.match(line)
            if not v or line.rstrip() != video_line(*v.groups()):
                raise ValueError("%s: a video is a line %s, not %s" % (build_info.NEWS, video_line("title", "name"), line))
            for path in (poster_of(v.group(2)), film_of(v.group(2))):
                if not os.path.exists(path):
                    raise ValueError("%s: no %s" % (build_info.NEWS, path))
            out[week].append(v.groups())
    return out


def left_over() -> list:
    """What lies in WEEK_DIR and no week of the README shows: a week that leaves the list (build_info.WEEKS)
    takes its videos with it, or the repository's checkout would only grow."""
    shown = {path for films in videos().values() for _, name in films for path in (poster_of(name), film_of(name))}
    return sorted({WEEK_DIR + name for name in os.listdir(WEEK_DIR)} - shown) if os.path.isdir(WEEK_DIR) else []


def days(week: dict, lang: str, year: bool) -> str:
    """The days of a week: "December 14 – 20, 2026", «14 – 20 декабря 2026», «14 – 20 de diciembre de 2026»."""
    a, b = (datetime.date.fromisoformat(week[k]) for k in ("from", "to"))
    names = MONTHS[lang]
    if lang != "en":  # the day before the month
        day, of = "%d." if lang == "de" else "%d", OF.get(lang, " ")
        first = day % a.day + ("" if a.month == b.month else of + names[a.month - 1])
        return first + " – " + day % b.day + of + names[b.month - 1] + (of + "%d" % b.year if year else "")
    last = "%d" % b.day if a.month == b.month else "%s %d" % (names[b.month - 1], b.day)
    return "%s %d – %s" % (names[a.month - 1], a.day, last) + (", %d" % b.year if year else "")


def plain(text: str) -> str:
    """The text as Markdown shows it word for word."""
    return re.sub(r"([\\`*_\[\]<>])", r"\\\1", text)


def sentence(text: str) -> str:
    return text if text[-1:] in ".!?…" else text + "."


def scenes(poster: str) -> int:
    """How many scenes stand side by side in a poster: each is 9:16, the video's own shape."""
    with open(poster, "rb") as f:
        data = f.read()
    at = 2
    while at < len(data):  # the JPEG's segments up to its frame's, which holds the picture's size
        mark, size = data[at + 1], int.from_bytes(data[at + 2:at + 4], "big")
        if 0xC0 <= mark <= 0xC2:
            high, wide = (int.from_bytes(data[at + n:at + n + 2], "big") for n in (5, 7))
            return max(1, round(wide / high * 16 / 9))
        at += 2 + size
    raise ValueError("%s: no size found, is it a JPEG?" % poster)


def posters(films: list, media: str) -> list:
    if not films:
        return []
    out = ['<p align="center">']
    for title, name in films:
        alt = html.escape(title, quote=True)
        out.append('  <a href="%s%s.mp4"><img src="%s" width="%d" alt="▶ %s" title="%s"></a>'
                   % (SITE, name, media + poster_of(name).removeprefix(MEDIA), SCENE * scenes(poster_of(name)), alt, alt))
    return out + ["</p>", ""]


def told(text: str) -> tuple:
    """A week's text: its headline and its parts, [(icon, title, points)]."""
    head, parts = "", []
    for line in filter(None, (l.strip() for l in text.splitlines())):
        if line.startswith("@"):
            icon, _, title = line[1:].partition(" ")
            parts.append((icon, title, []))
        elif parts:
            parts[-1][2].append(line.removeprefix("- "))
        else:
            head = (head + " " + line).strip()
    return head, parts


def bullets(parts: list, media: str) -> list:
    return ['- <img src="%s%s.svg" width="20" height="20" align="absmiddle" alt=""> **%s.** %s'
            % (media + ICON_DIR.removeprefix(MEDIA), icon, plain(title), " ".join(sentence(plain(p)) for p in points))
            for icon, title, points in parts]


def news(path: str) -> str:
    """The block of the README at `path`: the newest week open, the earlier ones folded, each in its own fold.
    A week not told in the README's language is left out."""
    lang, media = PAGES[path], os.path.relpath(MEDIA, os.path.dirname(path) or ".") + "/"
    films = videos()
    weeks = [w for w in build_info.weeks() if lang in w["texts"]]
    out = [BEGIN]
    for n, week in enumerate(weeks):
        head, parts = told(week["texts"][lang])
        if n == 0:
            out += ["### " + days(week, lang, True), "", plain(head), ""]
        else:
            if n == 1:
                out += ["<details>", "<summary><b>%s</b></summary>" % EARLIER[lang], "<br>", ""]
            out += ["<details>", "<summary><b>%s.</b> %s</summary>"
                    % (days(week, lang, False), html.escape(head, quote=False))]
            out += ["<br>", ""] if films[week["from"]] else [""]
        out += posters(films[week["from"]], media) + bullets(parts, media) + [""]
        if n > 0:
            out += ["</details>", ""]
    if len(weeks) > 1:
        out += ["</details>", ""]
    return "\n".join(out[:-1] + [END])


def page(path: str) -> str:
    """The README at `path` with its news as they are now."""
    with open(path, encoding="utf-8") as f:
        text = f.read()
    a, b = text.find(BEGIN), text.find(END)
    if a < 0 or b < a:
        raise ValueError("%s: no lines «%s» and «%s»" % (path, BEGIN, END))
    return text[:a] + news(path) + text[b + len(END):]


def icons() -> dict:
    """The icons the weeks use: {name: the rows of its drawing}."""
    with open(ICONS, encoding="utf-8") as f:
        drawn = {m.group(1): re.findall(r'"([^"]+)"', m.group(2))
                 for m in re.finditer(r'^\t"(\w+)": \[\n((?:\t\t.*\n)+?)\t\],', f.read(), re.M)}
    used = {icon for w in build_info.weeks() for text in w["texts"].values() for icon, _, _ in told(text)[1]}
    missing = sorted(used - set(drawn))
    if missing:
        raise ValueError("%s: no icon %s in %s" % (build_info.NEWS, ", ".join(missing), ICONS))
    return {name: drawn[name] for name in sorted(used)}


def palette() -> dict:
    """The interface's colours by the letters the icons are drawn with (UiStyle.PALETTE)."""
    with open(STYLE, encoding="utf-8") as f:
        text = f.read()
    named = dict(re.findall(r'^const (\w+) := Color\("(#\w+)"\)', text, re.M))
    body = re.search(r"^const PALETTE := \{(.*?)\n\}", text, re.M | re.S).group(1)
    return {m[0]: m[1] or named[m[2]] for m in re.findall(r'"(\w)": (?:Color\("(#\w+)"\)|(\w+))', body)}


def svg(rows: list, colors: dict) -> str:
    """An icon on a dark tile of the interface, seen on GitHub's light page and on its dark one."""
    wide, high = max(map(len, rows)), len(rows)
    x0, y0 = (ICON - wide) // 2, (ICON - high) // 2
    out = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" shape-rendering="crispEdges">'
           % (ICON, ICON, ICON, ICON),
           '<path fill="#2a2019" d="M1 0h%dv1h1v%dh-1v1h-%dv-1h-1v-%dh1z"/>' % (ICON - 2, ICON - 2, ICON - 2, ICON - 2)]
    marks = {}
    for y, row in enumerate(rows):
        for m in re.finditer(r"([a-z])\1*", row):
            marks.setdefault(m.group(1), []).append("M%d %dh%dv1h-%dz" % (x0 + m.start(), y0 + y, len(m.group()), len(m.group())))
    out += ['<path fill="%s" d="%s"/>' % (colors[c], "".join(d)) for c, d in sorted(marks.items())]
    return "\n".join(out + ["</svg>"]) + "\n"


def wanted() -> dict:
    """The files written here and what each should hold: {path: text}."""
    colors = palette()
    out = {ICON_DIR + name + ".svg": svg(rows, colors) for name, rows in icons().items()}
    out.update({path: page(path) for path in PAGES})
    return out
