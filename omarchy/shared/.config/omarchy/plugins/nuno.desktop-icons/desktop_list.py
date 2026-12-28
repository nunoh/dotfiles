#!/usr/bin/env python3
"""Scan the user's Desktop directory and emit JSON metadata + crisp SVG icon paths."""

import configparser
import json
import mimetypes
import os
import re
import subprocess
import sys

IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp", ".avif"}
SVG_EXTS = {".svg", ".svgz"}

# Ordered SVG search roots (vector icons only, so HiDPI scaling is always razor-sharp)
ICON_SEARCH_DIRS = [
    "/usr/share/icons/breeze-dark/places/64",
    "/usr/share/icons/breeze/places/64",
    "/usr/share/icons/breeze-dark/mimetypes/64",
    "/usr/share/icons/breeze/mimetypes/64",
    "/usr/share/icons/breeze-dark/apps/48",
    "/usr/share/icons/breeze/apps/48",
    "/usr/share/icons/Adwaita/scalable/places",
    "/usr/share/icons/Adwaita/scalable/mimetypes",
]

EXT_ICON_MAP = {
    ".pdf": ["application-pdf"],
    ".zip": ["application-zip", "application-x-archive"],
    ".tar": ["application-x-tar", "application-x-archive"],
    ".gz": ["application-gzip", "application-x-compressed-tar"],
    ".tgz": ["application-x-compressed-tar", "application-gzip"],
    ".bz2": ["application-x-bzip-compressed-tar", "application-x-archive"],
    ".xz": ["application-x-xz-compressed-tar", "application-x-archive"],
    ".zst": ["application-x-zstd-compressed-tar", "application-x-archive"],
    ".7z": ["application-x-7z-compressed", "application-x-archive"],
    ".rar": ["application-x-rar", "application-x-archive"],
    ".md": ["text-markdown", "text-x-generic"],
    ".markdown": ["text-markdown", "text-x-generic"],
    ".txt": ["text-plain", "text-x-generic"],
    ".log": ["text-x-log", "text-plain", "text-x-generic"],
    ".json": ["application-json", "text-x-script"],
    ".yaml": ["application-x-yaml", "text-x-generic"],
    ".yml": ["application-x-yaml", "text-x-generic"],
    ".toml": ["text-x-generic"],
    ".xml": ["application-xml", "text-xml"],
    ".html": ["text-html"],
    ".htm": ["text-html"],
    ".css": ["text-css"],
    ".js": ["application-javascript", "text-javascript"],
    ".mjs": ["application-javascript", "text-javascript"],
    ".ts": ["text-x-typescript", "application-javascript"],
    ".tsx": ["text-x-typescript", "application-javascript"],
    ".jsx": ["application-javascript"],
    ".py": ["text-x-python"],
    ".sh": ["application-x-shellscript", "text-x-script"],
    ".bash": ["application-x-shellscript", "text-x-script"],
    ".zsh": ["application-x-shellscript", "text-x-script"],
    ".rs": ["text-rust", "text-x-csrc", "text-x-generic"],
    ".go": ["text-x-go", "text-x-generic"],
    ".c": ["text-x-csrc"],
    ".h": ["text-x-chdr"],
    ".cpp": ["text-x-c++src"],
    ".hpp": ["text-x-c++hdr"],
    ".java": ["text-x-java"],
    ".rb": ["application-x-ruby", "text-x-script"],
    ".lua": ["text-x-lua", "text-x-script"],
    ".sql": ["application-sql", "text-x-sql"],
    ".csv": ["text-csv", "x-office-spreadsheet"],
    ".xls": ["application-vnd.ms-excel", "x-office-spreadsheet"],
    ".xlsx": ["application-vnd.openxmlformats-officedocument.spreadsheetml.sheet", "x-office-spreadsheet"],
    ".ods": ["application-vnd.oasis.opendocument.spreadsheet", "x-office-spreadsheet"],
    ".doc": ["application-msword", "x-office-document"],
    ".docx": ["application-vnd.openxmlformats-officedocument.wordprocessingml.document", "x-office-document"],
    ".odt": ["application-vnd.oasis.opendocument.text", "x-office-document"],
    ".ppt": ["application-vnd.ms-powerpoint", "x-office-presentation"],
    ".pptx": ["application-vnd.openxmlformats-officedocument.presentationml.presentation", "x-office-presentation"],
    ".odp": ["application-vnd.oasis.opendocument.presentation", "x-office-presentation"],
    ".epub": ["application-epub+zip"],
    ".mp3": ["audio-mpeg", "audio-x-generic"],
    ".wav": ["audio-x-wav", "audio-x-generic"],
    ".flac": ["audio-flac", "audio-x-generic"],
    ".ogg": ["audio-x-vorbis+ogg", "audio-x-generic"],
    ".m4a": ["audio-mp4", "audio-x-generic"],
    ".mp4": ["video-mp4", "video-x-generic"],
    ".mkv": ["video-x-matroska", "video-x-generic"],
    ".webm": ["video-webm", "video-x-generic"],
    ".mov": ["video-quicktime", "video-x-generic"],
    ".avi": ["video-x-msvideo", "video-x-generic"],
    ".iso": ["application-x-cd-image"],
    ".appimage": ["application-x-executable"],
    ".deb": ["application-vnd.debian.binary-package", "application-x-archive"],
    ".rpm": ["application-x-rpm", "application-x-archive"],
    ".pkg": ["application-x-archive"],
}


