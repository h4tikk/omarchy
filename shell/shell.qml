import QtQuick
import Quickshell
import qs.Ui
import "plugins/bar"
import "plugins/bar/widgets"

ShellRoot {
  id: root
  SystemClock { id: clock; precision: SystemClock.Minutes }
  Component { id: titleWidget; ActiveWindow {} }
  Component { id: trayWidget; Tray {} }
  Component {
    id: timeWidget
    BarWidget {
      implicitWidth: label.implicitWidth
      implicitHeight: label.implicitHeight
      Text {
        id: label
        anchors.centerIn: parent
        color: parent.bar?.barForeground ?? "white"
        font.family: parent.bar?.fontFamily ?? "monospace"
        pixelSize: 14
        text: Qt.formatDateTime(clock.date, "dddd HH:mm")
      }
    }
  }

  Bar {
    barWidgetRegistry: QtObject {
      readonly property var widgets: ({
        "omarchy.active-window": { component: titleWidget },
        "omarchy.clock": { component: timeWidget },
        "omarchy.tray": { component: trayWidget }
      })
      function metadataFor(id) { return widgets[id] ? { firstParty: true } : null }
    }
    barConfig: ({
      position: "top",
      background: "opaque",
      layout: {
        left: [{ id: "omarchy.active-window" }],
        center: [{ id: "omarchy.clock" }],
        right: [{ id: "omarchy.tray" }]
      }
    })
  }
}
