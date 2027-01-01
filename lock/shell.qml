import QtQuick
import QtQuick.Controls.Basic as Controls
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland

ShellRoot {
  id: root
  property string wallpaper: ""
  property string failure: ""
  property bool busy: false
  property var submitting: null
  signal clearFields()

  function readWallpaper(view) {
    try {
      return JSON.parse(view.text()).wallpaper || ""
    } catch (error) {
      return ""
    }
  }

  FileView {
    id: defaults
    path: Quickshell.env("OMARCHY_PATH") + "/default/settings.json"
    onLoaded: if (!root.wallpaper) root.wallpaper = root.readWallpaper(defaults)
  }
  FileView {
    id: settings
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy-panel/state.json"
    printErrors: false
    onLoaded: root.wallpaper = root.readWallpaper(settings) || root.wallpaper
  }

  function failed(message) {
    clearFields()
    submitting = null
    failure = message
    busy = false
  }

  PamContext {
    id: auth
    config: "omarchy-lock"
    onPamMessage: {
      if (!responseRequired) return
      if (!root.submitting || responseVisible) {
        abort()
        root.failed("Ошибка авторизации")
        return
      }
      respond(root.submitting.text)
      root.submitting = null
      root.clearFields()
    }
    onError: root.failed("Ошибка PAM")
    onCompleted: result => {
      if (result === PamResult.Success) {
        session.locked = false
        Qt.callLater(() => Qt.quit())
      } else {
        root.failed("Повторите попытку")
      }
    }
  }

  WlSessionLock {
    id: session
    locked: true
    onSecureStateChanged: {
      if (secure && Quickshell.env("NOTIFY_SOCKET"))
        Quickshell.execDetached(["systemd-notify", "--ready"])
    }
    WlSessionLockSurface {
      Rectangle { anchors.fill: parent; color: "#202020" }
      Image {
        id: wallpaper
        anchors.fill: parent
        visible: false
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1280
        source: {
          const path = root.wallpaper.replace(/^~\//, Quickshell.env("HOME") + "/")
          return path.startsWith("/") ? "file://" + path.split("/").map(encodeURIComponent).join("/") : ""
        }
      }
      MultiEffect {
        anchors.fill: parent
        source: wallpaper
        blurEnabled: true
        blurMax: 64
        blur: 1
        brightness: -0.18
        autoPaddingEnabled: false
      }
      Controls.TextField {
        id: password
        anchors.centerIn: parent
        width: Math.min(300, parent.width - 32)
        height: 48
        focus: true
        readOnly: root.busy || !session.secure
        echoMode: TextInput.Password
        passwordMaskDelay: 0
        inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        horizontalAlignment: TextInput.AlignHCenter
        font.pixelSize: 16
        color: "#ebdbb2"
        Text {
          anchors.centerIn: parent
          visible: !password.length
          font.pixelSize: 15
          color: root.failure ? "#fb4934" : "#ebdbb2"
          text: root.busy ? "…" : root.failure || "Пароль"
        }
        cursorVisible: length > 0 && activeFocus
        background: Rectangle {
          color: "#df282828"
          border.color: root.failure ? "#fb4934" : "#fabd2f"
        }
        onTextEdited: root.failure = ""
        Keys.onEscapePressed: clear()
        onAccepted: {
          if (readOnly || !length || auth.active) return
          root.busy = true
          root.submitting = password
          if (!auth.start()) root.failed("Ошибка PAM")
        }
        Connections {
          target: root
          function onClearFields() { password.clear() }
        }
      }
    }
  }
}
