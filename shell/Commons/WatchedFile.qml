import QtQuick
import Quickshell.Io

QtObject {
  id: root

  property string path: ""
  readonly property string text: reader.text()

  function reread() {
    watcher.reload()
    reader.reload()
  }

  onPathChanged: Qt.callLater(function() { root.reader.reload() })

  readonly property FileView reader: FileView {
    path: root.path
    printErrors: false
    preload: false
    blockAllReads: true
  }

  readonly property FileView watcher: FileView {
    path: root.path
    watchChanges: true
    printErrors: false
    preload: false
    onFileChanged: root.reread()
  }
}
