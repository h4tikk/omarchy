import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

ShellRoot {
  id: root
  readonly property bool preview: !Greetd.available
  readonly property var command: JSON.parse(Quickshell.env("PANEL_SESSION") || "[]")
  property var palette: ({ background: "#161923", foreground: "#e6e9f4", accent: "#b6a2ff" })
  property bool responding: false
  property bool echo: false
  property bool busy: false
  property string prompt: ""
  property string problem: ""

  FileView {
    path: Quickshell.env("OMARCHY_PATH") + "/default/themes.json"
    onLoaded: root.palette = JSON.parse(text())[Quickshell.env("PANEL_THEME") || "Ink"] || root.palette
  }
  SystemClock { id: clock; precision: SystemClock.Minutes }

  function reset(error) {
    input.clear()
    responding = false
    echo = false
    prompt = ""
    busy = false
    problem = error
    if (Greetd.state === GreetdState.Authenticating) Greetd.cancelSession()
    input.forceActiveFocus()
  }
  function submit() {
    if (busy || preview || !command.length) return
    problem = ""
    if (responding) {
      busy = true
      Greetd.respond(input.text)
      input.clear()
    } else if (input.text.trim()) {
      busy = true
      Greetd.createSession(input.text.trim())
      input.clear()
    }
  }
  Connections {
    target: Greetd
    function onAuthMessage(message, error, responseRequired, echoResponse) {
      if (error) root.problem = message
      if (!responseRequired) return
      root.responding = true
      root.echo = echoResponse
      root.prompt = message
      input.clear()
      root.busy = false
      input.forceActiveFocus()
    }
    function onAuthFailure(message) { root.reset("Не удалось войти. Повторите попытку.") }
    function onError(error) { root.reset("Ошибка службы входа") }
    function onReadyToLaunch() { Greetd.launch(root.command) }
  }
  FloatingWindow {
    id: view
    visible: true
    implicitWidth: 1000
    implicitHeight: 640
    color: root.palette.background
    Image {
      anchors.fill: parent
      fillMode: Image.PreserveAspectCrop
      source: Quickshell.env("PANEL_GREETER_IMAGE") || ""
      sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
    }
    Rectangle {
      anchors.fill: parent
      gradient: Gradient {
        GradientStop { position: 0; color: Qt.alpha(root.palette.accent, 0.22) }
        GradientStop { position: 1; color: Qt.alpha(root.palette.background, 0.74) }
      }
    }
    Rectangle {
      anchors.centerIn: parent
      width: Math.min(396, parent.width - 32)
      height: content.implicitHeight + 64
      radius: 22
      color: root.palette.background
      border.color: Qt.alpha(root.palette.foreground, 0.16)
      ColumnLayout {
        id: content
        anchors.centerIn: parent
        width: parent.width - 64
        spacing: 16
        Text {
          Layout.alignment: Qt.AlignHCenter
          text: Qt.formatDateTime(clock.date, "HH:mm")
          font.pixelSize: 56
          font.weight: Font.DemiBold
          color: root.palette.foreground
        }
        Text {
          Layout.alignment: Qt.AlignHCenter
          text: Qt.formatDateTime(clock.date, "dddd, d MMMM")
          color: root.palette.accent
          font.pixelSize: 16
        }
        Text {
          Layout.fillWidth: true
          Layout.topMargin: 12
          text: root.responding ? root.prompt : "Имя пользователя"
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          color: root.palette.foreground
        }
        Controls.TextField {
          id: input
          Layout.fillWidth: true
          implicitHeight: 46
          font.pixelSize: 17
          leftPadding: 14
          color: root.palette.foreground
          echoMode: root.responding && !root.echo ? TextInput.Password : TextInput.Normal
          inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
          readOnly: root.busy || root.preview
          background: Rectangle { radius: 10; color: Qt.alpha(root.palette.foreground, 0.08); border.color: root.palette.accent }
          Component.onCompleted: forceActiveFocus()
          onAccepted: root.submit()
        }
        Controls.Button {
          Layout.fillWidth: true
          implicitHeight: 46
          enabled: !root.busy && !root.preview && root.command.length > 0
          background: Rectangle { radius: 10; color: root.palette.accent }
          contentItem: Text {
            text: root.busy ? "Подождите…" : root.responding ? "Войти" : "Продолжить"
            color: root.palette.background
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.bold: true
          }
          onClicked: root.submit()
        }
        Text {
          Layout.fillWidth: true
          text: root.preview ? "Предпросмотр · вход отключён" : root.problem || (root.responding ? "Esc — сменить пользователя" : "")
          visible: text.length > 0
          textFormat: Text.PlainText
          wrapMode: Text.Wrap
          color: root.palette.foreground
          horizontalAlignment: Text.AlignHCenter
        }
      }
    }
    Shortcut {
      sequence: "Escape"
      enabled: !root.preview && Greetd.state === GreetdState.Authenticating
      onActivated: root.reset("")
    }
  }
}
