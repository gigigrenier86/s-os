// L'ouverture : les eclats de verre se rassemblent, le medaillon de S apparait,
// puis laisse la place au ciel. Les mouvements sont des « Animator » : ils
// continuent pendant que le bureau se charge derriere.
import QtQuick
import QtQuick.Window

Window {
    id: eclosion

    property url logo
    property url ciel
    readonly property real cote: Math.round(height * 0.34)
    // Rien ne bouge tant que le bureau est couvert par « Bienvenue ».
    property bool lancee: false

    function partir() { if (!sortie.running) sortie.start() }
    // Un hasard toujours le meme d'une ouverture a l'autre.
    function alea(i) { var x = Math.sin(i * 127.1 + 3.7) * 43758.5453; return x - Math.floor(x) }

    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
    color: "#0b0e1a"
    visible: true

    Image { anchors.fill: parent; source: eclosion.ciel }

    Item {
        id: centre
        anchors.centerIn: parent
        width: eclosion.cote
        height: eclosion.cote

        Canvas {
            id: halo
            anchors.centerIn: parent
            width: parent.width * 2.3
            height: width
            opacity: 0
            onPaint: {
                var c = getContext("2d"), r = width / 2
                var g = c.createRadialGradient(r, r, 0, r, r, r)
                g.addColorStop(0.0, "rgba(140,225,210,0.45)")
                g.addColorStop(0.45, "rgba(80,140,220,0.17)")
                g.addColorStop(1.0, "rgba(80,140,220,0)")
                c.fillStyle = g
                c.fillRect(0, 0, width, height)
            }
            SequentialAnimation {
                running: eclosion.lancee
                OpacityAnimator { target: halo; from: 0; to: 1; duration: 1100; easing.type: Easing.InQuad }
                SequentialAnimation {
                    loops: Animation.Infinite
                    OpacityAnimator { target: halo; from: 1; to: 0.55; duration: 900; easing.type: Easing.InOutSine }
                    OpacityAnimator { target: halo; from: 0.55; to: 1; duration: 900; easing.type: Easing.InOutSine }
                }
            }
        }

        // Les eclats : partis de loin, ils se fondent dans le medaillon.
        Repeater {
            model: 26
            Canvas {
                id: eclat
                readonly property real angle: index / 26 * 2 * Math.PI + eclosion.alea(index) * 0.35
                readonly property real loin: eclosion.height * (0.42 + 0.3 * eclosion.alea(index + 40))
                readonly property real pres: eclosion.cote * (0.20 + 0.2 * eclosion.alea(index + 80))
                readonly property int duree: 850 + 350 * eclosion.alea(index + 120)
                readonly property string teinte: ["64,201,164", "74,132,214", "150,232,214", "216,183,101"][index % 4]
                width: eclosion.cote * (0.05 + 0.08 * eclosion.alea(index + 160))
                height: width
                opacity: 0
                onPaint: {
                    var c = getContext("2d")
                    c.beginPath()
                    c.moveTo(width * eclosion.alea(index + 1), 0)
                    c.lineTo(width, height * (0.45 + 0.5 * eclosion.alea(index + 2)))
                    c.lineTo(0, height)
                    c.closePath()
                    c.fillStyle = "rgba(" + teinte + ",0.85)"
                    c.fill()
                    c.strokeStyle = "rgba(235,255,250,0.9)"
                    c.lineWidth = 1
                    c.stroke()
                }
                ParallelAnimation {
                    running: eclosion.lancee
                    XAnimator {
                        target: eclat; duration: eclat.duree; easing.type: Easing.InOutCubic
                        from: centre.width / 2 + Math.cos(eclat.angle) * eclat.loin - eclat.width / 2
                        to: centre.width / 2 + Math.cos(eclat.angle + 0.5) * eclat.pres - eclat.width / 2
                    }
                    YAnimator {
                        target: eclat; duration: eclat.duree; easing.type: Easing.InOutCubic
                        from: centre.height / 2 + Math.sin(eclat.angle) * eclat.loin - eclat.height / 2
                        to: centre.height / 2 + Math.sin(eclat.angle + 0.5) * eclat.pres - eclat.height / 2
                    }
                    RotationAnimator {
                        target: eclat; duration: eclat.duree; easing.type: Easing.OutCubic
                        from: 360 * eclosion.alea(eclat.duree); to: 0
                    }
                    SequentialAnimation {
                        OpacityAnimator { target: eclat; from: 0; to: 1; duration: eclat.duree * 0.6 }
                        OpacityAnimator { target: eclat; from: 1; to: 0; duration: eclat.duree * 0.4; easing.type: Easing.InCubic }
                    }
                }
            }
        }

        Image {
            id: medaillon
            anchors.fill: parent
            source: eclosion.logo
            mipmap: true
            opacity: 0
            OpacityAnimator { target: medaillon; running: eclosion.lancee; from: 0; to: 1; duration: 1100; easing.type: Easing.InCubic }
            ScaleAnimator { target: medaillon; running: eclosion.lancee; from: 0.6; to: 1; duration: 1300; easing.type: Easing.OutBack }
        }

        // Un reflet qui tourne autour du medaillon tant que le bureau se prepare.
        Canvas {
            id: anneau
            anchors.centerIn: parent
            width: parent.width * 1.14
            height: width
            opacity: 0
            onPaint: {
                var c = getContext("2d"), r = width / 2
                c.lineCap = "round"
                c.lineWidth = Math.max(2, width * 0.008)
                for (var i = 0; i < 40; i++) {
                    c.strokeStyle = "rgba(190,250,235," + (i / 40) * 0.9 + ")"
                    c.beginPath()
                    c.arc(r, r, r - c.lineWidth, i * 0.05, i * 0.05 + 0.055)
                    c.stroke()
                }
            }
            OpacityAnimator { target: anneau; running: eclosion.lancee; from: 0; to: 1; duration: 1500; easing.type: Easing.InQuart }
            RotationAnimator { target: anneau; running: eclosion.lancee; from: 0; to: 360; duration: 1900; loops: Animation.Infinite }
        }
    }

    SequentialAnimation {
        id: sortie
        ParallelAnimation {
            NumberAnimation { target: eclosion; property: "opacity"; to: 0; duration: 650; easing.type: Easing.InOutQuad }
            NumberAnimation { target: centre; property: "scale"; to: 1.3; duration: 650; easing.type: Easing.InCubic }
        }
        ScriptAction { script: eclosion.close() }
    }

    // Jamais de rideau qui reste : un clic, ou douze secondes au pire.
    TapHandler { onTapped: eclosion.partir() }
    Timer { interval: 40000; running: true; onTriggered: eclosion.partir() }
}
