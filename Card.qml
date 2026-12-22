import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// The card under the bar's ring: one thread up close, its turn as a waveform,
// and the other threads below. BarWidget makes one when the pointer comes near and lets
// go of it when it is of no use; closed, it does nothing.
PopupCard {
  id: popup

  required property var widget
  required property Item chip
  property var spring: Style.easeOut
  readonly property var service: widget.service
  readonly property var threads: service ? service.threads : []
  readonly property bool severalMachines: threads.some(function(t) { return t.host !== "" })

  anchorItem: chip
  bar: widget.bar
  owner: widget
  // Opened a moment after it is made, so it grows in like any other card.
  property bool ready: false
  open: ready && widget.popupOpen
  Component.onCompleted: { syncRows(); ready = true }
  onVisibleChanged: if (visible) { now = Date.now(); syncRows() } else if (!widget.popupOpen) widget.letGo()

  // For the times and the growing bar.
  property real now: Date.now()


  // A popup window takes only items, so what isn't one sits in here.
  Item {
    Timer { interval: 1000; repeat: true; running: popup.visible; onTriggered: popup.now = Date.now() }
    Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
    ListModel { id: rows }
  }

  // The thread shown up close: the one picked from the rows, else the bar's.
  property string focusKey: ""
  function keyOf(t) { return t.host + "|" + t.id }
  readonly property var hero: threads.filter(function(t) { return keyOf(t) === focusKey })[0] || (service ? service.leading : null) || threads[0] || null
  readonly property var rest: threads.filter(function(t) { return t !== hero })
  onRestChanged: if (visible) syncRows()

  // ---- The list's rows, kept by thread ----
  // Rows are updated in place, keyed by machine and thread, instead of being
  // rebuilt: a new thread fades in, a gone one fades out, a thread whose
  // state moved it glides to its new place, and a row's colors ease.
  function syncRows() {
    if (!popup.service) return
    var want = popup.rest
    var keys = want.map(function(t) { return t.host + "|" + t.id })
    for (var i = rows.count - 1; i >= 0; i--) if (keys.indexOf(rows.get(i).key) === -1) rows.remove(i)
    for (var j = 0; j < want.length; j++) {
      var json = JSON.stringify(Object.assign({}, want[j], { steps: [], brief: popup.service.briefOf(want[j]) })), found = -1
      for (var k = j; k < rows.count; k++) if (rows.get(k).key === keys[j]) { found = k; break }
      if (found === -1) rows.insert(j, { key: keys[j], json: json })
      else {
        if (found !== j) rows.move(found, j, 1)
        if (rows.get(j).json !== json) rows.setProperty(j, "json", json)
      }
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    elide: Text.ElideRight
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  // A filled capsule acts; a plain one is the way out.
  component Actions: Row {
    id: actions
    property var thread: null
    spacing: Style.space(6)
    Repeater {
      model: actions.thread && popup.service ? popup.service.rowActions(actions.thread) : []
      delegate: Rectangle {
        id: capsule
        required property var modelData
        readonly property bool filled: modelData[2] !== ""
        readonly property color fill: filled ? widget.phaseOn(modelData[2], popup.surface) : Commons.Color.popups.text
        width: capsuleLabel.implicitWidth + Style.space(22)
        height: capsuleLabel.implicitHeight + Style.space(9)
        radius: height / 2
        color: filled ? Qt.rgba(fill.r, fill.g, fill.b, capsuleMouse.containsMouse ? 0.88 : 1) : Qt.rgba(fill.r, fill.g, fill.b, capsuleMouse.containsMouse ? 0.16 : 0.09)
        scale: capsuleMouse.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Style.duration(120) } }
        Label {
          id: capsuleLabel
          anchors.centerIn: parent
          text: strings.t(capsule.modelData[0])
          color: capsule.filled ? Model.inkOn(String(capsule.fill)) : Commons.Color.popups.text
          font.pixelSize: Style.font.bodySmall
          font.weight: Font.DemiBold
        }
        MouseArea {
          id: capsuleMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: widget.act(actions.thread, capsule.modelData[1])
        }
      }
    }
  }

  contentWidth: popup.fittedContentWidth(Style.space(380))
  contentHeight: popup.fittedContentHeight(card.implicitHeight, Style.space(560))
  readonly property color surface: Commons.Color.popups.background
  function toneOf(t) { return service ? service.toneOf(t) : t.state }
  // Quiet text that still reads at 4.5:1 on the card.
  readonly property color quiet: Model.readable(String(Qt.tint(Commons.Color.popups.text, Qt.rgba(surface.r, surface.g, surface.b, 0.42))), String(surface), widget.pal.fg, 4.5)

  Column {
    id: card
    width: parent.width
    spacing: Style.space(12)

    // ---- Up close ----
    Item {
      id: upclose
      readonly property var t: popup.hero || ({ state: "done", title: "", since: 0, ended: 0, host: "", steps: [] })
      readonly property string tone: popup.toneOf(t)
      readonly property color tint: widget.phaseOn(tone, popup.surface)
      readonly property bool alert: widget.signOf(tone) !== "" && tone !== "done"
      readonly property var steps: Model.stepsOf(t)
      // A working thread has its tape from the start, so the card keeps its size
      // when the first step comes.
      readonly property bool busy: Model.live(t) || steps.length > 0 && t.state !== "input" && t.state !== "perm"
      width: parent.width
      height: closeColumn.implicitHeight

      MouseArea {
        id: closeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: if (popup.hero) widget.openThread(popup.hero)
      }

      Column {
        id: closeColumn
        width: parent.width
        spacing: Style.space(12)

        Item {
          width: parent.width
          height: Math.max(bigMark.height, heading.implicitHeight)

          Ring {
            id: bigMark
            size: Math.round(Style.space(42))
            stroke: Style.space(4)
            colors: {
              var first = popup.hero ? [popup.hero] : []
              return first.concat(popup.rest.filter(function(t) { return t.state !== "done" })).slice(0, 6)
                .map(function(t) { return String(widget.phaseOn(popup.toneOf(t), popup.surface)) })
            }
            sign: widget.signOf(upclose.t.state)
            tint: upclose.tint
            signInk: Model.inkOn(String(upclose.tint))
            turn: popup.service ? popup.service.turn : 0
            live: popup.visible
            signCurve: popup.spring

            // What kind of step it is on, in the middle.
            Label {
              anchors.centerIn: parent
              visible: bigMark.sign === ""
              text: upclose.steps.length ? ({ think: "󰧑", run: "󰆍", edit: "󰏫", look: "󰍉" })[Model.kind(upclose.steps[upclose.steps.length - 1].type)] : Model.glyph(upclose.t.state)
              color: upclose.tint
              font.family: widget.barFont
              font.pixelSize: Style.space(17)
            }
          }

          Column {
            id: heading
            anchors.left: bigMark.right
            anchors.leftMargin: Style.space(12)
            anchors.right: parent.right
            anchors.verticalCenter: bigMark.verticalCenter
            spacing: Style.space(3)

            Item {
              width: parent.width
              height: heroTitle.implicitHeight
              Label {
                id: heroTitle
                width: parent.width - clockLabel.width - Style.space(10)
                text: upclose.t.title
                font.pixelSize: Style.font.subtitle
                font.weight: Font.Bold
              }
              Label {
                id: clockLabel
                anchors.right: parent.right
                anchors.baseline: heroTitle.baseline
                readonly property var p: ribbon.picked
                text: p ? Model.elapsed((p.end || popup.now) - p.start)
                  // "Finished in 14:55" already says it.
                  : upclose.t.state === "done" ? ""
                  : Model.finished(upclose.t) ? Model.elapsed(upclose.t.ended - upclose.t.since)
                  : Model.elapsed(popup.now - upclose.t.since)
                color: p ? Commons.Color.popups.text : upclose.alert || upclose.t.state === "done" ? widget.phaseOn(upclose.t.state, popup.surface, 4.5) : popup.quiet
                font.family: widget.barFont
                font.features: { "tnum": 1 }
              }
            }
            // What happens now; or the step under the pointer.
            Label {
              id: line
              width: parent.width
              // A new line fades over; pointing at the waveform answers at once.
              Behavior on text {
                enabled: ribbon.picked === null && popup.open
                SequentialAnimation {
                  NumberAnimation { target: line; property: "opacity"; to: 0; duration: Style.duration(90) }
                  PropertyAction {}
                  NumberAnimation { target: line; property: "opacity"; to: 1; duration: Style.duration(170) }
                }
              }
              Connections { target: ribbon; function onPickedChanged() { line.opacity = 1 } }
              text: !popup.service ? "" : ribbon.picked ? popup.service.stepLine(ribbon.picked) : popup.service.detailOf(upclose.t)
              color: upclose.alert ? widget.phaseOn(upclose.t.state, popup.surface, 4.5) : popup.quiet
              wrapMode: upclose.alert ? Text.Wrap : Text.NoWrap
              maximumLineCount: upclose.alert ? 3 : 1
            }
          }
        }

        Ribbon {
          id: ribbon
          visible: upclose.busy
          width: parent.width
          height: Style.space(44)
          steps: upclose.busy ? upclose.steps : []
          now: popup.now
          ink: Commons.Color.popups.text
          kindColors: ({
            think: String(Qt.tint(Commons.Color.popups.text, Qt.rgba(popup.surface.r, popup.surface.g, popup.surface.b, 0.35))),
            run: String(widget.onSurface(widget.pal.blue, popup.surface)),
            edit: String(widget.onSurface(widget.pal.green, popup.surface)),
            look: String(widget.onSurface(widget.pal.magenta, popup.surface))
          })
        }

        Item {
          width: parent.width
          height: visible ? Math.max(heroActions.height, metaRow.height) : 0
          visible: heroActions.width > 0 || metaRow.parts.length > 0

          // Project, machine, pull request, issue: only what this thread has.
          Row {
            id: metaRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.space(12)
            readonly property var parts: {
              var t = upclose.t, out = []
              var small = function(hex) { return Model.readable(hex, String(popup.surface), widget.pal.fg, 4.5) }
              if (t.project && t.project !== "No project") out.push(["󰉋", t.project, small(Model.projectColor(t.projectColor, widget.pal))])
              if (popup.severalMachines) out.push([t.host === "" ? "󰌢" : "󰒋", t.host === "" ? strings.t("thisMachine") : t.host, small(widget.pal.cyan)])
              var pr = Model.prLook(t.pr, widget.pal)
              if (pr) out.push([pr[0], "#" + t.pr.n, small(pr[1])])
              if (t.issue) out.push(["\uf41b", t.issue, small(widget.pal.green)])
              return out
            }
            Repeater {
              model: metaRow.parts
              Row {
                required property var modelData
                spacing: Style.space(4)
                Label { text: modelData[0]; color: modelData[2]; font.family: widget.barFont; font.pixelSize: Style.font.bodySmall }
                Label { text: modelData[1]; width: Math.min(implicitWidth, Style.space(110)); color: modelData[2]; font.pixelSize: Style.font.bodySmall }
              }
            }
          }
          Actions {
            id: heroActions
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            thread: popup.hero
          }
        }
      }
    }

    // ---- The others ----
    Rectangle {
      visible: rows.count > 0
      width: parent.width
      height: 1
      color: Commons.Color.popups.text
      opacity: 0.09
    }

    ListView {
      id: list
      visible: rows.count > 0
      width: parent.width
      height: Math.min(contentHeight, Style.space(32) * 8)
      model: rows
      clip: true
      interactive: contentHeight > height
      boundsBehavior: Flickable.StopAtBounds
      add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Style.duration(180) } }
      remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Style.duration(120) } }
      displaced: Transition {
        NumberAnimation { property: "y"; duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
        NumberAnimation { property: "opacity"; to: 1; duration: Style.duration(120) }
      }
      move: Transition { NumberAnimation { property: "y"; duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

      delegate: Item {
        id: row
        required property string json
        readonly property var t: JSON.parse(json)
        readonly property string tone: popup.toneOf(t)
        readonly property bool loud: Model.asking(t) || Model.stopped(t) && !dimmed && tone !== "waiting"
        readonly property bool dimmed: !!popup.service && popup.service.isSnoozed(t)
        readonly property color tint: dimmed ? popup.quiet : widget.phaseOn(tone, popup.surface)
        width: list.width
        height: Style.space(32)

        Rectangle {
          anchors.fill: parent
          anchors.leftMargin: -Style.space(6)
          anchors.rightMargin: -Style.space(6)
          radius: Style.space(8)
          color: Commons.Color.popups.text
          opacity: rowMouse.containsMouse || jumpMouse.containsMouse ? 0.07 : 0
          Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
        }
        // Brings the thread up close; the arrow goes straight to T3.
        MouseArea {
          id: rowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: popup.focusKey = popup.keyOf(row.t)
        }
        Ring {
          id: rowMark
          anchors.verticalCenter: parent.verticalCenter
          size: Math.round(Style.space(14))
          colors: [String(row.tint)]
          sign: widget.signOf(row.t.state)
          tint: row.tint
          signInk: Model.inkOn(String(row.tint))
        }
        Label {
          id: rowTitle
          anchors.left: rowMark.right
          anchors.leftMargin: Style.space(10)
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, Math.max(row.width * 0.42, row.width - rowMark.width - Style.space(24) - rowBrief.implicitWidth - (jump.visible ? jump.width : 0)))
          text: row.t.title
          color: row.dimmed ? popup.quiet : Commons.Color.popups.text
          font.weight: Font.Medium
        }
        Label {
          id: rowBrief
          anchors.left: rowTitle.right
          anchors.leftMargin: Style.space(12)
          anchors.right: jump.visible ? jump.left : parent.right
          anchors.verticalCenter: parent.verticalCenter
          horizontalAlignment: Text.AlignRight
          text: row.t.brief
          color: row.loud ? widget.phaseOn(row.t.state, popup.surface, 4.5) : popup.quiet
          font.pixelSize: Style.font.bodySmall
        }
        Label {
          id: jump
          visible: rowMouse.containsMouse || jumpMouse.containsMouse
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(24)
          horizontalAlignment: Text.AlignRight
          text: "󰏌"
          color: jumpMouse.containsMouse ? Commons.Color.popups.text : popup.quiet
          font.family: widget.barFont
        }
        MouseArea {
          id: jumpMouse
          anchors.right: parent.right
          width: Style.space(28)
          height: parent.height
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: widget.openThread(row.t)
        }
      }
    }
  }
}
