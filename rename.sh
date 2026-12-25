#!/usr/bin/env bash
set -eu -o pipefail
OLDNAME="fibonacci"
NEWNAME="paip"
find . -name .git -prune -o -type f -not -name "rename.sh" -exec sed -i "s/$OLDNAME/$NEWNAME/g" {} \;
find . -name .git -prune -o -type f -exec rename "$OLDNAME" "$NEWNAME" {} \;
