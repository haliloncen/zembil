#!/bin/zsh
# Makes a buildable copy of demopkg in OUT: Package.swift, the app's kits by symlink, the four demos patched (patch.py).
# usage: prepare.zsh APP_PREVIEW OUT      then: cd OUT && ZEMBIL_PREVIEW=APP_PREVIEW swift build
set -eu
APP=${1:?APP_PREVIEW: the preview/ folder of an app worktree}; OUT=${2:?OUT: a scratch folder}
HERE=${0:A:h}
mkdir -p $OUT/Sources
cp $HERE/Package.swift $OUT/
for k in SideChannel CPty PtyKit GhosttyTerminalFixed EngineKit ResourceKit MarkKit ToolKit ToolMarks PanelKit NotchKit LocaleKit SplitKit \
         AccountKit AccountViewKit SmartKit MarkdownKit SmartCardKit; do
  ln -sfn $APP/Sources/$k $OUT/Sources/$k
done
python3 $HERE/patch.py $APP $OUT
