import QtQuick

// L'APERCU D'UN THEME : son fond, une barre des taches esquissee, son nom.
//
// Il montre le theme TEL QU'IL SERAIT — son propre fond, son propre mode, ses
// propres couleurs — et non le theme qu'on regarde : voir Theme.optionsPour.
// Un clic l'applique tout de suite, sans redemarrer quoi que ce soit.
Item {
    id: carte

    property string cle: "constellation"
    property string nom: ""
    property string detail: ""
    readonly property bool courante: Theme.nom === cle

    signal choisie()

    implicitWidth: 156
    implicitHeight: 118

    Item {
        id: apercu
        width: parent.width
        height: Math.round(width * 9 / 16)
        scale: tap.pressed ? 0.97 : (survol.hovered ? 1.02 : 1.0)
        Behavior on scale { NumberAnimation { duration: Theme.dureeRapide; easing.type: Theme.courbe } }

        Rectangle {
            id: cadre
            anchors.fill: parent
            radius: 8
            color: "#000000"
        }

        FondEcran {
            anchors.fill: parent
            anchors.margins: 1
            fondId: Theme.fondPour(carte.cle)
            theme: carte.cle
            options: Theme.optionsPour(carte.cle)
        }

        // LA BARRE, ESQUISSEE — c'est elle, plus que le fond, qui dit quel
        // systeme on regarde.
        // Arcade porte la barre de Constellation : c'est le meme bureau.
        Rectangle {
            visible: carte.cle === "constellation" || carte.cle === "arcade"
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            anchors.left: parent.left; anchors.right: parent.right
            anchors.leftMargin: 1; anchors.rightMargin: 1
            height: 9
            color: Qt.rgba(12 / 255, 12 / 255, 20 / 255, 0.95)
            Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: 5; height: 5; radius: 2.5; color: "#ffffff" }
            Repeater {
                model: 3
                delegate: Rectangle {
                    required property int index
                    x: 14 + index * 8; anchors.verticalCenter: parent.verticalCenter
                    width: 5; height: 5; radius: 2.5; color: "transparent"
                    border.width: 1; border.color: ["#ff4d4d", "#4da6ff", "#4dff88"][index]
                }
            }
        }
        // ARCADE : le vaisseau aux quatre couleurs et son tir vers une etoile,
        // peints une fois.
        Canvas {
            visible: carte.cle === "arcade"
            anchors.fill: parent
            anchors.margins: 1
            onPaint: {
                var g = getContext("2d");
                g.reset();
                var w = width, h = height;
                var sx = w * 0.30, sy = h * 0.62;
                g.save();
                g.translate(sx, sy);
                g.rotate(0.62);
                g.scale(0.42, 0.42);
                g.translate(-18, -22);
                g.beginPath();
                g.moveTo(18, 1); g.lineTo(33, 39); g.lineTo(18, 31); g.lineTo(3, 39);
                g.closePath();
                g.fillStyle = "#eef0f6";
                g.fill();
                g.beginPath(); g.moveTo(3, 39); g.lineTo(8.9, 24); g.lineTo(12, 34.2); g.closePath();
                g.fillStyle = "#ff4d4d"; g.fill();
                g.beginPath(); g.moveTo(33, 39); g.lineTo(27.1, 24); g.lineTo(24, 34.2); g.closePath();
                g.fillStyle = "#4da6ff"; g.fill();
                g.beginPath(); g.arc(18, 17, 3.4, 0, 6.2832);
                g.fillStyle = "#4dff88"; g.fill();
                g.restore();
                // Le tir, puis l'etoile qu'il touche.
                var tx = w * 0.66, ty = h * 0.30;
                // En pointilles poses a la main : setLineDash n'est pas une
                // promesse du Canvas de Qt Quick.
                g.fillStyle = "rgba(127,212,255,0.9)";
                var x0 = sx + 6, y0 = sy - 7, x1 = tx - 6, y1 = ty + 5;
                for (var k = 0; k <= 6; k++) {
                    var t = k / 6;
                    g.beginPath();
                    g.arc(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 1.1, 0, 6.2832);
                    g.fill();
                }
                g.strokeStyle = "#ffd24d";
                g.lineWidth = 1.5;
                g.beginPath(); g.arc(tx, ty, 6, 0, 6.2832); g.stroke();
                g.beginPath(); g.arc(tx, ty, 10, 0, 6.2832);
                g.strokeStyle = "rgba(255,210,77,0.35)"; g.stroke();
            }
        }
        Rectangle {
            visible: carte.cle === "windows"
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 1
            anchors.left: parent.left; anchors.right: parent.right
            anchors.leftMargin: 1; anchors.rightMargin: 1
            height: 9
            color: Theme.sombrePour("windows") ? Qt.rgba(0.13, 0.13, 0.13, 0.9) : Qt.rgba(0.95, 0.95, 0.95, 0.9)
            Row {
                anchors.centerIn: parent
                spacing: 3
                Repeater {
                    model: 5
                    delegate: Rectangle {
                        required property int index
                        width: 5; height: 5; radius: 1
                        color: index === 0 ? Theme.optionsPour("windows").accent
                                           : (Theme.sombrePour("windows") ? "#9a9a9a" : "#6a6a6a")
                    }
                }
            }
        }
        Rectangle {
            visible: carte.cle === "android"
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            anchors.horizontalCenter: parent.horizontalCenter
            width: 46; height: 8; radius: 4
            color: Theme.sombrePour("android") ? Qt.rgba(0.15, 0.15, 0.17, 0.9) : Qt.rgba(0.95, 0.94, 0.97, 0.9)
            Row {
                anchors.centerIn: parent
                spacing: 3
                Repeater {
                    model: 5
                    delegate: Rectangle {
                        width: 4; height: 4; radius: 2
                        color: Theme.optionsPour("android").graine
                    }
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 8
            color: "transparent"
            border.width: carte.courante ? 2 : 1
            border.color: carte.courante ? (Theme.estConstellation ? Theme.texte : Theme.accent)
                                         : Theme.bord
        }
    }

    Text {
        anchors.top: apercu.bottom
        anchors.topMargin: 6
        anchors.left: parent.left
        width: parent.width
        text: carte.nom
        color: carte.courante ? Theme.texte : Theme.texte2
        font.family: Theme.police
        font.pixelSize: 12
        font.weight: carte.courante ? Font.DemiBold : Font.Normal
        elide: Text.ElideRight
    }
    Text {
        anchors.top: apercu.bottom
        anchors.topMargin: 22
        anchors.left: parent.left
        width: parent.width
        text: carte.detail
        color: Theme.texte3
        font.family: Theme.police
        font.pixelSize: 10
        elide: Text.ElideRight
    }

    HoverHandler { id: survol; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: carte.choisie() }
}
