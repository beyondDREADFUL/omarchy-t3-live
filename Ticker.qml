import QtQuick
import "Model.js" as Model

// Words that change like a departure board: only those that differ roll over,
// left to right, so the line is never empty in between. How far along it is
// comes from outside (p, 0..1). At rest it is one plain text; the pieces exist
// only while they roll, and by the word, since a piece per letter cost four
// times as much to draw.
Item {
  id: ticker

  property string before: ""
  property string text: ""
  property real p: 1
  property color color: "white"
  property font font
  // Off (the plain motion preset): the words fade over in place.
  property bool roll: true

  readonly property bool moving: p < 1 && before !== text
  readonly property real widthNow: metrics.advanceWidth(text)
  readonly property real widthBefore: metrics.advanceWidth(before)
  implicitWidth: moving ? widthBefore + (widthNow - widthBefore) * Model.ease(p) : widthNow
  implicitHeight: metrics.height
  clip: moving

  FontMetrics { id: metrics; font: ticker.font }

  Text {
    visible: !ticker.moving
    textFormat: Text.PlainText
    text: ticker.text
    font: ticker.font
    color: ticker.color
  }

  Loader {
    active: ticker.moving
    sourceComponent: Item {
      id: board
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
      Repeater {
        model: board.pieces
        Text {
          required property var modelData
          readonly property real q: modelData[2] < 0 ? 1 : Model.ease((ticker.p - 0.4 * modelData[2] / board.longest) / 0.6)
          textFormat: Text.PlainText
          text: modelData[0]
          font: ticker.font
          color: ticker.color
          x: modelData[1]
          y: !ticker.roll ? 0 : (modelData[3] ? -q : 1 - q) * height * 0.7
          opacity: modelData[3] ? 1 - q : q
        }
      }
    }
  }
}
