#!/usr/bin/env python3
"""Summarise a probe hierarchy dump (dump-*.json) or one frame of frames.jsonl.

usage: summarize.py <dump.json> [more dumps...]
Prints the bottom chrome: tab bar platters, auxiliary circle, tab buttons with
their icon/label frames and colours, the selection lens, accessory views,
search fields, the keyboard frame and the safe area the content receives.
"""
import json
import sys

KEYS = ("_UITabBarItemPlatterView", "_UITabBarAuxiliaryView", "_UITabButton", "_UILiquidLensView",
        "Accessory", "SearchTextField", "UISearchBar", "_UIBottomTabBarGroupView", "UITabBar",
        "SearchField", "UIKeyboard", "MinimizedTab", "Minimized")


def short(cls):
    for part in ("SelectedContentView", "ContentView", "TitleWrapperView", "Label", "BadgeContainerView"):
        if cls.endswith(part):
            return part
    return cls


def rgb(c):
    if not c:
        return ""
    return "(%d,%d,%d,%.2f)" % (round(c[0] * 255), round(c[1] * 255), round(c[2] * 255), c[3])


def show(views, header):
    print(header)
    parents = []
    for v in views:
        depth = v.get("depth", 0)
        parents = parents[:depth]
        parents.append(v["c"])
        cls = v["c"]
        interesting = any(k in cls for k in KEYS) or (
            any("_UITabButton" in p for p in parents[:-1]) and (cls == "UIImageView" or cls.endswith("Label")))
        if not interesting or v["f"][2] <= 0 and v["f"][3] <= 0:
            continue
        container = next((short(p) for p in reversed(parents[:-1]) if p.endswith("ContentView")), "")
        extra = []
        if "text" in v:
            extra.append(repr(v["text"]))
        if v.get("image"):
            img = v["image"]
            extra.append(img[img.find("symbol("):img.find(")") + 1] if "symbol(" in img else "image")
        if v.get("textRGBA"):
            extra.append("text" + rgb(v["textRGBA"]))
        if v.get("tintRGBA") and (cls == "UIImageView" or "_UITabButton" in cls):
            extra.append("tint" + rgb(v["tintRGBA"]))
        if "selected" in v:
            extra.append("selected=%s" % v["selected"])
        if v.get("axLabel"):
            extra.append("ax=%r" % v["axLabel"])
        print("  %-28s %-20s f=%-34s a=%.2f %s" % (short(cls)[:28], container[:20], v["f"], v["a"], " ".join(extra)))


def main():
    for path in sys.argv[1:]:
        d = json.load(open(path))
        print("==", path, d.get("label"), d.get("os"), "screen", d.get("screen"), "scale", d.get("scale"))
        print("   selection", d.get("selection"), "placement", d.get("placement"), "safeArea", d.get("safeArea"),
              "keyboard", d.get("keyboard"))
        for v in d["views"]:
            if "adjustedInset" in v and v["f"][3] > 300 and v["a"] > 0 and v["f"][0] == 0:
                print("   scroll", v["f"], "offset", v.get("offset"), "adjustedInset(t,l,b,r)", v["adjustedInset"],
                      "safeArea", v.get("safeArea"))
        show(d["views"], "")


if __name__ == "__main__":
    main()