def resolve_desktop_dir() -> str:
    home = os.path.realpath(os.path.expanduser("~"))
    default_desktop = os.path.join(home, "Desktop")
    try:
        out = subprocess.check_output(
            ["xdg-user-dir", "DESKTOP"], text=True, stderr=subprocess.DEVNULL
        ).strip()
        if out and os.path.isdir(out) and os.path.realpath(out) != home:
            return out
    except Exception:
        pass
    return default_desktop


def build_svg_index() -> dict[str, str]:
    index: dict[str, str] = {}
    for directory in ICON_SEARCH_DIRS:
        if not os.path.isdir(directory):
            continue
        try:
            with os.scandir(directory) as it:
                for entry in it:
                    if not entry.name.endswith(".svg"):
                        continue
                    stem = entry.name[:-4]
                    if stem not in index:
                        index[stem] = entry.path
        except OSError:
            continue
    return index


def find_svg(index: dict[str, str], candidates: list[str]) -> str:
    for name in candidates:
        if not name:
            continue
        if name in index:
            return index[name]
    return ""


def parse_desktop_file(path: str) -> tuple[str, str]:
    parser = configparser.ConfigParser(interpolation=None)
    try:
        parser.read(path, encoding="utf-8")
        if parser.has_section("Desktop Entry"):
            sec = parser["Desktop Entry"]
            display = sec.get("Name", "").strip()
            icon = sec.get("Icon", "").strip()
            return display, icon
    except Exception:
        pass
    return "", ""


def natural_sort_key(text: str):
    return [int(c) if c.isdigit() else c.lower() for c in re.split(r"(\d+)", text)]


def mime_candidates(path: str, ext: str, is_exec: bool) -> list[str]:
    candidates: list[str] = []
    if ext in EXT_ICON_MAP:
        candidates.extend(EXT_ICON_MAP[ext])

    mime, _ = mimetypes.guess_type(path)
    if mime:
        dashed = mime.replace("/", "-")
        candidates.append(dashed)
        major = mime.split("/", 1)[0]
        if major in ("text", "audio", "video", "image", "font"):
            candidates.append(f"{major}-x-generic")

    if is_exec:
        candidates.append("application-x-executable")

    candidates.extend(["text-x-generic", "application-octet-stream", "unknown"])
    return candidates


def main():
    desktop_dir = resolve_desktop_dir()
    svg_index = build_svg_index()
    items = []

    if os.path.isdir(desktop_dir):
        try:
            entries = list(os.scandir(desktop_dir))
        except OSError:
            entries = []

        for entry in entries:
            name = entry.name
            if name.startswith("."):
                continue

            full_path = entry.path
            is_symlink = entry.is_symlink()
            try:
                st = os.stat(full_path)
                is_dir = os.path.isdir(full_path)
                mtime = int(st.st_mtime * 1000)
                size = st.st_size
                is_exec = (not is_dir) and bool(st.st_mode & 0o111)
            except OSError:
                # Broken symlink
                is_dir = False
                mtime = 0
                size = 0
                is_exec = False

            ext = os.path.splitext(name)[1].lower()
            is_desktop_file = (not is_dir) and ext == ".desktop"
            is_image = (not is_dir) and ext in IMAGE_EXTS
            is_svg_file = (not is_dir) and ext in SVG_EXTS

            display_name = name
            icon_name = ""
            icon_path = ""

            if is_dir:
                icon_path = find_svg(svg_index, ["folder", "inode-directory"])
                icon_name = "folder"
            elif is_desktop_file:
                d_name, d_icon = parse_desktop_file(full_path)
                if d_name:
                    display_name = d_name
                if d_icon:
                    if os.path.isabs(d_icon) and os.path.isfile(d_icon):
                        icon_path = d_icon
                    else:
                        icon_name = d_icon
                        icon_path = find_svg(svg_index, [d_icon, "application-x-executable"])
                else:
                    icon_name = "application-x-executable"
                    icon_path = find_svg(svg_index, ["application-x-executable"])
            elif is_svg_file:
                icon_path = full_path
                icon_name = "image-x-generic"
            else:
                candidates = mime_candidates(full_path, ext, is_exec)
                icon_path = find_svg(svg_index, candidates)
                icon_name = candidates[0] if candidates else "text-x-generic"

            items.append({
                "name": display_name,
                "fileName": name,
                "path": full_path,
                "isDir": is_dir,
                "isSymlink": is_symlink,
                "isDesktopFile": is_desktop_file,
                "isImage": is_image,
                "iconName": icon_name,
                "iconPath": icon_path,
                "mtime": mtime,
                "size": size,
            })

    items.sort(key=lambda item: (0 if item["isDir"] else 1, natural_sort_key(item["name"])))
    json.dump({"desktopDir": desktop_dir, "items": items}, sys.stdout, ensure_ascii=False)
    sys.stdout.write("\n")


if __name__ == "__main__":
    main()
