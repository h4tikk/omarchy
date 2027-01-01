pragma Singleton
import QtQuick
import qs.Commons as Commons
import "ShadowGeometry.js" as Geometry

QtObject {
  function surfaceSpec(section) {
    var spec = Geometry.spec(Commons.Color.shellValues, section)
    var raw = Commons.Color.shellValues[section + ".shadow-color"] || "#000000"

    var token = Border.resolveValueRef(raw)
    var resolved = token === "muted" ? Commons.Color.muted : Border.cssColor(token, 1)
    spec.color = Qt.rgba(0, 0, 0, spec.alpha)
    try {
      var color = typeof resolved === "string" ? Qt.color(resolved) : resolved
      if (color.valid !== false && color.r !== undefined)
        spec.color = Qt.rgba(color.r, color.g, color.b, color.a * spec.alpha)
    } catch (error) {

    }
    spec.enabled = spec.enabled && spec.color.a > 0
    if (!spec.enabled) spec.left = spec.right = spec.top = spec.bottom = 0
    return spec
  }
}
