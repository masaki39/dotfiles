#!/usr/bin/env bash
# Render a Markdown file to a local HTML page with pandoc and open it in the browser.
# Usage: mdview.sh FILE
set -euo pipefail

src=${1:?usage: mdview FILE}
[ -f "$src" ] || { echo "mdview: not a file: $src" >&2; exit 1; }
dir=$(cd "$(dirname "$src")" && pwd)
name=$(basename "$src")
out_dir=${TMPDIR:-/tmp}/mdview
mkdir -p "$out_dir"
out="$out_dir/${name%.*}-$(printf '%s' "$dir/$name" | cksum | cut -d' ' -f1).html"
# <base> makes relative links and images resolve against the source directory.
base=$(printf '%s' "$dir" | sed 's/%/%25/g; s/ /%20/g; s/#/%23/g; s/?/%3F/g; s/&/%26/g; s/"/%22/g')

# The CSP keeps scripts in raw HTML from running (math is MathML, so none are needed).
header=$(cat <<EOF
<base href="file://$base/">
<meta http-equiv="Content-Security-Policy" content="script-src 'none'">
<style>
:root { color-scheme: light dark; }
body { max-width: 46em; margin: 0 auto; padding: 2em; font: 16px/1.7 -apple-system, sans-serif; }
img { max-width: 100%; }
pre { padding: 1em; overflow-x: auto; border-radius: 6px; background: #8882; }
code { font-family: ui-monospace, monospace; font-size: .9em; }
table { border-collapse: collapse; }
th, td { border: 1px solid #8886; padding: .3em .8em; }
blockquote { margin-left: 0; padding-left: 1em; border-left: 4px solid #8886; }
a { color: #4c8ed9; }
</style>
EOF
)

pandoc -f gfm+wikilinks_title_after_pipe+yaml_metadata_block -t html5 -s \
  --math-method=mathml --syntax-highlighting=none \
  --metadata pagetitle="$name" -H <(printf '%s\n' "$header") -o "$out" "$dir/$name"

if [[ $OSTYPE == darwin* ]]; then open "$out"; else xdg-open "$out"; fi
