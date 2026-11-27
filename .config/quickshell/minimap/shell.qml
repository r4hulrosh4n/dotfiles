//@ pragma Env QT_QUICK_BACKEND=software
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

ShellRoot {
    id: root

    // ---- look ----
    property color activeColor: "#E6EAEAEA"
    property color inactiveColor: "#33EAEAEA"   // faint track so the whole strip reads
    property int barHeight: 2
    property int glowHeight: 0                  // soft light under the focused column, 0 = off
    property real glowAlpha: 0.22
    property int segmentGap: 4
    property int showMs: 400
    property int quietMs: 180
    property int maxSegments: 12

    // ---- spring config (mirrors niri animations { }) ----
    property real springRatio: 1.0
    property real springEpsilon: 0.0001
    property real viewStiffness: 1000   // horizontal-view-movement
    property real moveStiffness: 1000   // window-movement
    property real openStiffness: 2000   // window-open / window-close
    property real wsStiffness: 2000     // workspace-switch

    // ---- state ----
    property var winList: []
    property var wsList: []
    property var state: ({})
    property bool again: false
    property bool overview: false       // niri overview open

    function refresh() {
        if (winProc.running || wsProc.running) {
            again = true
            return
        }
        winProc.running = true
    }

    function recompute() {
        let result = {}

        for (const ws of wsList) {
            if (!ws.is_active) continue

            const wins = winList.filter(w =>
                w.workspace_id === ws.id &&
                w.layout && w.layout.pos_in_scrolling_layout
            )

            let colMap = {}

            for (const w of wins) {
                const c = w.layout.pos_in_scrolling_layout[0]
                const tw = (w.layout.tile_size && w.layout.tile_size[0]) || 1
                colMap[c] = Math.max(colMap[c] || 0, tw)
            }

            const cols = Object.keys(colMap)
                .map(Number)
                .sort((a, b) => a - b)

            const widths = cols.map(c => Math.round(colMap[c]))

            const fw = wins.find(w => w.id === ws.active_window_id)
            const fcol = fw ? fw.layout.pos_in_scrolling_layout[0] : -1

            // which windows are fullscreen: explicit flag if niri provides one,
            // otherwise a tile that covers the whole output
            const scr = Quickshell.screens.find(s => s.name === ws.output)
            const fsSig = wins
                .filter(w =>
                    w.is_fullscreen === true ||
                    (scr && w.layout.tile_size &&
                     w.layout.tile_size[0] >= scr.width - 2 &&
                     w.layout.tile_size[1] >= scr.height - 2)
                )
                .map(w => w.id)
                .sort((a, b) => a - b)
                .join(",")

            result[ws.output] = {
                widths: widths,
                focused: cols.indexOf(fcol),
                ws: ws.id,
                fsSig: fsSig
            }
        }

        state = result
    }

    Component.onCompleted: refresh()

    Process {
        id: winProc
        command: ["niri", "msg", "--json", "windows"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.winList = JSON.parse(text)
                } catch (e) {}

                wsProc.running = true
            }
        }
    }

    Process {
        id: wsProc
        command: ["niri", "msg", "--json", "workspaces"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.wsList = JSON.parse(text)
                } catch (e) {}

                root.recompute()

                if (root.again) {
                    root.again = false
                    root.refresh()
                }
            }
        }
    }

    Process {
        running: true
        command: ["niri", "msg", "--json", "event-stream"]

        stdout: SplitParser {
            onRead: data => {
                // overview opened / closed
                if (data.indexOf("OverviewOpenedOrClosed") !== -1) {
                    try {
                        const ev = JSON.parse(data)
                        if (ev.OverviewOpenedOrClosed)
                            root.overview = !!ev.OverviewOpenedOrClosed.is_open
                    } catch (e) {}
                }

                debounce.restart()
            }
        }
    }

    Timer {
        id: debounce
        interval: 30
        onTriggered: root.refresh()
    }

    // ---- one bar per monitor ----
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData

            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: root.barHeight + root.glowHeight

            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "winbar"

            color: "transparent"
            mask: Region {}

            // FIX: fully unmap the layer surface when idle, so nothing can
            // leave a 1-2px line at the top of the screen. It stays mapped
            // only while showing or while the slide-out is still finishing.
            visible: shown || showSp.value > 0.01

            property var info: root.state[modelData.name] || {
                widths: [],
                focused: -1,
                ws: -1,
                fsSig: ""
            }

            // Target geometry for every segment + the focus highlight.
            function compute(info, W, gap) {
                const n = info.widths.length
                let total = 0
                for (let i = 0; i < n; i++) total += info.widths[i]

                const avail = Math.max(0, W - gap * Math.max(0, n - 1))
                let xs = []
                let ws = []
                let x = 0

                for (let i = 0; i < n; i++) {
                    const w = total > 0 ? avail * info.widths[i] / total : 0
                    xs.push(x)
                    ws.push(w)
                    x += w + gap
                }

                const f = info.focused
                const ok = f >= 0 && f < n

                return {
                    xs: xs,
                    ws: ws,
                    hasFocus: ok,
                    hx: ok ? xs[f] : 0,
                    hw: ok ? ws[f] : 0
                }
            }

            property var geo: compute(info, width, root.segmentGap)

            // Highlight remembers its last position so it fades out in place.
            property real hlX: 0
            property real hlW: 0
            property bool hlOn: false

            onGeoChanged: {
                hlOn = geo.hasFocus
                if (geo.hasFocus) {
                    hlX = geo.hx
                    hlW = geo.hw
                }
            }

            signal snapAll()

            property bool shown: false
            property int lastWs: -2
            property string lastSig: ""
            property string lastFs: ""

            // overview opened or closed: hide now, and stay quiet for a moment
            // so the layout settling afterwards doesn't pop the bar up
            Connections {
                target: root
                function onOverviewChanged() {
                    hideTimer.stop()
                    win.shown = false
                    quietTimer.restart()
                }
            }

            onInfoChanged: {
                const s = JSON.stringify([info.widths, info.focused])
                const multi = info.widths.length > 1   // only show with 2+ columns

                if (info.ws !== lastWs) {
                    lastWs = info.ws
                    lastSig = s
                    lastFs = info.fsSig
                    quietTimer.restart()
                    // different workspace = different content: jump, don't glide
                    snapAll()
                    if (!multi || root.overview) {
                        hideTimer.stop()
                        shown = false
                    }
                    return
                }

                // a window entered or left fullscreen: swallow this change, and
                // the width change that comes with it, but only for a moment
                if (info.fsSig !== lastFs) {
                    lastFs = info.fsSig
                    lastSig = s
                    quietTimer.restart()
                    hideTimer.stop()
                    shown = false
                    return
                }

                if (s === lastSig) return

                lastSig = s

                // single column or overview open: never show, and hide if showing
                if (!multi || root.overview) {
                    hideTimer.stop()
                    shown = false
                    return
                }

                if (quietTimer.running) return

                shown = true
                hideTimer.restart()
            }

            Timer {
                id: quietTimer
                interval: root.quietMs
            }

            Timer {
                id: hideTimer
                interval: root.showMs
                onTriggered: win.shown = false
            }

            Item {
                id: strip

                width: parent.width
                height: parent.height

                // FIX: draw nothing at all when the show spring is at rest
                visible: showSp.value > 0.01

                // show / hide: spring slide + fade (same feel as window-open/close)
                SpringValue {
                    id: showSp
                    target: win.shown ? 1 : 0
                    stiffness: root.openStiffness
                    ratio: root.springRatio
                    epsilon: root.springEpsilon
                }

                opacity: showSp.value
                y: -(1 - showSp.value) * (root.barHeight + root.glowHeight)

                // base segments (inactive color); they glide as columns move/open/close
                Repeater {
                    model: root.maxSegments

                    Rectangle {
                        id: seg
                        required property int index

                        readonly property bool live: index < win.info.widths.length

                        height: root.barHeight
                        x: xSp.value
                        width: Math.max(0, wSp.value)
                        color: root.inactiveColor
                        visible: width > 0.5

                        SpringValue {
                            id: xSp
                            // unused segments park at the right edge with zero width,
                            // so a new column grows out of it
                            target: seg.live ? win.geo.xs[seg.index] : win.width
                            stiffness: root.viewStiffness
                            ratio: root.springRatio
                            epsilon: root.springEpsilon
                        }

                        SpringValue {
                            id: wSp
                            target: seg.live ? win.geo.ws[seg.index] : 0
                            stiffness: root.openStiffness
                            ratio: root.springRatio
                            epsilon: root.springEpsilon
                        }

                        Connections {
                            target: win
                            function onSnapAll() {
                                Qt.callLater(() => {
                                    xSp.snapToTarget()
                                    wSp.snapToTarget()
                                })
                            }
                        }
                    }
                }

                // focus highlight: one pill that slides + resizes between columns
                Rectangle {
                    id: hl
                    height: root.barHeight
                    radius: 0
                    color: root.activeColor
                    x: hxSp.value
                    width: Math.max(0, hwSp.value)
                    opacity: hoSp.value
                    visible: width > 0.5 && opacity > 0.01

                    // soft glow falling off below the focused column
                    Rectangle {
                        y: hl.height
                        width: hl.width
                        height: root.glowHeight
                        visible: root.glowHeight > 0

                        gradient: Gradient {
                            GradientStop {
                                position: 0
                                color: Qt.rgba(root.activeColor.r, root.activeColor.g,
                                               root.activeColor.b, root.glowAlpha)
                            }
                            GradientStop {
                                position: 1
                                color: Qt.rgba(root.activeColor.r, root.activeColor.g,
                                               root.activeColor.b, 0)
                            }
                        }
                    }

                    SpringValue {
                        id: hxSp
                        target: win.hlX
                        stiffness: root.moveStiffness
                        ratio: root.springRatio
                        epsilon: root.springEpsilon
                    }

                    SpringValue {
                        id: hwSp
                        target: win.hlW
                        stiffness: root.moveStiffness
                        ratio: root.springRatio
                        epsilon: root.springEpsilon
                    }

                    SpringValue {
                        id: hoSp
                        target: win.hlOn ? 1 : 0
                        stiffness: root.wsStiffness
                        ratio: root.springRatio
                        epsilon: root.springEpsilon
                    }

                    Connections {
                        target: win
                        function onSnapAll() {
                            Qt.callLater(() => {
                                hxSp.snapToTarget()
                                hwSp.snapToTarget()
                                hoSp.snapToTarget()
                            })
                        }
                    }
                }
            }
        }
    }
}

