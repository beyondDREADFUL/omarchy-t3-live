import QtQuick
import qs.Commons

// Words that change like a departure board: only those that differ roll over,
// left to right, so the line is never empty in between. The rolling is done by
// animators, which run where the bar is drawn: every frame of the screen, even
// while the shell is busy, and without a line of script per frame. At rest it
// is one plain text; the pieces, one per word, exist only while they roll.
Item {
  id: ticker

  property string text: ""
  property color color: "white"
  property font font
  // Off (the plain motion preset): the words fade over in place.
  property bool roll: true
  // Off: a change just shows, for a bar nobody can see.
  property bool live: true

  property string before: ""
  property string last: ""
  property bool moving: false
  readonly property real widthNow: metrics.advanceWidth(text)
  // The room it takes: both lines' while they pass each other.
  readonly property real room: moving ? Math.max(metrics.advanceWidth(before), widthNow) : widthNow
  readonly property int rollMs: 400
  implicitWidth: widthNow
  implicitHeight: metrics.height

  Component.onCompleted: last = text
  onTextChanged: {
    moving = false
    if (live && last !== "" && last !== text && Style.duration(100) > 0) {
      before = last
      moving = true
      rest.restart()
    }
    last = text
  }
  Timer { id: rest; interval: ticker.rollMs + 40; onTriggered: ticker.moving = false }

  FontMetrics { id: metrics; font: ticker.font }

  Text {
    visible: !ticker.moving
    textFormat: Text.PlainText
    // Qt's usual text switches between gray and colored edges when it is
    // redrawn, a flicker after every roll. This kind keeps one look.
    renderType: Text.NativeRendering
    text: ticker.text
    font: ticker.font
    color: ticker.color
  }

  Loader {
    active: ticker.moving
    sourceComponent: Item {
      id: board
      width: ticker.room
      height: metrics.height
      clip: true
      readonly property var old: ticker.before.split(" ")
      readonly property var now: ticker.text.split(" ")
      readonly property int longest: Math.max(old.length, now.length)
      // [word, x, place (-1: stays put), leaving].
      readonly property var pieces: {
        var out = [], gap = metrics.advanceWidth(" ")
        var put = function(from, other, leaving) {
          for (var i = 0, x = 0; i < from.length; i++) {
            // The same word in the same spot stays.
            var same = from.slice(0, i + 1).join(" ") === other.slice(0, i + 1).join(" ")
            if (!(same && leaving)) out.push([from[i], x, same ? -1 : i, leaving])
            x += metrics.advanceWidth(from[i]) + gap
          }
        }
        put(old, now, true)
        put(now, old, false)
        return out
      }
      // An ease-out that starts late: flat until d, so the words follow one
      // another inside one animation.
      function curve(d) {
        var ease = [d + (1 - d) * 0.25, 0.7, d + (1 - d) * 0.4, 1, 1, 1]
        return d > 0 ? [d / 3, 0, d * 2 / 3, 0, d, 0].concat(ease) : ease
      }
      Repeater {
        model: board.pieces
        Text {
          id: piece
          required property var modelData
          readonly property bool stays: modelData[2] < 0
          readonly property bool leaving: modelData[3]
          readonly property real away: ticker.roll ? height * 0.7 : 0
          readonly property var path: board.curve(stays ? 0 : 0.35 * modelData[2] / board.longest)
          textFormat: Text.PlainText
          renderType: Text.NativeRendering
          text: modelData[0]
          font: ticker.font
          color: ticker.color
          x: modelData[1]
          y: stays || leaving ? 0 : away
          opacity: stays || leaving ? 1 : 0
          ParallelAnimation {
            running: !piece.stays
            YAnimator { target: piece; from: piece.leaving ? 0 : piece.away; to: piece.leaving ? -piece.away : 0; duration: ticker.rollMs; easing.type: Easing.Bezier; easing.bezierCurve: piece.path }
            OpacityAnimator { target: piece; from: piece.leaving ? 1 : 0; to: piece.leaving ? 0 : 1; duration: ticker.rollMs; easing.type: Easing.Bezier; easing.bezierCurve: piece.path }
          }
        }
      }
    }
  }
}
