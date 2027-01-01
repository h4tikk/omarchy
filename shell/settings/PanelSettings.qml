import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.Commons as C

ColumnLayout {
  id: editor
  required property var host
  readonly property var config: host.config
  property int tab: 0
  spacing: 12

  component Choice: Controls.Button {
    id: button
    property bool selected: false
    implicitHeight: 38
    leftPadding: 13
    rightPadding: 13
    hoverEnabled: true
    contentItem: Text {
      text: button.text
      font.family: C.Style.font.family
      font.pixelSize: 14
      color: button.selected ? C.Color.background : C.Color.foreground
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
      radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
      color: button.selected ? C.Color.accent : Qt.alpha(C.Color.foreground, button.hovered ? 0.18 : 0.08)
      border.color: button.visualFocus ? C.Color.accent : "transparent"
    }
  }
  component Caption: Text {
    font.family: C.Style.font.family
    font.pixelSize: 14
    color: C.Color.foreground
    elide: Text.ElideMiddle
    textFormat: Text.PlainText
  }
  RowLayout {
    Repeater {
      model: ["Оформление", "Виджеты", "Обои"]
      Choice {
        required property int index
        required property string modelData
        text: modelData
        selected: editor.tab === index
        onClicked: editor.tab = index
      }
    }
  }
  StackLayout {
    Layout.fillWidth: true
    Layout.fillHeight: true
    currentIndex: editor.tab
    ColumnLayout {
      spacing: 12
      Caption { text: "Палитра панели" }
      RowLayout {
        Repeater {
          model: Object.keys(editor.host.themes)
          delegate: Rectangle {
            radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
            id: paletteCard
            required property string modelData
            readonly property var swatch: editor.host.themes[modelData]
            Layout.fillWidth: true
            implicitHeight: 82
            color: swatch.background
            border.width: editor.config.theme === modelData ? 2 : 1
            border.color: editor.config.theme === modelData ? C.Color.accent : Qt.alpha(C.Color.foreground, 0.25)
            Column {
              anchors.centerIn: parent
              spacing: 10
              Rectangle { radius: Math.min(3, C.Style.cornerRadius); anchors.horizontalCenter: parent.horizontalCenter; width: 54; height: 6; color: parent.parent.swatch.accent }
              Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.modelData; color: parent.parent.swatch.foreground; font.family: C.Style.font.family; font.pixelSize: 14 }
            }
            MouseArea { anchors.fill: parent; onClicked: editor.host.save({ theme: paletteCard.modelData }) }
          }
        }
      }
      Caption { text: "Расположение" }
      RowLayout {
        Repeater {
          model: ["top", "bottom", "left", "right"]
          Choice {
            required property int index
            required property string modelData
            text: ["Сверху", "Снизу", "Слева", "Справа"][index]
            selected: editor.config.bar.position === modelData
            onClicked: editor.host.mutateShellConfig(d => { d.bar.position = modelData })
          }
        }
      }
      RowLayout {
        Caption { text: "Размер  " + editor.config.bar.height + " px" }
        PanelSlider {
          Layout.fillWidth: true
          from: 26; to: 56; stepSize: 2
          value: editor.config.bar.height
          onMoved: editor.host.mutateShellConfig(d => { d.bar.height = Math.round(value) })
        }
      }
      RowLayout {
        Caption { text: "Скругление  " + Math.min(Math.floor(editor.config.bar.height / 2), editor.config.bar.radius || 0) + " px" }
        PanelSlider {
          Layout.fillWidth: true
          from: 0; to: Math.floor(editor.config.bar.height / 2); stepSize: 1
          value: editor.config.bar.radius || 0
          onMoved: editor.host.mutateShellConfig(d => { d.bar.radius = Math.round(value) })
        }
      }
      RowLayout {
        Repeater {
          model: ["opaque", "modules", "none"]
          Choice {
            required property int index
            required property string modelData
            text: ["Сплошная", "Модули", "Прозрачная"][index]
            selected: editor.config.bar.background === modelData
            onClicked: editor.host.mutateShellConfig(d => { d.bar.background = modelData })
          }
        }
        Choice { text: "Сбросить панель"; onClicked: editor.host.resetPanel() }
      }
      Item { Layout.fillHeight: true }
    }
    WidgetLayout { host: editor.host }
    ColumnLayout {
      Caption { text: editor.host.expand(editor.config.wallpaperDir); Layout.fillWidth: true; opacity: 0.75 }
      Process {
        running: editor.tab === 2
        command: ["find", editor.host.expand(editor.config.wallpaperDir), "-type", "f", "-iregex", ".*[.]\\(png\\|jpe?g\\|webp\\|avif\\)", "-print0"]
        stdout: StdioCollector {
          onStreamFinished: gallery.model = text.split("\u0000").filter(Boolean).sort()
        }
      }
      GridView {
        id: gallery
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        cellWidth: width / (width > 520 ? 3 : 2)
        cellHeight: cellWidth * 0.62
        Caption { visible: !gallery.count; anchors.centerIn: parent; text: "В каталоге нет изображений" }
        delegate: Item {
          id: tile
          required property string modelData
          width: gallery.cellWidth
          height: gallery.cellHeight
          ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 6
            radius: Math.max(0, C.Style.cornerRadius - 4)
            color: "transparent"
            Image {
              id: thumbnail
              anchors.fill: parent
              source: editor.host.fileUrl(tile.modelData)
              sourceSize: Qt.size(400, 250)
              asynchronous: true
              fillMode: Image.PreserveAspectCrop
              clip: true
              TapHandler { onTapped: if (thumbnail.status === Image.Ready) editor.host.save({ wallpaper: tile.modelData }) }
            }
          }
          Rectangle {
            radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
            anchors.fill: parent
            anchors.margins: 2
            color: "transparent"
            border.width: tile.modelData === editor.host.wallpaper ? 2 : 0
            border.color: C.Color.accent
          }
        }
      }
      Choice { text: "Отключить фон"; onClicked: editor.host.save({ wallpaper: "" }) }
    }
  }
}
