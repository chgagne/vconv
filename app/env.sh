# Sourcé par test.sh et build.sh. Les Command Line Tools seuls n'ont pas le
# greffon de macros de SwiftUI (@State) et perdent parfois celui de Swift
# Testing : on prend la chaîne d'outils de Xcode quand elle est installée.
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
