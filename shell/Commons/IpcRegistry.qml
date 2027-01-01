pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property var handlers: []

  readonly property var builtins: functionNames(bareHandler)

  IpcHandler {
    id: bareHandler
    enabled: false
  }

  function functionNames(object) {
    var names = []
    for (var key in object) {
      if (typeof object[key] === "function") names.push(key)
    }
    return names
  }

  property int revision: 0

  function touch() {
    revision++
  }

  function register(handler) {
    if (handlers.indexOf(handler) === -1) handlers.push(handler)
    touch()
  }

  function unregister(handler) {
    var index = handlers.indexOf(handler)
    if (index !== -1) handlers.splice(index, 1)
    touch()
  }

  function leads(handler, revision) {
    if (!handler.target || handlers.indexOf(handler) === -1) return false
    for (var i = 0; i < handlers.length; i++) {
      var other = handlers[i]
      if (other && other.target === handler.target) return other === handler
    }
    return false
  }

  function handlerFor(target) {
    for (var i = 0; i < handlers.length; i++) {
      var handler = handlers[i]
      if (handler && handler.enabled && handler.target === target) return handler
    }
    return null
  }

  function declaredFunctions(handler) {
    return functionNames(handler).filter(function(name) {
      return builtins.indexOf(name) === -1 && !/Changed$/.test(name)
    })
  }

  function call(target, method, args) {
    var handler = handlerFor(target)
    if (!handler) return { ran: false }
    if (declaredFunctions(handler).indexOf(method) === -1) return { ran: false }
    if (handler[method].length !== args.length) return { ran: false }

    var result
    try {
      result = handler[method].apply(handler, args)
    } catch (error) {
      console.warn("ipc " + target + " " + method + " failed: " + error)
      return { ran: true, output: "" }
    }
    return { ran: true, output: result === undefined || result === null ? "" : String(result) }
  }
}
