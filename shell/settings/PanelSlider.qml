import QtQuick
import QtQuick.Controls.Basic as Controls
import qs.Commons as C

Controls.Slider {
  id: slider
  implicitHeight: 32
  background: Rectangle {
    x: slider.leftPadding
    y: Math.round((slider.height - height) / 2)
    width: slider.availableWidth
    height: 4
    color: Qt.alpha(C.Color.foreground, 0.18)
    Rectangle {
      width: slider.visualPosition * parent.width
      height: parent.height
      color: C.Color.accent
    }
  }
  handle: Rectangle {
    x: Math.round(slider.leftPadding + slider.visualPosition * (slider.availableWidth - width))
    y: Math.round((slider.height - height) / 2)
    implicitWidth: 12
    implicitHeight: 18
    color: slider.pressed || slider.visualFocus ? C.Color.foreground : C.Color.accent
  }
}
