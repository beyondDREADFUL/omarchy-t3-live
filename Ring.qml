import QtQuick
import QtQuick.Shapes
import qs.Commons

// The mark: a ring with one arc per thread, each in its state's color, that
// turns a notch when an agent takes a step. A thread alone is a whole circle
// with a dot in orbit: an open arc looked like progress that stopped short. When something is over or needs
// you it closes into a disc with a sign on it.
Item {
  id: ring

  property real size: 16
  property var colors: []
  // "" (the ring), or the sign on the disc: "?", "!", "x", "check", "wait".
  property string sign: ""
  property color tint: "white"
  property color signInk: "black"
  property string signFont: ""
  property real stroke: Math.max(2, size / 8)
  // Where the ring has turned to; whoever owns it moves it.
  property real turn: 0
  property var signCurve: Style.easeOut

  readonly property int count: Math.min(6, colors.length)
  readonly property bool solid: sign !== ""
  readonly property real reach: (size - stroke) / 2
  // Round caps reach into the gap, so it is measured from their ends.
  readonly property bool alone: !solid && count === 1
  readonly property real gap: (stroke * 2.1) / reach * 180 / Math.PI

  implicitWidth: size
  implicitHeight: size

  // A ripple, once, for the moment something starts to need you.
  function ping() { ripple.active = false; ripple.active = Style.duration(100) > 0 }
  Loader {
    id: ripple
    active: false
    anchors.fill: parent
    sourceComponent: Rectangle {
      id: wave
      radius: width / 2
      color: "transparent"
      border.width: ring.stroke * 0.75
      border.color: ring.tint
      ParallelAnimation {
        running: true
        NumberAnimation { target: wave; property: "scale"; from: 1; to: 1.9; duration: Style.duration(620); easing.type: Easing.OutCubic }
        NumberAnimation { target: wave; property: "opacity"; from: 0.7; to: 0; duration: Style.duration(620); easing.type: Easing.OutCubic }
        onFinished: ripple.active = false
      }
    }
  }

  Loader {
    active: ring.alone
    anchors.fill: parent
    sourceComponent: Item {
      rotation: ring.turn
      Rectangle {
        anchors.fill: parent
        anchors.margins: ring.stroke * 0.25
        radius: width / 2
        color: "transparent"
        border.width: ring.stroke * 0.75
        border.color: ring.colors[0] || "transparent"
        opacity: 0.5
        antialiasing: true
      }
      Rectangle {
        width: ring.stroke * 2.5; height: width; radius: width / 2
        x: (parent.width - width) / 2
        y: ring.stroke * 0.625 - height / 2
        color: ring.colors[0] || "transparent"
        antialiasing: true
      }
    }
  }

  Repeater {
    model: ring.solid || ring.alone ? 0 : ring.count
    Shape {
      id: arc
      required property int index
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer
      rotation: ring.turn + index * 360 / ring.count
      ShapePath {
        fillColor: "transparent"
        strokeColor: ring.colors[arc.index] || "transparent"
        strokeWidth: ring.stroke
        capStyle: ShapePath.RoundCap
        PathAngleArc {
          centerX: ring.size / 2; centerY: ring.size / 2
          radiusX: ring.reach; radiusY: ring.reach
          startAngle: -90 + ring.gap / 2
          sweepAngle: Math.max(8, 360 / Math.max(1, ring.count) - ring.gap)
        }
      }
    }
  }

  // Signs are drawn, not typed: a font's own never sit dead center.
  readonly property var signs: ({
    check: "M4.8 8.3 L7 10.5 L11.3 5.9",
    x: "M5.5 5.5 L10.5 10.5 M10.5 5.5 L5.5 10.5",
    wait: "M8 4.6 L8 8.2 L10.6 9.8",
    "!": "M8 4.2 L8 8.6 M8 11.5 L8 11.55",
    "?": "M5.9 6.1 C6 3.2 10.1 3.2 10.1 6 C10.1 7.6 8 7.4 8 9 M8 11.5 L8 11.55"
  })
  Loader {
    active: ring.solid
    anchors.fill: parent
    sourceComponent: Rectangle {
      id: disc
      radius: width / 2
      color: ring.tint
      antialiasing: true
      scale: 0.7
      Component.onCompleted: { scale = 1; pen = 1 }
      Behavior on scale { NumberAnimation { duration: Style.duration(260); easing.type: Easing.Bezier; easing.bezierCurve: ring.signCurve } }
      // A tick is drawn from its short end.
      property real pen: ring.sign === "check" ? 0 : 1
      Behavior on pen { SequentialAnimation { PauseAnimation { duration: Style.duration(100) } NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } } }
      Shape {
        width: 16; height: 16
        scale: ring.size / 16
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
          fillColor: "transparent"
          strokeColor: ring.signInk
          strokeWidth: Math.max(1.9, 1.6 * 16 / ring.size)
          capStyle: ShapePath.RoundCap
          joinStyle: ShapePath.RoundJoin
          strokeStyle: disc.pen < 1 ? ShapePath.DashLine : ShapePath.SolidLine
          dashPattern: [9.6 / strokeWidth, 9.6 / strokeWidth]
          dashOffset: (1 - disc.pen) * 9.6 / strokeWidth
          PathSvg { path: ring.signs[ring.sign] || "" }
        }
      }
    }
  }
}
