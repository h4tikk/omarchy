import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs.Commons as C
import "settings"

PanelWindow {
  id: win
  required property var host
  screen: host.target
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: host.page ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  WlrLayershell.namespace: "omarchy-dashboard"
  color: "transparent"
  readonly property string page: host.displayedPage
  property real reveal: 0
  function transition() {
    const opening = host.page !== ""
    slide.stop()
    slide.to = opening ? 1 : 0
    slide.duration = C.Style.panelDuration(opening)
    if (!slide.duration || reveal === slide.to) {
      reveal = slide.to
      finish()
    } else slide.start()
  }
  function finish() {
    if (!host.page && reveal === 0) host.displayedPage = ""
  }
  Component.onCompleted: transition()
  Connections {
    target: win.host
    function onPageChanged() { win.transition() }
  }
  NumberAnimation {
    id: slide
    target: win
    property: "reveal"
    easing.type: Easing.Bezier
    easing.bezierCurve: C.Style.easeOut
    onFinished: win.finish()
  }
  property string pending: ""
  readonly property var titles: ({audio:"Звук", network:"Сеть", launcher:"Приложения", control:"Управление", power:"Питание", notifications:"Уведомления", clock:"Календарь", settings:"Панель и обои"})
  onPageChanged: pending = ""
  function closePanel() { host.page = "" }
  Shortcut { sequence: "Escape"; onActivated: win.closePanel() }
  MouseArea { anchors.fill: parent; onClicked: win.closePanel() }
  Component { id: appsPage; Launcher { host: win.host } }
  Component { id: appearance; PanelSettings { host: win.host } }
  component Label: Text {
    color: C.Color.foreground
    font.family: C.Style.font.family
    font.pixelSize: 14
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
  }
  component Action: Controls.Button {
    id: action
    property bool selected: false
    implicitHeight: 40
    leftPadding: 14
    rightPadding: 14
    hoverEnabled: true
    contentItem: Label {
      text: action.text
      horizontalAlignment: Text.AlignHCenter
      color: action.selected || action.hovered ? C.Color.background : C.Color.foreground
    }
    background: Rectangle {
      radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
      color: action.selected || action.hovered ? C.Color.accent : Qt.alpha(C.Color.foreground, 0.09)
      border.color: action.visualFocus ? C.Color.accent : "transparent"
    }
  }
  Item {
    anchors.fill: parent
    anchors.topMargin: card.edge === "top" ? host.config.bar.height : 0
    anchors.bottomMargin: card.edge === "bottom" ? host.config.bar.height : 0
    anchors.leftMargin: card.edge === "left" ? host.config.bar.height : 0
    anchors.rightMargin: card.edge === "right" ? host.config.bar.height : 0
    clip: true
    Rectangle {
      radius: Math.min(C.Style.cornerRadius, width / 2, height / 2)
      id: card
      enabled: !!win.host.page
      readonly property point offset: C.Style.edgeOffset(edge, (vertical ? width : height) + 6, win.reveal)
      transform: Translate { x: card.offset.x; y: card.offset.y }
      readonly property string edge: host.config.bar.position || "top"
      readonly property bool vertical: edge === "left" || edge === "right"
      readonly property int inset: host.config.bar.height + 6
      function aligned(length, size) {
        return Math.round(Math.max(6, Math.min(host.popupCenter - size / 2, length - size - 6)))
      }
      width: Math.min(win.width - (vertical ? inset : 6) - 6, win.page === "settings" ? 800 : 500)
      readonly property int preferredHeight: {
        switch (win.page) {
        case "settings": return 620
        case "audio":
        case "network":
        case "control": return Math.min(540, Math.ceil(body.item?.contentHeight || 0) + 108)
        case "power": return Quickshell.env("XDG_SESSION_ID") ? 300 : 252
        case "clock": return 410
        default: return 540
        }
      }
      height: Math.min(win.height - (vertical ? 6 : inset) - 6, preferredHeight)
      x: vertical ? (edge === "left" ? 6 : parent.width - width - 6) : aligned(win.width, width)
      y: vertical ? aligned(win.height, height) : (edge === "top" ? 6 : parent.height - height - 6)
      color: C.Color.background
      border.color: Qt.alpha(C.Color.foreground, 0.15)
      MouseArea { anchors.fill: parent }
      ColumnLayout {
        anchors.fill: parent
        anchors.margins: 22
        spacing: 15
        RowLayout {
          Label { text: win.titles[win.page] || ""; font.family: C.Style.font.family; font.pixelSize: 18; font.bold: true; Layout.fillWidth: true }
          Action { text: "×"; onClicked: win.closePanel() }
        }
        Loader {
          id: body
          Layout.fillHeight: true
          Layout.fillWidth: true
          sourceComponent: {
            switch (win.page) {
            case "audio": return audioPage
            case "network": return networkPage
            case "launcher": return appsPage
            case "power": return power
            case "clock": return calendar
            case "settings": return appearance
            case "notifications": return notifications
            default: return control
            }
          }
        }
      }
    }
  }

  Component {
    id: audioPage
    Flickable {
      clip: true
      contentHeight: rows.implicitHeight
      ColumnLayout {
        id: rows
        width: parent.width
        spacing: 12
        Label { text: host.sink?.audio ? "Вывод" : "Нет устройства вывода"; Layout.fillWidth: true }
        RowLayout {
          visible: !!host.sink?.audio
          Action { text: host.volumeLabel; onClicked: host.sink.audio.muted = !host.sink.audio.muted }
          PanelSlider {
            Layout.fillWidth: true
            value: host.sink?.audio?.volume || 0
            onMoved: host.sink.audio.volume = value
          }
        }
        Repeater {
          model: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink)
          Action {
            required property var modelData
            Layout.fillWidth: true
            text: modelData.description || modelData.name
            selected: host.sink === modelData
            onClicked: Pipewire.preferredDefaultAudioSink = modelData
          }
        }
        Label { text: "Микрофон"; visible: !!host.mic?.audio }
        RowLayout {
          visible: !!host.mic?.audio
          Action {
            text: host.mic?.audio?.muted ? "Выкл." : Math.round((host.mic?.audio?.volume || 0) * 100) + "%"
            onClicked: host.mic.audio.muted = !host.mic.audio.muted
          }
          PanelSlider {
            Layout.fillWidth: true
            value: host.mic?.audio?.volume || 0
            onMoved: host.mic.audio.volume = value
          }
        }
      }
    }
  }
  Component {
    id: networkPage
    Flickable {
      clip: true
      contentHeight: rows.implicitHeight
      ColumnLayout {
        id: rows
        width: parent.width
        spacing: 12
        Label { text: host.networkLabel; Layout.fillWidth: true }
        RowLayout {
          Action { text: "Wi-Fi"; selected: Networking.wifiEnabled; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
          Action {
            visible: !!Bluetooth.defaultAdapter
            text: "Bluetooth"
            selected: !!Bluetooth.defaultAdapter?.enabled
            onClicked: Bluetooth.defaultAdapter.enabled = !Bluetooth.defaultAdapter.enabled
          }
        }
        Repeater {
          model: Bluetooth.devices.values.filter(d => d.paired)
          Action {
            required property var modelData
            text: modelData.name
            selected: modelData.connected
            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
          }
        }
        Repeater {
          model: Networking.devices.values.reduce((out, d) => out.concat(d.networks.values.filter(n => n.known && n.name && d.name.startsWith("wl"))), [])
          Action {
            required property var modelData
            Layout.fillWidth: true
            text: modelData.name
            selected: modelData.connected
            onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
          }
        }
        Process {
          id: profiles
          property var vpn: []
          running: true
          command: ["nmcli", "-t", "-f", "UUID,TYPE,DEVICE,NAME", "connection", "show"]
          stdout: StdioCollector {
            onStreamFinished: profiles.vpn = text.trim().split("\n").map(line => line.split(":")).filter(row => ["vpn", "wireguard"].includes(row[1]))
          }
        }
        Process {
          id: switchVpn
          onExited: code => {
            if (code !== 0) host.message("Не удалось переключить VPN")
            profiles.running = true
          }
        }
        Repeater {
          model: profiles.vpn
          Action {
            required property var modelData
            text: "VPN · " + modelData.slice(3).join(":")
            selected: !!modelData[2]
            enabled: !switchVpn.running
            onClicked: {
              switchVpn.command = ["nmcli", "connection", selected ? "down" : "up", "uuid", modelData[0]]
              switchVpn.running = true
            }
          }
        }
      }
    }
  }
  Component {
    id: control
    Flickable {
      clip: true
      contentHeight: controls.implicitHeight
      ColumnLayout {
        id: controls
        width: parent.width
        spacing: 12
        RowLayout {
          Action { text: "Панель и обои"; onClicked: host.page = "settings" }
          Action { text: "Календарь"; onClicked: host.page = "clock" }
          Action { text: "Питание"; onClicked: host.page = "power" }
        }
        RowLayout {
          Action { text: "Звук"; onClicked: host.page = "audio" }
          Action { text: "Сеть"; onClicked: host.page = "network" }
        }
        ColumnLayout {
          visible: !!host.player
          Layout.fillWidth: true
          spacing: 6
          Label {
            Layout.fillWidth: true
            text: host.track
            font.bold: true
            elide: Text.ElideNone
            wrapMode: Text.Wrap
          }
          Label {
            Layout.fillWidth: true
            text: [host.player?.trackAlbum, host.player?.identity].filter(Boolean).join(" · ")
            visible: text !== ""
            opacity: 0.7
          }
          RowLayout {
            Action {
              text: "Назад"
              enabled: !!host.player?.canGoPrevious
              opacity: enabled ? 1 : 0.45
              onClicked: host.player?.previous()
            }
            Action {
              Layout.fillWidth: true
              text: host.player?.isPlaying ? "Пауза" : "Воспроизвести"
              enabled: !!host.player?.canTogglePlaying
              onClicked: host.player?.togglePlaying()
            }
            Action {
              text: "Далее"
              enabled: !!host.player?.canGoNext
              opacity: enabled ? 1 : 0.45
              onClicked: host.player?.next()
            }
          }
        }
        RowLayout {
          visible: light.value >= 0
          Label { text: "Яркость" }
          PanelSlider {
            Layout.fillWidth: true
            value: light.value / 100
            onPressedChanged: if (!pressed && light.value >= 0) {
              const percent = Math.max(1, Math.round(value * 100)) + "%"
              changeLight.command = ["brightnessctl", "-c", "backlight", "set", percent]
              changeLight.running = true
            }
          }
        }
        Process {
          id: light
          property int value: -1
          command: ["brightnessctl", "-c", "backlight", "-m"]
          running: true
          stdout: StdioCollector {
            onStreamFinished: {
              const level = parseInt(text.split(",")[3])
              if (Number.isFinite(level)) light.value = level
            }
          }
        }
        Process {
          id: changeLight
          onExited: code => {
            host.message(code === 0 ? "Яркость  " + command[4] : "Не удалось изменить яркость")
            light.running = true
          }
        }
        Label { id: stats; Layout.fillWidth: true; text: "Система"; wrapMode: Text.Wrap }
        Process {
          id: resources
          running: true
          command: ["bash", "-c", "read -r _ u n s i rest </proc/stat; sleep 0.3; read -r _ a b c d rest </proc/stat; cpu=$((a+b+c-u-n-s)); echo CPU $((100*cpu/(cpu+d-i+1)))%; free -h | awk 'NR==2 {print \"RAM \" $3 \" / \" $2}'; if command -v nvidia-smi >/dev/null; then nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader | sed 's/^/GPU /'; fi"]
          stdout: StdioCollector { onStreamFinished: stats.text = text.trim().split("\n").join("    ·    ") }
        }
        Action { text: "Обновить показатели"; onClicked: resources.running = true }
      }
    }
  }
  Component {
    id: notifications
    ColumnLayout {
      RowLayout {
        Action { text: "Не беспокоить"; selected: !!host.config.quiet; onClicked: host.save({ quiet: !selected }) }
        Action { text: "Очистить"; onClicked: { host.history = []; host.toast = "" } }
      }
      ListView {
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 14
        model: host.history
        Label { visible: !parent.count; anchors.centerIn: parent; text: "Нет уведомлений" }
        delegate: Label { required property string modelData; width: ListView.view.width; text: modelData; wrapMode: Text.Wrap }
      }
    }
  }
  Component {
    id: calendar
    ColumnLayout {
      Label { text: Qt.formatDate(new Date(), "MMMM yyyy"); color: C.Color.accent; font.family: C.Style.font.family; font.pixelSize: 18 }
      Controls.DayOfWeekRow {
        Layout.fillWidth: true
        delegate: Label { required property var model; text: model.shortName; horizontalAlignment: Text.AlignHCenter }
      }
      Controls.MonthGrid {
        Layout.fillHeight: true
        Layout.fillWidth: true
        delegate: Label {
          required property var model
          text: model.day
          horizontalAlignment: Text.AlignHCenter
          color: model.today ? C.Color.accent : C.Color.foreground
          opacity: model.month === new Date().getMonth() ? 1 : 0.3
          font.bold: model.today
        }
      }
      Label { id: weather; visible: !!text; Layout.fillWidth: true }
      Process {
        running: !!host.config.weatherLocation
        command: ["curl", "-fsS", "--max-time", "6", "https://wttr.in/" + encodeURIComponent(host.config.weatherLocation) + "?format=3"]
        stdout: StdioCollector { onStreamFinished: weather.text = text.trim() || "Погода недоступна" }
      }
    }
  }
  Component {
    id: power
    ColumnLayout {
      spacing: 8
      Repeater {
        model: ["Сон", "Перезагрузка", "Выключение", "Выйти из сеанса"]
        Action {
          required property int index
          required property string modelData
          Layout.fillWidth: true
          text: win.pending === modelData ? "Подтвердить · " + modelData : modelData
          selected: win.pending === modelData
          visible: index !== 3 || !!Quickshell.env("XDG_SESSION_ID")
          onClicked: {
            if (win.pending !== modelData) { win.pending = modelData; return }
            Quickshell.execDetached(index === 3 ? ["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID")] : ["systemctl", ["suspend", "reboot", "poweroff"][index]])
            win.closePanel()
          }
        }
      }
    }
  }
}
