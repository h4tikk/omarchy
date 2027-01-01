import QtQuick
import qs.Ui
import qs.Commons as C

BarWidget {
  id: spectrum
  required property var host
  implicitWidth: vertical ? barSize : 78
  implicitHeight: vertical ? 78 : barSize
  visible: host.levels.length > 0
  Grid {
    anchors.centerIn: parent
    columns: spectrum.vertical ? 1 : 16
    spacing: 1
    Repeater {
      model: 16
      delegate: Item {
        required property int index
        readonly property int span: spectrum.barSize - 12
        readonly property int amplitude: Math.max(2, Math.round(span * (spectrum.host.levels[index] || 0) / 100))
        width: spectrum.vertical ? span : 3
        height: spectrum.vertical ? 3 : span
        Rectangle {
          anchors.centerIn: parent
          width: spectrum.vertical ? parent.amplitude : 3
          height: spectrum.vertical ? 3 : parent.amplitude
          color: spectrum.bar?.transparent ? spectrum.bar.barForeground : C.Color.accent
        }
      }
    }
  }
}
