#!/bin/bash
# Regenerate s4lt/web/static/tailwind.css. Run it after using a new Tailwind
# class in a template. Needs Node; the app itself does not.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
printf '@tailwind base;\n@tailwind components;\n@tailwind utilities;\n' |
    npx --yes tailwindcss@3.4.17 --input - --minify \
        --content './s4lt/web/templates/**/*.html,./s4lt/web/**/*.py' \
        --output s4lt/web/static/tailwind.css
