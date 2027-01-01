pragma Singleton
import QtQuick
import Quickshell
import "Plural.js" as Plural
import "Numbers.js" as Numbers

QtObject {
  id: root

  readonly property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")

  readonly property string language: languageCode(languageFile.text)
  readonly property var localeSettings: parseCatalog(registryFile.text)[root.language] || ({})
  readonly property string formatLocale: localeSettings.formatLocale || "en-US"
  readonly property string decimal: localeSettings.decimal || "."

  readonly property string zeroDigit: localeSettings.zeroDigit || "0"
  readonly property bool rightToLeft: localeSettings.direction === "rtl"

  readonly property var englishStrings: parseCatalog(englishCatalogFile.text)
  readonly property var languageStrings: parseCatalog(languageCatalogFile.text)
  readonly property var strings: {
    var merged = ({})
    for (var k in root.englishStrings) merged[k] = root.englishStrings[k]
    for (var k2 in root.languageStrings) merged[k2] = root.languageStrings[k2]
    return merged
  }

  function t(key, fallback) {
    var value = root.strings[key]
    if (value && typeof value === "object") value = value.other
    if (typeof value === "string" && value.length > 0) return value
    return fallback !== undefined ? fallback : key
  }

  function tn(key, count, fallback) {
    var value = Plural.pick(root.languageStrings[key], root.language, count)
    if (typeof value !== "string" || value.length === 0) value = Plural.pick(root.englishStrings[key], "en", count)
    if (typeof value === "string" && value.length > 0) return value
    return fallback !== undefined ? fallback : key
  }

  function formatNumber(value, decimals) {
    return Numbers.format(value, decimals, root.decimal, root.zeroDigit)
  }

  function parseCatalog(raw) {
    try {
      var parsed = JSON.parse(raw || "{}")
      return (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : ({})
    } catch (e) {
      return ({})
    }
  }

  function languageCode(raw) {
    var code = String(raw || "").trim()
    if (!/^[a-z]{2,3}(-[A-Za-z]{2})?$/.test(code)) code = "en"
    return code
  }

  property WatchedFile languageFile: WatchedFile {
    path: Quickshell.env("OMARCHY_LANGUAGE_FILE") || (root.configHome + "/omarchy/language")
  }

  property WatchedFile englishCatalogFile: WatchedFile {
    path: root.omarchyPath + "/default/i18n/en/shell.json"
  }

  property WatchedFile languageCatalogFile: WatchedFile {
    path: root.omarchyPath + "/default/i18n/" + root.language + "/shell.json"
  }

  property WatchedFile registryFile: WatchedFile {
    path: root.omarchyPath + "/default/i18n/locales.json"
  }
}
