#!/bin/bash
# Builds the app and website and puts them on GitHub Pages (the gh-pages branch of this repository).
set -euo pipefail
cd "$(dirname "$0")/.."

remote="${PUBLISH_REMOTE:-$(git remote get-url origin)}"
slug=$(git remote get-url origin | sed -E 's#^(https://github\.com/|git@github\.com:)##; s#\.git$##')
owner=$(echo "${slug%%/*}" | tr '[:upper:]' '[:lower:]')
url="https://$owner.github.io/${slug##*/}"

npm run dist
npm run site -- "$url"

# gh-pages holds only the built website, so it is replaced each time
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R site/. "$tmp/"
touch "$tmp/.nojekyll"
git -C "$tmp" init -q -b gh-pages
git -C "$tmp" add -A -f
git -C "$tmp" commit -qm "Publish website"
git -C "$tmp" push -f "$remote" gh-pages

echo
echo "Website:  $url/"
echo "Install:  curl -fsSL $url/install.sh | bash"
