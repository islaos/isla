# Spell checking dictionaries for the island's web views (Slack, WhatsApp):
# Hunspell's Brazilian Portuguese and US English, converted to Chromium's
# .bdic format by the qtwebengine the island runs on. Each file is named
# for the language code the views ask for (shell/apps/web/WebApp.qml), and
# QtWebEngine finds the directory through QTWEBENGINE_DICTIONARIES_PATH.
{
  runCommand,
  qt6,
  hunspellDicts,
}:

runCommand "isla-web-dictionaries" { } ''
  dir=$out/share/qtwebengine_dictionaries
  mkdir -p "$dir"
  convert() {
    ${qt6.qtwebengine}/libexec/qwebengine_convert_dict "$1" "$dir/$2.bdic"
  }
  convert ${hunspellDicts.pt_BR}/share/hunspell/pt_BR.dic pt-BR
  convert ${hunspellDicts.en_US}/share/hunspell/en_US.dic en-US
''
