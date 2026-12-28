#!/usr/bin/env python3
"""Embed panel/index.html into the split11 yamabiko-panel binary.

yamabiko-panel was built with //go:embed index.html; the page lives as one
fixed-size blob in the Mach-O.  Replacing it with a blob of the exact same
length keeps every Go string header, rodata offset and symbol valid.  Shorter
HTML is padded with spaces after </html>, which browsers ignore.

Usage: patch_panel_html.py BASE_BINARY HTML_FILE OUT_BINARY
"""
import os
import stat
import sys


def die(msg):
    sys.stderr.write("patch_panel_html: " + msg + "\n")
    sys.exit(1)


def main():
    if len(sys.argv) != 4:
        die("usage: patch_panel_html.py BASE_BINARY HTML_FILE OUT_BINARY")
    base_path, html_path, out_path = sys.argv[1:4]
    data = bytearray(open(base_path, "rb").read())
    start = data.find(b"<!DOCTYPE html>")
    if start < 0 or data.find(b"<!DOCTYPE html>", start + 1) >= 0:
        die("base binary must contain exactly one embedded HTML document")
    end_marker = b"</body>\n</html>\n"
    if data.count(end_marker) != 1:
        die("base binary must contain exactly one </body></html> terminator")
    end = data.find(end_marker, start) + len(end_marker)
    if end <= start:
        die("embedded HTML terminator not found after start")
    orig_len = end - start

    html = open(html_path, "rb").read()
    if not html.startswith(b"<!DOCTYPE html>"):
        die("HTML file must start with <!DOCTYPE html>")
    if not html.rstrip().endswith(b"</html>"):
        die("HTML file must end with </html>")
    if len(html) > orig_len:
        die(
            "HTML is %d bytes but embedded blob is only %d bytes (%d over)"
            % (len(html), orig_len, len(html) - orig_len)
        )
    if len(html) < orig_len:
        if not html.endswith(b"\n"):
            html += b"\n"
        pad = orig_len - len(html)
        if pad < 0:
            die("HTML plus newline exceeds embedded blob")
        html += b" " * pad
    assert len(html) == orig_len

    data[start:end] = html
    tmp = out_path + ".tmp"
    with open(tmp, "wb") as fh:
        fh.write(data)
    os.chmod(tmp, stat.S_IMODE(os.stat(base_path).st_mode))
    os.replace(tmp, out_path)
    print(
        "embedded %s into %s (HTML %d bytes, blob %d bytes at offset %d)"
        % (html_path, out_path, len(open(html_path, "rb").read()), orig_len, start)
    )


if __name__ == "__main__":
    main()
