import QtQuick
import Quickshell.Services.Mpris
import "../services"

// Tonal border-free media card for the control panel.
Item {
	id: root

	readonly property var player: {
		const players = Mpris.players.values
		for (const entry of players) {
			if (entry.isPlaying)
				return entry
		}
		return players.length > 0 ? players[0] : null
	}

	visible: root.player !== null
	implicitHeight: root.visible ? 76 : 0
	height: implicitHeight

	Rectangle {
		anchors {
			fill: parent
			leftMargin: 16
			rightMargin: 16
			topMargin: 4
			bottomMargin: 4
		}
		radius: 8
		color: UiPrefs.surfaceRaised

		Row {
			anchors {
				fill: parent
				leftMargin: 10
				rightMargin: 12
			}
			spacing: 12

			Item {
				width: 48
				height: 48
				anchors.verticalCenter: parent.verticalCenter

				Image {
					id: artwork

					anchors.fill: parent
					source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
					fillMode: Image.PreserveAspectCrop
					asynchronous: true
					cache: true
					clip: true
					visible: source !== ""
				}

				Rectangle {
					anchors.fill: parent
					visible: artwork.source === ""
					radius: 6
					color: Qt.alpha(Colors.foreground, 0.07)

					Text {
						anchors.centerIn: parent
						text: "󰎆"
						color: Qt.alpha(Colors.foreground, 0.45)
						font.family: UiPrefs.iconFont
						font.pixelSize: 20
					}
				}
			}

			Column {
				width: parent.width - 48 - 72 - 24
				anchors.verticalCenter: parent.verticalCenter
				spacing: 2

				Text {
					width: parent.width
					text: root.player ? (root.player.trackTitle || "Unknown Title") : ""
					color: Colors.foreground
					elide: Text.ElideRight
					textFormat: Text.PlainText
					font.family: UiPrefs.displayFont
					font.pixelSize: 13
					font.weight: Font.DemiBold
				}

				Text {
					width: parent.width
					text: root.player ? (root.player.trackArtist || "Unknown Artist") : ""
					color: Qt.alpha(Colors.foreground, 0.56)
					elide: Text.ElideRight
					textFormat: Text.PlainText
					font.family: UiPrefs.font
					font.pixelSize: 11
				}
			}

			Row {
				width: 72
				anchors.verticalCenter: parent.verticalCenter
				spacing: 4

				Item {
					width: 20
					height: 24

					Text {
						anchors.centerIn: parent
						text: "󰒮"
						color: previousMouse.containsMouse ? Colors.accent : Qt.alpha(Colors.foreground, 0.72)
						font.family: UiPrefs.iconFont
						font.pixelSize: 16
					}

					MouseArea {
						id: previousMouse

						anchors.fill: parent
						cursorShape: Qt.PointingHandCursor
						hoverEnabled: true
						onClicked: {
							if (root.player)
								root.player.previous()
						}
					}
				}

				Item {
					width: 24
					height: 24

					Text {
						anchors.centerIn: parent
						text: root.player && root.player.isPlaying ? "󰏤" : "󰐊"
						color: playMouse.containsMouse ? Colors.accent : Colors.foreground
						font.family: UiPrefs.iconFont
						font.pixelSize: 19
					}

					MouseArea {
						id: playMouse

						anchors.fill: parent
						cursorShape: Qt.PointingHandCursor
						hoverEnabled: true
						onClicked: {
							if (root.player)
								root.player.togglePlaying()
						}
					}
				}

				Item {
					width: 20
					height: 24

					Text {
						anchors.centerIn: parent
						text: "󰒭"
						color: nextMouse.containsMouse ? Colors.accent : Qt.alpha(Colors.foreground, 0.72)
						font.family: UiPrefs.iconFont
						font.pixelSize: 16
					}

					MouseArea {
						id: nextMouse

						anchors.fill: parent
						cursorShape: Qt.PointingHandCursor
						hoverEnabled: true
						onClicked: {
							if (root.player)
								root.player.next()
						}
					}
				}
			}
		}
	}
}
