#!/usr/bin/env bash
# Builds the web version and publishes it to GitHub Pages (gh-pages branch).
# Live at https://talal2ali.github.io/Jawwali-Kids/
set -euo pipefail
cd "$(dirname "$0")"
export PATH=$HOME/development/flutter/bin:$PATH
flutter build web --release --base-href /Jawwali-Kids/
cd build/web
touch .nojekyll
rm -rf .git
git init -q -b gh-pages
git add -A
git -c user.name=Talal -c user.email=talal2ali@gmail.com commit -qm "Deploy web build"
git push -qf https://github.com/talal2ali/Jawwali-Kids.git gh-pages
rm -rf .git
echo "Deployed: https://talal2ali.github.io/Jawwali-Kids/"
