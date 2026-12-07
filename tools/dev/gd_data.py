"""Reads constant tables out of the game's GDScript files, for the mock-up and art tools.

    import gd_data
    WEAPONS = gd_data.const("scripts/ship_data.gd", "WEAPONS")

Handles the literals the data files use: dicts, arrays, strings, numbers, true/false/null, Color("..."),
Vector2/Vector2i(...) and Rect2(...); a name it doesn't know (another constant) comes back as its name in a string.
"""
import ast
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def _block(text, name):
    m = re.search(r"^const %s\s*(?::=|=|:\s*\w+\s*=)\s*" % re.escape(name), text, re.M)
    if not m:
        raise KeyError(name)
    i = m.end()
    opener = text[i]
    pair = {"{": "}", "[": "]"}[opener]
    depth, j, in_str = 0, i, None
    while j < len(text):
        c = text[j]
        if in_str:
            if c == "\\":
                j += 2
                continue
            if c == in_str:
                in_str = None
        elif c in "\"'":
            in_str = c
        elif c == "#":
            j = text.index("\n", j)
            continue
        elif c in "{[":
            depth += 1
        elif c in "}]":
            depth -= 1
            if depth == 0:
                return text[i:j + 1]
        j += 1
    raise ValueError("unclosed " + name)


def _strip_comments(src):
    out, in_str, i = [], None, 0
    while i < len(src):
        c = src[i]
        if in_str:
            out.append(c)
            if c == "\\":
                out.append(src[i + 1]); i += 2; continue
            if c == in_str:
                in_str = None
        elif c in "\"'":
            in_str = c; out.append(c)
        elif c == "#":
            while i < len(src) and src[i] != "\n":
                i += 1
            continue
        else:
            out.append(c)
        i += 1
    return "".join(out)


def _code(seg):
    """The rewrites for a stretch of code outside any string."""
    seg = re.sub(r'\b(?:Vector2i?|Rect2i?|Color)\(', '(', seg)
    seg = re.sub(r'\btrue\b', 'True', seg)
    seg = re.sub(r'\bfalse\b', 'False', seg)
    seg = re.sub(r'\bnull\b', 'None', seg)
    return re.sub(r'(?<![\w.])([A-Z_][A-Z0-9_]{2,})(?![\w(])', r'"\1"', seg)   # other constants, by name


def to_python(src):
    src = _strip_comments(src)
    src = re.sub(r'Color\("([^"]*)"\)', r'"\1"', src)
    out, i, start, in_str = [], 0, 0, None
    while i < len(src):
        c = src[i]
        if in_str:
            if c == "\\":
                i += 2
                continue
            if c == in_str:
                out.append(src[start:i + 1]); in_str = None; start = i + 1
        elif c in "\"'":
            out.append(_code(src[start:i])); in_str = c; start = i
        i += 1
    out.append(_code(src[start:]))
    return ast.literal_eval("".join(out))


def const(path, name):
    text = open(os.path.join(ROOT, path), encoding="utf-8").read()
    return to_python(_block(text, name))
