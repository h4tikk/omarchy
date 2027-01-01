import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Networking
import qs.Commons as C
import qs.Ui
import "plugins/bar"
import "plugins/bar/widgets"
import "Config.js" as Config

ShellRoot {
  id: root
  readonly property string home: Quickshell.env("HOME")
  readonly property string data: Quickshell.env("OMARCHY_PATH") + "/default/"
  readonly property string configPath: Quickshell.env("PANEL_SETTINGS") || data + "settings.json"
  property string distroIcon: "◈"
  FontLoader { id: symbols; source: root.data + "symbols.ttf" }
  FileView {
    path: "/etc/os-release"
    onLoaded: root.distroIcon = Config.distroIcon(text())
    onLoadFailed: if (path === "/etc/os-release") path = "/usr/lib/os-release"
  }
  property var defaults: null
  property var themes: null
  property var saved: null
  readonly property bool ready: !!config
  readonly property var config: defaults && themes && saved ? Object.assign({}, defaults, saved) : null
  readonly property var palette: ready ? themes[config.theme] || themes.Ink : null
  readonly property bool sessionLocked: false
  readonly property var appLibrary: null
  property string page: ""
  property string displayedPage: ""
  onPageChanged: if (page) displayedPage = page
  property var target: null
  property var history: []
  property string toast: ""
  property string osd: ""
  property var workspaces: []
  property string keyboard: ""
  readonly property int textSize: config?.bar.textSize ?? 14
  readonly property int iconSize: config?.bar.iconSize ?? 15
  readonly property bool umbriel: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase().split(":").includes("umbriel")
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var mic: Pipewire.defaultAudioSource
  readonly property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
  readonly property string track: Config.nowPlaying(player)
  readonly property var battery: UPower.displayDevice
  readonly property var links: Networking.devices.values.filter(d => d.connected && d.name !== "lo")
  readonly property var ethernet: links.find(d => d.type === DeviceType.Wired && !/^(lo|docker|br-|veth|tun|tap|wg|xray)/.test(d.name))
  readonly property var wifi: links.find(d => d.type === DeviceType.Wifi)
  readonly property var accessPoint: wifi?.networks.values.find(n => n.connected) ?? null
  readonly property real strength: accessPoint?.signalStrength || 0
  readonly property string networkLabel: ethernet ? "Ethernet · " + ethernet.name
    : wifi ? (accessPoint?.name || "Wi-Fi") + (strength > 0 ? " · " + Math.round(strength * 100) + "%" : "")
    : "Нет подключения"
  readonly property string networkIcon: ethernet ? "󰈀" : wifi ? Config.wifiIcon(strength) : "󰈂"
  readonly property string wallpaper: ready ? expand(config.wallpaper) : ""
  function expand(path) { return path.startsWith("~/") ? home + path.slice(1) : path }
  function fileUrl(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/") }

  FileView {
    path: root.configPath
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      const value = JSON.parse(text())
      value.bar = Config.normalize(value)
      root.defaults = value
    }
  }
  FileView {
    path: root.data + "themes.json"
    onLoaded: root.themes = JSON.parse(text())
  }
  FileView {
    id: state
    path: (Quickshell.env("XDG_STATE_HOME") || root.home + "/.local/state") + "/omarchy-panel/state.json"
    printErrors: false
    atomicWrites: true
    onLoaded: {
      try { root.saved = JSON.parse(text()) || {} }
      catch (err) { console.warn(err); root.saved = {} }
    }
    onLoadFailed: root.saved = {}
    onSaveFailed: root.message("Не удалось сохранить настройки")
  }
  function save(changes) {
    saved = Object.assign({}, saved, changes)
    state.setText(JSON.stringify(saved, null, 2))
  }
  readonly property var widgetNames: ({
    launcher: "Приложения", workspaces: "Рабочие столы", "active-window": "Активное окно",
    clock: "Часы", media: "Плеер", cava: "CAVA", tray: "Трей", keyboard: "Раскладка", audio: "Звук",
    network: "Сеть", battery: "Батарея", notifications: "Уведомления", control: "Управление", power: "Питание"
  })
  function sectionFor(key) {
    return Object.keys(config.bar.layout).find(section =>
      config.bar.layout[section].some(entry => entry.id === "omarchy." + key)) || ""
  }
  function place(key, section, index) {
    mutateShellConfig(draft => Config.place(draft.bar.layout, "omarchy." + key, section, index))
  }
  function resetPanel() {
    const next = Object.assign({}, saved)
    delete next.bar
    delete next.theme
    saved = next
    state.setText(JSON.stringify(next, null, 2))
  }
  function mutateShellConfig(edit) {
    const draft = { bar: JSON.parse(JSON.stringify(config.bar)) }
    edit(draft)
    save(draft)
  }
  function updateEntryInline(id, changes) {
    mutateShellConfig(draft => {
      for (const section of Object.values(draft.bar.layout))
        for (const entry of section) if (entry.id === id) Object.assign(entry, changes)
    })
  }
  function applyTheme() {
    if (!ready) return
    C.Color.background = palette.background
    C.Color.foreground = palette.foreground
    C.Color.accent = palette.accent
    C.Color.loadShell("[bar]\nsize-horizontal = " + config.bar.height + "\nsize-vertical = " + config.bar.height)
    C.Style.panelMotion = Math.max(0, Math.min(280, config.bar.motion ?? 200))
    C.Style.cornerRadius = Math.max(0, Math.min(Math.floor(config.bar.height / 2), config.bar.radius || 0))
  }
  onConfigChanged: Qt.callLater(applyTheme)
  property real popupCenter: 0
  function show(name, screen, button) {
    if (!["launcher", "audio", "network", "control", "notifications", "power", "clock", "settings"].includes(name)) return
    target = screen || ToplevelManager.activeToplevel?.screens[0] || Quickshell.screens[0]
    const key = name === "settings" ? "control" : name
    const bar = panelLoader.item
    const slot = bar?.moduleSlots.find(s => s?.moduleName === "omarchy." + key
      && s.activeItem?.visible && bar.slotScreenName(s) === target.name)
    const source = button || slot?.activeItem
    const vertical = bar?.vertical
    const point = source?.mapToItem(null, source.width / 2, source.height / 2)
    popupCenter = point ? (vertical ? point.y : point.x) : (vertical ? target.height : target.width) / 2
    page = page === name ? "" : name
  }
  function message(value) { osd = value; hideOsd.restart() }
  Timer { id: hideOsd; interval: 1700; onTriggered: root.osd = "" }
  Timer { id: hideToast; interval: 4800; onTriggered: root.toast = "" }
  function notify(n) {
    const line = [n.appName, n.summary, n.body].filter(Boolean).join("  ·  ").slice(0, 512)
    history = [line, ...history].slice(0, 50)
    if (!config.quiet) { toast = line; hideToast.restart() }
  }
  LazyLoader {
    active: root.ready && root.config.notifications
    component: Alerts { host: root }
  }
  IpcHandler {
    target: "panel"
    function toggle(name: string): void { root.show(name) }
    function close(): void { root.page = "" }
    function osd(text: string): void { root.message(text) }
  }
  Process {
    running: root.umbriel
    command: ["umbriel", "subscribe", "workspaces,keyboard_layout"]
    stdout: SplitParser {
      onRead: line => {
        const event = JSON.parse(line)
        if (event.event === "workspaces") root.workspaces = event.data
        if (event.event === "keyboard_layout")
          root.keyboard = event.data.names[event.data.current_index].slice(0, 2).toUpperCase()
      }
    }
  }
  SystemClock { id: clock; precision: root.config?.bar.seconds ? SystemClock.Seconds : SystemClock.Minutes }
  PwObjectTracker { objects: [root.sink, root.mic].filter(Boolean) }
  Connections {
    target: root.sink?.audio ?? null
    function onVolumeChanged() { root.message(root.volumeLabel) }
    function onMutedChanged() { root.message(root.volumeLabel) }
  }
  readonly property string volumeLabel: sink?.audio?.muted ? "Mute" : "♪ " + Math.round((sink?.audio?.volume || 0) * 100) + "%"
  property var levels: []
  Process {
    running: root.ready && !!root.sectionFor("cava")
    command: ["cava", "-p", root.data + "cava.conf"]
    stdout: SplitParser {
      onRead: line => {
        const values = line.split(";").slice(0, 16).map(Number)
        if (values.length === 16 && values.every(Number.isFinite) && values.some((v, i) => v !== root.levels[i]))
          root.levels = values
      }
    }
    onExited: root.levels = []
  }
  Component { id: spectrumWidget; Spectrum { host: root } }
  Component { id: titleWidget; ActiveWindow {} }
  Component { id: trayWidget; Tray {} }
  Component { id: workspaceWidget; Workspaces { host: root } }
  Component {
    id: statusWidget
    BarWidget {
      id: item
      readonly property string key: moduleName.slice(8)
      readonly property string label: {
        switch (key) {
        case "launcher": return root.distroIcon
        case "clock": return Qt.formatDateTime(clock.date, vertical ? "HH\nmm" : (root.config.bar.date ? "dd.MM  " : "") + (root.config.bar.seconds ? "HH:mm:ss" : "HH:mm"))
        case "keyboard": return root.keyboard
        case "media": return root.player ? (root.player.isPlaying ? "\uf04c" : "\uf04b") : ""
        case "audio": return !root.sink || root.sink.audio?.muted ? "\uf026" : "\uf028"
        case "battery": return root.battery?.isLaptopBattery ? String.fromCharCode(0xf244 - Math.round(root.battery.percentage * 4)) : ""
        case "network": return root.networkIcon
        case "notifications": return root.config.notifications ? (root.history.length ? "\uf0f3" : "\uf0a2") : ""
        case "control": return "\uf1de"
        case "power": return "\uf011"
        default: return ""
        }
      }
      visible: label !== ""
      readonly property bool tooltipHovered: visible && mouse.containsMouse && !root.page
      readonly property string hint: {
        switch (key) {
        case "keyboard": return root.widgetNames[key] + " · " + root.keyboard
        case "audio": return root.sink ? root.volumeLabel : "Нет устройства вывода"
        case "network": return root.networkLabel
        case "clock": return Qt.formatDate(clock.date, "dddd, d MMMM")
        case "battery": return Math.round((root.battery?.percentage || 0) * 100) + "%"
        case "media": return root.track
        case "notifications": return root.widgetNames[key] + " · " + root.history.length
        default: return root.widgetNames[key]
        }
      }
      Accessible.name: hint
      onHintChanged: if (tooltipHovered) bar?.showTooltip(item, hint)
      readonly property bool mediaText: key === "media" && !vertical && root.config.bar.mediaText !== false && root.track !== ""
      implicitWidth: visible ? (vertical ? barSize : key === "clock" ? text.implicitWidth + 16 : mediaText ? 38 + song.width : 30) : 0
      implicitHeight: visible ? (vertical && key !== "clock" ? 30 : barSize) : 0
      Text {
        id: text
        anchors.verticalCenter: parent.verticalCenter
        x: item.mediaText ? 10 : Math.round((parent.width - width) / 2)
        color: !item.bar?.transparent && (mouse.containsMouse || item.key === "launcher")
          ? C.Color.accent : (item.bar?.barForeground ?? C.Color.foreground)
        font.pixelSize: item.key === "keyboard" ? root.textSize : item.key === "clock" ? (item.vertical ? 11 : root.textSize) : item.key === "launcher" ? root.iconSize + 3 : root.iconSize
        font.family: item.key === "clock" || item.key === "keyboard" ? C.Style.font.family : symbols.name
        horizontalAlignment: Text.AlignHCenter
        text: item.label
        textFormat: Text.PlainText
      }
      Text {
        id: song
        visible: item.mediaText
        x: 28
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 270, Math.max(0, (item.QsWindow.window?.screen?.width || 1280) / 2 - 350))
        font.family: C.Style.font.family
        font.pixelSize: root.textSize - 1
        color: item.bar?.barForeground ?? C.Color.foreground
        text: root.track
        textFormat: Text.PlainText
        elide: Text.ElideRight
      }
      MouseArea {
        id: mouse
        acceptedButtons: item.key === "media" ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
        anchors.fill: parent
        hoverEnabled: true
        onEntered: item.bar?.showTooltip(item, item.hint)
        onExited: item.bar?.hideTooltip(item)
        onClicked: event => {
          item.bar?.hideTooltip(item)
          if (item.key === "keyboard") Quickshell.execDetached(["umbriel", "msg", "keyboard-layout-next"])
          else if (item.key === "media" && event.button === Qt.RightButton) root.show("control", item.QsWindow.window.screen, item)
          else if (item.key === "media") { if (root.player?.canTogglePlaying) root.player.togglePlaying() }
          else root.show(item.key === "battery" ? "control" : item.key, item.QsWindow.window.screen, item)
        }
        onWheel: wheel => {
          if (item.key !== "audio" || !root.sink?.audio) { wheel.accepted = false; return }
          root.sink.audio.volume = Math.max(0, Math.min(1, root.sink.audio.volume + Math.sign(wheel.angleDelta.y) * 0.05))
        }
      }
    }
  }
  LazyLoader {
    active: root.ready
    id: panelLoader
    component: Bar {
      shell: root
      barConfig: root.config.bar
      barWidgetRegistry: QtObject {
        readonly property var widgets: {
          const result = {}
          for (const key of Object.keys(root.widgetNames))
            result["omarchy." + key] = { component: statusWidget }
          result["omarchy.cava"] = { component: spectrumWidget }
          result["omarchy.active-window"] = { component: titleWidget }
          result["omarchy.tray"] = { component: trayWidget }
          result["omarchy.workspaces"] = { component: workspaceWidget }
          return result
        }
        function metadataFor(id) { return widgets[id] ? { firstParty: true } : null }
      }
    }
  }
  Variants {
    model: root.wallpaper ? Quickshell.screens : []
    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Background
      WlrLayershell.namespace: "omarchy-wallpaper"
      color: "transparent"
      Image {
        anchors.fill: parent
        source: root.fileUrl(root.wallpaper)
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
      }
    }
  }
  LazyLoader {
    active: root.ready && root.displayedPage !== ""
    component: Dashboard { host: root }
  }
  LazyLoader {
    active: root.osd !== "" || root.toast !== ""
    component: PanelWindow {
      anchors.bottom: true
      margins.bottom: 56
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      implicitWidth: Math.min(480, info.implicitWidth + 42)
      implicitHeight: info.height + 28
      color: "transparent"
      Rectangle { anchors.fill: parent; radius: C.Style.cornerRadius; color: C.Color.background; border.color: C.Color.accent }
      Text {
        id: info
        font.family: C.Style.font.family
        font.pixelSize: 14
        anchors.centerIn: parent
        width: Math.min(438, implicitWidth)
        text: root.osd || root.toast
        textFormat: Text.PlainText
        color: C.Color.foreground
        wrapMode: Text.Wrap
        maximumLineCount: 4
        elide: Text.ElideRight
      }
    }
  }
}
