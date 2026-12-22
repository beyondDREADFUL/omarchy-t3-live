import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// T3 Code in the bar: a ring with one arc per thread, and two or three words
// for what the leading one is doing. The ring turns a notch when an agent takes
// a step and the words roll over like a departure board; when a thread needs
// you, the ring closes into a sign on a tinted chip. Clicking it opens a card
// with that thread up close (its turn as a waveform, one bar per step) and the
// others below. A vertical bar shows the ring alone.
// Surfaces follow the Omarchy theme; phases use T3's colors, or the theme's by
// the "Colors" setting. The threads come from Service.qml, which every
// monitor's widget shares.
BarWidget {
  id: root
  moduleName: "siam.t3-live"

  readonly property var service: bar && bar.shell ? bar.shell.firstPartyServiceFor("siam.t3-live") : null
  readonly property var threads: service ? service.threads : []
  readonly property var pal: service ? service.palette : { red: "#ff6b6b", green: "#6ee7b7", yellow: "#fcd34d", blue: "#7dd3fc", magenta: "#a5b4fc", cyan: "#7dd3fc", muted: "#808080", fg: "#ffffff", bg: "#000000" }
  readonly property string barFont: bar ? bar.fontFamily : Style.font.family
  readonly property string monitorName: {
    var window = root.QsWindow.window
    var monitor = window && window.screen ? Hyprland.monitorFor(window.screen) : null
    return monitor ? monitor.name : ""
  }

  // The card is made in the background once the pointer is here, so a click
  // finds it ready, and let go of half a minute after it was last of use.
  property bool popupOpen: false
  function close() { popupOpen = false }
  function letGo() { cooling.restart() }
  Timer { id: cooling; interval: 30000; onTriggered: if (root.popupOpen || mouse.containsMouse) restart(); else cardLoader.active = false }
  // It opens whenever there are threads, a finished one included.
  function toggle() {
    if (threads.length > 0 && !popupOpen) { cardLoader.active = true; popupOpen = true }
    else popupOpen = false
  }
  onThreadsChanged: if (threads.length === 0) close()

  function openThread(t) {
    if (root.service) root.service.openThread(t)
    root.close()
  }

  function act(t, action) {
    var s = root.service
    if (!s) return
    switch (action) {
      case "open": root.openThread(t); return
      case "resume": s.resumeNow(t); return
      case "arm": s.armResume(t); return
      case "disarm": s.disarmResume(t); return
      case "snooze": s.snooze(t); return
      case "unsnooze": s.unsnooze(t); return
      case "dismiss": s.dismiss(t); return
    }
  }

  // A theme color, lifted until it reads on the surface it sits on.
  // Glyphs need 3:1; small text asks for 4.5.
  function onSurface(hex, surface, target) { return Model.readable(hex, String(surface), root.pal.fg, target) }
  function phaseOn(phase, surface, target) { return onSurface(Model.phaseColor(phase, root.pal), surface, target) }

  // The widget owns the settings; the shared service follows them. Plain
  // values, never restored: a widget leaving (a monitor unplugged) must not
  // put back defaults the other monitors' widgets still set.
  Binding { target: root.service; when: !!root.service; property: "hostsText"; value: String(root.setting("sshHosts", "")); restoreMode: Binding.RestoreNone }
  Binding { target: root.service; when: !!root.service; property: "notify"; value: root.setting("notify", true) === true; restoreMode: Binding.RestoreNone }
  Binding { target: root.service; when: !!root.service; property: "linked"; value: root.setting("linked", true) === true; restoreMode: Binding.RestoreNone }
  Binding { target: root.service; when: !!root.service; property: "colors"; value: root.setting("colors", "T3") === "Theme" ? "theme" : "t3"; restoreMode: Binding.RestoreNone }

  // Local addition: the motion presets of the `bar-motion` command.
  BarMotion { id: motion }

  // How a thread is drawn in a ring: its arc's color, and its sign.
  function signOf(phase) {
    return { input: "?", perm: "!", failed: "x", limited: "wait", done: "check" }[phase] || ""
  }

  // ---- In the bar ----
  // What it says is the service's; this draws it.
  readonly property var said: service ? service.said : ({ key: "", phase: "", tone: "", text: "" })
  readonly property bool shown: service ? service.activeCount > 0 || service.flash !== "" || popupOpen : false
  readonly property bool acceptsUnderFullscreen: true
  // A bar nobody can see is brought up to date without the motion.
  readonly property bool seen: shown && !underFullscreen
  property bool counted: false
  onSeenChanged: root.countEye()
  onServiceChanged: root.countEye()
  Component.onCompleted: root.countEye()
  Component.onDestruction: if (counted && service) service.eyes--
  function countEye() {
    if (!service || seen === counted) return
    service.eyes += seen ? 1 : -1
    counted = seen
  }

  readonly property color ink: bar ? bar.barForeground : Commons.Color.foreground
  readonly property bool pressing: ["input", "perm", "failed", "limited"].indexOf(said.tone) !== -1
  readonly property color tint: phaseOn(said.tone || "working", pal.bg)

  readonly property real pad: Style.space(8)
  readonly property real around: mark.size + Style.space(8) + pad * 2
  // The bar makes room once, for the longer of the old and new words, and takes
  // it back once at the end, instead of laying itself out on every frame.
  visible: shown || plate.opacity > 0
  implicitWidth: vertical ? barSize : visible ? Math.ceil(around + words.room) : 0
  implicitHeight: vertical ? (visible ? barSize : 0) : barSize

  Rectangle {
    id: plate
    anchors.verticalCenter: parent.verticalCenter
    x: root.vertical ? Style.space(2) : 0
    width: root.vertical ? root.barSize - Style.space(4) : Math.round(root.around + words.widthNow)
    height: root.barSize - Style.space(6)
    radius: height / 2
    // Bare while it works. A chip in the state's color when you are needed.
    readonly property color base: root.pressing ? root.tint : root.ink
    color: Qt.rgba(base.r, base.g, base.b, (root.pressing ? 0.2 : 0) + (root.popupOpen ? 0.13 : mouse.containsMouse ? 0.09 : 0))
    Behavior on color { ColorAnimation { duration: Style.duration(160) } }
    // A bare one has no edge to see move.
    Behavior on width { enabled: root.seen && plate.color.a > 0; NumberAnimation { duration: Style.duration(320); easing.type: Easing.OutCubic } }
    opacity: root.shown ? 1 : 0
    scale: mouse.pressed ? 0.97 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(root.shown ? 180 : 120); easing.type: Easing.OutCubic } }

    Ring {
      id: mark
      x: root.vertical ? Math.round((parent.width - width) / 2) : root.pad
      anchors.verticalCenter: parent.verticalCenter
      size: Math.round(Style.space(15))
      turn: root.service ? root.service.turn : 0
      live: root.seen
      colors: root.service && root.service.arcPhases !== "" ? root.service.arcPhases.split(",").map(function(phase) { return String(root.phaseOn(phase, root.pal.bg)) }) : []
      sign: root.signOf(root.said.phase)
      tint: root.tint
      signInk: Model.inkOn(String(root.tint))
      signCurve: motion.playful ? motion.spring : Style.easeOut
    }
    Ticker {
      id: words
      visible: !root.vertical
      x: root.pad + mark.size + Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      text: root.said.text
      live: root.seen
      color: root.pressing ? root.phaseOn(root.said.tone, root.pal.bg, 4.5) : root.ink
      Behavior on color { ColorAnimation { duration: Style.duration(160) } }
      font.family: root.barFont
      font.pixelSize: Style.font.body
      font.weight: root.pressing ? Font.DemiBold : Font.Normal
      roll: !motion.functional
    }
  }

  Connections {
    target: root.service
    function onNews() { if (root.seen) mark.ping() }
    function onToggleRequested() {
      var focused = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
      if (focused === "" || focused === root.monitorName) root.toggle()
    }
  }

  // The bar asks for this before it shows a tooltip.
  readonly property bool tooltipHovered: mouse.containsMouse && !popupOpen

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      if (root.bar) root.bar.hideTooltip(root)
      root.toggle()
    }
    onEntered: {
      if (root.threads.length > 0) { cardLoader.loading = true; root.letGo() }
      if (!root.bar || !root.service || root.popupOpen) return
      var tip = Model.tipLines(root.service.awakeThreads.map(function(t) { return [t.title, root.service.briefOf(t)] }))
      if (tip !== "") root.bar.showTooltip(root, tip)
    }
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  LazyLoader {
    id: cardLoader
    component: Card { widget: root; chip: plate; spring: mark.signCurve }
  }
}
