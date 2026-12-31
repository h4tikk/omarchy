import QtQuick
import Quickshell
import qs.Ui
import qs.Commons as C

BarWidget {
  id: root
  required property var host
  readonly property string output: root.QsWindow.window?.screen?.name || ""
  readonly property var spaces: host.workspaces.filter(w => w.output === output)
  implicitWidth: root.vertical? barSize : grid.implicitWidth
  implicitHeight: root.vertical? grid.implicitHeight : barSize
  Grid {
    id: grid
    anchors.centerIn: parent
    columns: root.vertical ? 1 : Math.max(1, root.spaces.length)
    Repeater {
      model: root.spaces
      delegate: Rectangle {
        required property var modelData
        width: 23
        height: 22
        color: modelData.active ? C.Color.accent : "transparent"
        Text {
          anchors.centerIn: parent
          font.family: C.Style.font.family
          font.pixelSize: 13
          text: parent.modelData.index
          color: parent.modelData.active ? C.Color.background : (root.bar?.barForeground ?? C.Color.foreground)
          opacity: parent.modelData.occupied || parent.modelData.active || mouse.containsMouse ? 1 : 0.48
        }
        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          onClicked: Quickshell.execDetached(["umbriel", "workspace-activate", parent.modelData.id, root.output])
        }
      }
    }
  }
}
