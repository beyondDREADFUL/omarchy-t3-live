import QtQuick
import qs.Commons
import "Model.js" as Model

// The turn so far as a waveform: a bar per step, taller the longer it took,
// colored by the kind of work. The newest is at the right and grows while it
// runs. Pointing at a bar picks that step.
Item {
  id: ribbon

  property var steps: []
  property real now: 0
  property var kindColors: ({})
  property color ink: "white"
  readonly property int slots: 36
  readonly property real pitch: width / slots
  readonly property real barWidth: Math.max(2, Math.round(pitch * 0.55))
  // The step under the pointer, or null.
  readonly property int slotAt: area.containsMouse ? Math.min(slots - 1, Math.max(0, Math.floor(area.mouseX / pitch))) : -1
  readonly property var picked: slotAt < 0 ? null : steps[slotAt - (slots - steps.length)] || null

  // Kept by start time, so a new step pushes the others along instead of the
  // whole ribbon being drawn anew.
  ListModel { id: bars }
  onStepsChanged: sync()
  property bool made: false
  Component.onCompleted: { sync(); made = true }
  function sync() {
    var starts = steps.map(function(s) { return s.start + s.type })
    for (var i = bars.count - 1; i >= 0; i--) if (starts.indexOf(bars.get(i).key) === -1) bars.remove(i)
    for (var j = 0; j < steps.length; j++) {
      var s = steps[j], row = { key: starts[j], kind: Model.kind(s.type), start: s.start, end: s.end }
      if (j < bars.count && bars.get(j).key === row.key) bars.set(j, row)
      else bars.insert(j, row)
    }
  }

  // The empty tape.
  Repeater {
    model: ribbon.slots
    Rectangle {
      required property int index
      x: Math.round((index + 0.5) * ribbon.pitch - width / 2)
      anchors.verticalCenter: parent.verticalCenter
      width: 2; height: 2; radius: 1
      color: ribbon.ink
      opacity: index < ribbon.slots - ribbon.steps.length ? 0.16 : 0
    }
  }

  Repeater {
    model: bars
    Rectangle {
      id: bar
      required property string kind
      required property real start
      required property real end
      required property int index
      readonly property int slot: ribbon.slots - bars.count + index
      readonly property bool running: end === 0
      x: Math.round((slot + 0.5) * ribbon.pitch - width / 2)
      // Unrounded, or the running one would grow in little jumps.
      anchors.verticalCenter: parent.verticalCenter
      anchors.alignWhenCentered: false
      antialiasing: true
      width: ribbon.barWidth
      height: Math.max(width, ribbon.height * Model.barHeight((running ? Math.max(start, ribbon.now) : end) - start))
      radius: width / 2
      color: ribbon.kindColors[kind] || ribbon.ink
      // Older steps recede; the picked one stands out.
      opacity: ribbon.slotAt >= 0 ? (slot === ribbon.slotAt ? 1 : 0.3) : running ? 1 : 0.4 + 0.5 * slot / ribbon.slots
      // One that comes while you look grows in.
      scale: ribbon.made ? 0 : 1
      Component.onCompleted: scale = 1
      Behavior on scale { NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutCubic } }
      Behavior on x { NumberAnimation { duration: Style.duration(260); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
      Behavior on height { NumberAnimation { duration: Style.duration(bar.running ? 1050 : 260); easing.type: bar.running ? Easing.Linear : Easing.OutCubic } }
      Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
    }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
  }
}
