import QtQuick
import Quickshell.Wayland

QtObject {
  property var window: null
  property bool bringsBack: false
  readonly property var windows: ToplevelManager.toplevels.values
    .filter(w => !w.parent && (!window?.screen || !w.screens.length || w.screens.includes(window.screen)))
    .map(w => ({ toplevel: w, appId: w.appId, minimized: w.minimized }))

  function title(entry) { return entry.toplevel.title || entry.appId }
  function bringForward(entry) { entry.toplevel.activate() }
}
