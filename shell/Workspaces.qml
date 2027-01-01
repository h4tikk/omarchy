import QtQuick
import Quickshell
import qs.Ui
import qs.Commons as C

BarWidget {
  id: root
  required property var host
  readonly property string output: root.QsWindow.window?.screen?.name || ""
  readonly property var spaces: host.workspaces.filter(w => w.output === output
    && (host.config.bar.hideEmpty !== true || w.active || w.occupied))
  readonly property int inset: host.config.bar.background === "modules" ? 6 : 0
  implicitWidth: root.vertical ? barSize : grid.implicitWidth + inset * 2
  implicitHeight: root.vertical ? grid.implicitHeight + inset * 2 : barSize
  Grid {
    id: grid
    anchors.centerIn: parent
    columns: root.vertical ? 1 : Math.max(1, root.spaces.length)
    Repeater {
      model: root.spaces
      delegate: Rectangle {
        required property var modelData
        width: root.vertical ? Math.min(22, root.barSize - 8) : 23
        height: root.vertical ? 23 : Math.min(22, root.barSize - 8)
        radius: Math.min(width / 2, height / 2, C.Style.cornerRadius)
        color: modelData.active ? C.Color.accent : "transparent"
        Text {
          anchors.centerIn: parent
          font.family: C.Style.font.family
          font.pixelSize: Math.min(root.host.textSize - 1, parent.height - 4)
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
