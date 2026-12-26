#!/bin/bash
# Builds the film stage: MC-Vector's Files view, started by FilmStage instead of
# the app. The commit is fixed: later ones keep the view elsewhere. Everything
# goes to native/.build/film in the MC-Vector checkout.
# Needs native/build.sh to have run there once (the Rust library comes from it),
# and the resources of an app from before the view moved to FilesKit; name one
# with RESOURCES_APP. Remove native/.build/film/worktree with
# `git worktree remove` when done.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="${MC_VECTOR:-$here/../../../JS/App/MC-Vector}"
repo="$(cd "$repo" && pwd)"
film="$repo/native/.build/film"
tree="$film/worktree"
[ -d "$tree" ] || git -C "$repo" worktree add --detach -q "$tree" "${REVISION:-96abcab4}"
native="$tree/native"
mkdir -p "$native/.build"
[ -d "$native/.build/rust/lib" ] || cp -R "$repo/native/.build/rust" "$native/.build/"

mkdir -p "$native/Sources/MCVector/Film"
cp "$here"/stage/*.swift "$native/Sources/MCVector/Film/"
git -C "$tree" checkout -q -- native/Sources native/Package.swift
files="$native/Sources/MCVector/Files"
perl -0pi -e 's/static func main\(\) \{\n/static func main() {\n        FilmStage.run()\n/' "$native/Sources/MCVector/MCVectorApp.swift"
# The root of a general file browser is a folder, not a server.
perl -pi -e 's/"server\.rack"/"folder.fill"/' "$files/FilesPathBar.swift"
# Check Format is MC-Vector's own button.
perl -pi -e 's/, "validate",$/,/' "$files/Toolbar/ToolbarLayout.swift"
# Whether to ask before the Trash is up to the app that uses FilesKit; the film does not, like Finder.
perl -0pi -e 's/return await feedback\.confirm\(\s*title: L10n\.t\("native\.files\.trashConfirm".*?\n        \)/return true/s' \
  "$files/FilesActions.swift"
# A picture being resized keeps showing the size at hand instead of the icon.
perl -0pi -e 's/static func cached\(_ key: String\) -> NSImage\? \{ cache\[key\] \}/static func cached(_ key: String) -> NSImage? { cache[key] }\n\n    static func nearest(_ key: String) -> NSImage? {\n        guard let cut = key.lastIndex(of: "x") else { return nil }\n        return cache.filter { \$0.key.hasPrefix(key[...cut]) }.max { \$0.value.size.width < \$1.value.size.width }?.value\n    }/; s/image \?\? FileThumbnails\.cached\(key\)/image ?? FileThumbnails.cached(key) ?? FileThumbnails.nearest(key)/' \
  "$files/FileThumbnails.swift"

# Half speed (FilmStage.slow): the timers of the views, and the animations of a copy of GlassKit.
perl -pi -e 's/\.seconds\(1\.6\)/.seconds(3.2)/' "$files/FilesActions.swift"
glasskit="$film/GlassKit"
if [ ! -d "$glasskit" ]; then
  git clone -q --depth 1 --branch v0.2.1 https://github.com/tukuyomil032/GlassKit "$glasskit"
  perl -pi -e 's/(: \.(?:smooth|snappy)\(duration: )([\d.]+)/$1 . $2 * 2/e; s/(: \.spring\(response: )([\d.]+)/$1 . $2 * 2/e' \
    "$glasskit/Sources/GlassKit/Motion.swift"
fi
perl -pi -e 's|\.package\(url: "https://github.com/tukuyomil032/GlassKit", .*?\)\),|.package(path: "'"$glasskit"'"),|' "$native/Package.swift"

# DEBUG keeps the setting that points the app at another data folder.
flags=(--package-path "$native" --scratch-path "$film/swift" -c release --product MCVector
  -Xswiftc -DDEBUG -Xlinker -L -Xlinker "$native/.build/rust/lib")
swift build "${flags[@]}"
app="$film/FilesKit Film.app"
rm -rf "$app"
cp -R "${RESOURCES_APP:-$repo/native/.build/app/MC-Vector Native.app}" "$app"
cp "$(swift build "${flags[@]}" --show-bin-path)/MCVector" "$app/Contents/MacOS/MCVector"
# Its own identity, so the settings of the app someone uses stay as they are.
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.tukuyomi032.fileskit.film" "$app/Contents/Info.plist"
codesign --force --deep -s - "$app" 2>/dev/null
echo "$app"
