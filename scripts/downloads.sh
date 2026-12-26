#!/bin/bash
# How many times each released version of the app has been downloaded.
set -euo pipefail
cd "$(dirname "$0")/.."
slug=$(git remote get-url origin | sed -E 's#^(https://github\.com/|git@github\.com:)##; s#\.git$##')
curl -fsSL "https://api.github.com/repos/$slug/releases?per_page=100" | node -e '
  const releases = JSON.parse(require("fs").readFileSync(0));
  let total = 0;
  for (const r of releases) {
    const n = r.assets.reduce((sum, a) => sum + a.download_count, 0);
    total += n;
    console.log(r.tag_name.padEnd(12), n);
  }
  console.log(releases.length ? "total".padEnd(12) + " " + total : "No releases yet.");
'
