import QtQuick
import Quickshell.Services.Notifications

NotificationServer {
  id: server
  required property var host
  bodySupported: true
  onNotification: n => {
    host.notify(n)
    n.tracked = true
    if (n.expireTimeout !== 0)
      expiry.createObject(server, { notice: n, interval: n.expireTimeout > 0 ? n.expireTimeout : 5000 })
  }
  property Component expiry: Component {
    Timer {
      required property var notice
      running: true
      onTriggered: { if (notice?.tracked) notice.expire(); destroy() }
    }
  }
}
