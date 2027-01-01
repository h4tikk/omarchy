import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons as C
import "Config.js" as Config

ColumnLayout {
  id: launcher
  required property var host
  spacing: 10

  function launch(app) {
    if (!app) return
    const id = app.id
    app.execute()
    host.save({ recent: Config.remember(host.config.recent || [], id) })
    host.page = ""
  }

  Controls.TextField {
    id: query
    Layout.fillWidth: true
    implicitHeight: 46
    leftPadding: 14
    font.family: C.Style.font.family
    font.pixelSize: 14
    color: C.Color.foreground
    placeholderText: "Поиск приложений"
    placeholderTextColor: Qt.alpha(C.Color.foreground, 0.6)
    background: Rectangle { radius: C.Style.cornerRadius; color: "transparent"; border.color: C.Color.accent }
    focus: true
    Component.onCompleted: forceActiveFocus()
    Keys.onDownPressed: apps.incrementCurrentIndex()
    Keys.onUpPressed: apps.decrementCurrentIndex()
    onAccepted: launcher.launch(apps.model[apps.currentIndex])
  }

  ListView {
    id: apps
    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    keyNavigationWraps: true
    highlightMoveDuration: 0
    model: Config.rank(DesktopEntries.applications.values, query.text, launcher.host.config.recent || [])
    onModelChanged: { currentIndex = 0; positionViewAtBeginning() }
    Text {
      anchors.centerIn: parent
      font.family: C.Style.font.family
      font.pixelSize: 14
      text: "Ничего не найдено"
      color: C.Color.foreground
      visible: !apps.count
    }
    delegate: Rectangle {
      radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
      id: row
      required property var modelData
      width: apps.width
      height: 52
      color: ListView.isCurrentItem ? Qt.alpha(C.Color.accent, 0.22) : hover.hovered ? Qt.alpha(C.Color.foreground, 0.09) : "transparent"
      HoverHandler { id: hover }
      RowLayout {
        anchors.fill: parent
        anchors.margins: 10
        spacing: 14
        Image {
          Layout.preferredWidth: 32
          Layout.preferredHeight: 32
          fillMode: Image.PreserveAspectFit
          source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon) : ""
          Text { anchors.centerIn: parent; visible: !parent.source.toString() || parent.status === Image.Error; text: row.modelData.name.charAt(0); font.family: C.Style.font.family; font.pixelSize: 22; color: C.Color.accent }
          sourceSize: Qt.size(32,32)
        }
        Text {
          Layout.fillWidth: true
          text: row.modelData.name
          textFormat: Text.PlainText
          color: C.Color.foreground
          font.family: C.Style.font.family
          font.pixelSize: 14
          elide: Text.ElideRight
        }
        Text { visible: row.ListView.isCurrentItem; text: "↵"; color: C.Color.accent }
      }
      TapHandler { onTapped: launcher.launch(row.modelData) }
    }
  }
}
