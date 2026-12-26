#!/bin/bash
# Publishes the website to GitHub Pages, with the app served from a GitHub Release so downloads are counted.
#   npm run publish-site -- v0.3.0
# A new version builds the app and waits while you upload it. An existing version only updates the website.
set -euo pipefail
cd "$(dirname "$0")/.."

version="${1:-}"
[[ $version =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Usage: npm run publish-site -- v0.3.0" >&2; exit 1; }

remote="${PUBLISH_REMOTE:-$(git remote get-url origin)}"
slug=$(git remote get-url origin | sed -E 's#^(https://github\.com/|git@github\.com:)##; s#\.git$##')
owner=$(echo "${slug%%/*}" | tr '[:upper:]' '[:lower:]')
url="https://$owner.github.io/${slug##*/}"
name="Mochi-Terminal-arm64.zip"
asset="${RELEASE_BASE:-https://github.com/$slug/releases/download}/$version/$name"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if curl -fsSL "$asset" -o "$tmp/$name" 2>/dev/null; then
  echo "$version is already released, so only the website is being updated."
  mkdir -p dist
  cp "$tmp/$name" "dist/$name"                       # the installer must match what people actually download
else
  VERSION="${version#v}" npm run dist
  echo
  echo "Now upload the app:"
  echo "  1. Open https://github.com/$slug/releases/new?tag=$version"
  echo "  2. Drag in this file:  $PWD/dist/$name"
  echo "  3. Click 'Publish release'"
  while true; do
    read -r -p "Press Return once it is published (Ctrl+C to stop)... " || exit 1
    if curl -fsSL "$asset" -o "$tmp/$name" 2>/dev/null; then
      cmp -s "$tmp/$name" "dist/$name" && break
      echo "The uploaded file is not the one just built. Replace it with dist/$name."
    else
      echo "Can't download it yet. Check the tag is exactly $version and the release is published, not a draft."
    fi
  done
fi

npm run site -- "$url" "$asset"

# gh-pages holds only the built website, so it is replaced each time
mkdir "$tmp/site"
cp -R site/. "$tmp/site/"
touch "$tmp/site/.nojekyll"
git -C "$tmp/site" init -q -b gh-pages
git -C "$tmp/site" add -A -f
git -C "$tmp/site" commit -qm "Publish website $version"
git -C "$tmp/site" push -f "$remote" gh-pages

echo
echo "Website:  $url/"
echo "Install:  curl -fsSL $url/install.sh | bash"
echo "Downloads so far:  npm run downloads"
