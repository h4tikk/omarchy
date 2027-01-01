import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import qs.Commons as C

ColumnLayout {
  id: board
  required property var host
  readonly property var layout: host.config.bar.layout
  readonly property var hiddenKeys: Object.keys(host.widgetNames).filter(k => !host.sectionFor(k))
  property string moving: ""
  property string destination: ""
  property int insertion: 0
  property real pointerY: 0
  spacing: 8

  function track(source, mouse) {
    const pos = source.mapToItem(ghost.parent, mouse.x, mouse.y)
    ghost.x = pos.x - ghost.width / 2
    ghost.y = pos.y - ghost.height / 2
    destination = ""
    for (let i = 0; i < lanes.count; i++) {
      const lane = lanes.itemAt(i)
      const point = source.mapToItem(lane.list, mouse.x, mouse.y)
      if (!lane.list.contains(point)) continue
      destination = lane.modelData
      pointerY = point.y
      insertion = Math.min(lane.list.count, Math.max(0, Math.round((point.y + lane.list.contentY) / 34)))
      break
    }
  }

  component Label: Text {
    font.family: C.Style.font.family
    font.pixelSize: 13
    color: C.Color.foreground
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
  }
  component Tile: Rectangle {
    radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
    id: tile
    required property string keyName
    property bool removable: true
    property bool canJoin: false
    property bool linked: false
    height: 30
    color: Qt.alpha(C.Color.foreground, dragArea.containsMouse ? 0.16 : 0.08)
    opacity: board.moving === keyName ? 0.4 : 1
    Label {
      anchors.fill: parent
      anchors.leftMargin: 8
      anchors.rightMargin: tile.canJoin ? 55 : tile.removable ? 28 : 6
      text: "⠿  " + (board.host.widgetNames[tile.keyName] || tile.keyName)
    }
    MouseArea {
      id: dragArea
      anchors.fill: parent
      hoverEnabled: true
      preventStealing: true
      cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
      onPressed: mouse => {
        board.moving = tile.keyName
        board.track(dragArea, mouse)
      }
      onPositionChanged: mouse => { if (pressed) board.track(dragArea, mouse) }
      onCanceled: board.moving = ""
      onReleased: mouse => {
        board.track(dragArea, mouse)
        const key = board.moving
        board.moving = ""
        if (board.destination) board.host.place(key, board.destination, board.insertion)
      }
    }
    Rectangle {
      radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
      visible: tile.canJoin
      anchors.right: parent.right
      anchors.rightMargin: 28
      anchors.verticalCenter: parent.verticalCenter
      width: 25
      height: 24
      color: tile.linked ? C.Color.accent : Qt.alpha(C.Color.foreground, 0.1)
      Label {
        anchors.centerIn: parent
        text: "↑"
        color: tile.linked ? C.Color.background : C.Color.foreground
      }
      MouseArea {
        anchors.fill: parent
        onClicked: board.host.updateEntryInline("omarchy." + tile.keyName, { joinPrevious: !tile.linked })
      }
    }
    Label {
      visible: tile.removable
      anchors.right: parent.right
      width: 28
      height: parent.height
      horizontalAlignment: Text.AlignHCenter
      text: "×"
      MouseArea { anchors.fill: parent; onClicked: board.host.place(tile.keyName, "") }
    }
  }

  Label { text: "Перетащи виджет.  ↑ Общий фон с предыдущим в режиме «Модули»   × Скрыть" }
  RowLayout {
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: 8
    Repeater {
      id: lanes
      model: ["left", "center", "right"]
      delegate: Rectangle {
        radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
        id: lane
        required property int index
        required property string modelData
        property alias list: widgets
        readonly property bool targeted: board.moving !== "" && board.destination === modelData
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.fillHeight: true
        color: Qt.alpha(C.Color.foreground, 0.035)
        border.color: targeted ? C.Color.accent : Qt.alpha(C.Color.foreground, 0.16)
        Label {
          x: 10
          height: 32
          font.bold: true
          text: ["Слева", "Центр", "Справа"][lane.index]
        }
        Timer {
          interval: 45
          repeat: true
          running: lane.targeted && (board.pointerY < 16 || board.pointerY > widgets.height - 16)
          onTriggered: {
            const delta = board.pointerY < 16 ? -8 : 8
            widgets.contentY = Math.max(0, Math.min(widgets.contentHeight - widgets.height, widgets.contentY + delta))
            board.insertion = Math.min(widgets.count, Math.round((board.pointerY + widgets.contentY) / 34))
          }
        }
        ListView {
          id: widgets
          anchors.fill: parent
          anchors.margins: 6
          anchors.topMargin: 32
          clip: true
          spacing: 4
          boundsBehavior: Flickable.StopAtBounds
          model: board.layout[lane.modelData]
          Controls.ScrollBar.vertical: Controls.ScrollBar {}
          delegate: Tile {
            required property var modelData
            required property int index
            canJoin: index > 0
            linked: !!modelData.joinPrevious
            width: widgets.width - 6
            keyName: modelData.id.slice(8)
          }
          Label { anchors.centerIn: parent; visible: !widgets.count; opacity: 0.6; text: "Перетащи сюда" }
        }
        Rectangle {
          radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
          visible: lane.targeted
          color: C.Color.accent
          x: 6
          y: widgets.y + Math.max(0, Math.min(widgets.height - 2, board.insertion * 34 - widgets.contentY - 3))
          width: widgets.width
          height: 2
        }
      }
    }
  }
  Label { visible: board.hiddenKeys.length > 0; text: "Скрытые виджеты" }
  ListView {
    visible: count > 0
    Layout.fillWidth: true
    Layout.preferredHeight: 34
    orientation: ListView.Horizontal
    spacing: 5
    clip: true
    model: board.hiddenKeys
    Controls.ScrollBar.horizontal: Controls.ScrollBar {}
    delegate: Tile {
      required property string modelData
      keyName: modelData
      removable: false
      width: 168
    }
  }
  Rectangle {
    radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
    id: ghost
    parent: board.Window.window?.contentItem ?? null
    visible: board.moving !== "" && board.visible
    z: 50
    width: 170
    height: 30
    color: C.Color.accent
    Label { anchors.centerIn: parent; color: C.Color.background; text: board.host.widgetNames[board.moving] || "" }
  }
}
