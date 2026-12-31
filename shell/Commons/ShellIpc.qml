import QtQuick
import Quickshell.Io

IpcHandler {
  id: handler

  enabled: IpcRegistry.leads(handler, IpcRegistry.revision)

  onTargetChanged: IpcRegistry.touch()
  Component.onCompleted: IpcRegistry.register(handler)
  Component.onDestruction: IpcRegistry.unregister(handler)
}
