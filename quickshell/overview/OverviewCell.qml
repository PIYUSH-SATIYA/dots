import QtQuick
import "../services"

// Single cell in the architectural workspace blueprint grid: crisp hairlines,
// large editorial numeral, minimal tiling schematic, and flat window rows.
Item {
	id: root

	property int colIndex: 0
	property int rowIndex: 0
	property int workspaceId: 1
	property var windows: []
	property var cards: []
	property int total: 0
	property int monitorWidth: 1920
	property int monitorHeight: 1080
	property bool selected: false
	property bool current: false

	signal activated()
	signal windowActivated(string address)

	// Cell background wash.
	Rectangle {
		anchors.fill: parent
		color: root.selected
			? Qt.alpha(Colors.accent, 0.10)
			: root.current
				? Qt.alpha(Colors.accent, 0.045)
				: "transparent"

		Behavior on color {
			ColorAnimation {
				duration: 100
				easing.type: Easing.OutCubic
			}
		}
	}

	// Internal grid hairlines.
	Rectangle {
		visible: root.colIndex > 0
		anchors {
			left: parent.left
			top: parent.top
			bottom: parent.bottom
		}
		width: 1
		color: Qt.alpha(Colors.foreground, 0.10)
	}

	Rectangle {
		visible: root.rowIndex > 0
		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
		}
		height: 1
		color: Qt.alpha(Colors.foreground, 0.10)
	}

	// Crisp top accent rail for selection / current workspace.
	Rectangle {
		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
		}
		height: 2
		color: Colors.accent
		opacity: root.selected ? 1 : (root.current ? 0.45 : 0)

		Behavior on opacity {
			NumberAnimation {
				duration: 110
				easing.type: Easing.OutCubic
			}
		}
	}

	MouseArea {
		id: cellMouse

		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: root.activated()
	}

	// Top metadata row: editorial numeral + count / active tag.
	Item {
		id: cellHeader

		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			leftMargin: 18
			rightMargin: 18
			topMargin: 14
		}
		height: 36

		Text {
			anchors.left: parent.left
			anchors.verticalCenter: parent.verticalCenter
			text: root.workspaceId === 10 ? "00" : String(root.workspaceId).padStart(2, "0")
			color: root.selected || root.current
				? Colors.accent
				: (root.total > 0 ? Colors.foreground : Qt.alpha(Colors.foreground, 0.34))
			font.family: "CaskaydiaCove Nerd Font Propo"
			font.pixelSize: 28
			font.weight: Font.Bold
		}

		Column {
			anchors.right: parent.right
			anchors.verticalCenter: parent.verticalCenter
			spacing: 1

			Text {
				anchors.right: parent.right
				visible: root.current
				text: "CURRENT"
				color: Colors.accent
				font.family: "CaskaydiaCove Nerd Font Mono"
				font.pixelSize: 9
				font.weight: Font.DemiBold
				font.letterSpacing: 1.0
			}

			Text {
				anchors.right: parent.right
				text: root.total > 0 ? (root.total + (root.total === 1 ? " WIN" : " WINS")) : "EMPTY"
				color: root.total > 0
					? Qt.alpha(Colors.foreground, 0.48)
					: Qt.alpha(Colors.foreground, 0.22)
				font.family: "CaskaydiaCove Nerd Font Mono"
				font.pixelSize: 9
				font.weight: Font.DemiBold
				font.letterSpacing: 0.8
			}
		}
	}

	// Schematic tiling map: sharp hairline rectangles showing real window geometry.
	Rectangle {
		id: mapFrame

		anchors {
			left: parent.left
			right: parent.right
			top: cellHeader.bottom
			leftMargin: 18
			rightMargin: 18
			topMargin: 12
		}
		height: Math.min(width * root.monitorHeight / Math.max(1, root.monitorWidth), root.height * 0.42)
		color: Qt.alpha(Colors.background, root.total > 0 ? 0.32 : 0.14)
		border.width: 1
		border.color: Qt.alpha(Colors.foreground, 0.08)

		Repeater {
			model: root.windows

			delegate: Rectangle {
				id: mapWindow

				required property var modelData

				x: modelData.x / root.monitorWidth * mapFrame.width + 0.5
				y: modelData.y / root.monitorHeight * mapFrame.height + 0.5
				width: Math.max(4, modelData.width / root.monitorWidth * mapFrame.width - 1)
				height: Math.max(4, modelData.height / root.monitorHeight * mapFrame.height - 1)
				color: mapMouse.containsMouse
					? Qt.alpha(Colors.accent, 0.18)
					: Qt.alpha(Colors.foreground, 0.07)
				border.width: 1
				border.color: mapMouse.containsMouse
					? Colors.accent
					: Qt.alpha(Colors.foreground, 0.20)

				Text {
					anchors {
						left: parent.left
						top: parent.top
						leftMargin: 5
						topMargin: 3
					}
					visible: mapWindow.width > 42 && mapWindow.height > 16
					text: String(modelData.appClass || "window").toUpperCase()
					width: Math.max(0, mapWindow.width - 10)
					elide: Text.ElideRight
					color: Colors.accent
					font.family: "CaskaydiaCove Nerd Font Mono"
					font.pixelSize: 8
					font.weight: Font.DemiBold
					font.letterSpacing: 0.4
				}

				Text {
					anchors {
						left: parent.left
						right: parent.right
						top: parent.top
						leftMargin: 5
						rightMargin: 5
						topMargin: 15
					}
					visible: mapWindow.width > 100 && mapWindow.height > 40
					text: modelData.title || ""
					elide: Text.ElideRight
					color: Qt.alpha(Colors.foreground, 0.58)
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 9
				}

				MouseArea {
					id: mapMouse

					anchors.fill: parent
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onClicked: root.windowActivated(modelData.address)
				}
			}
		}
	}

	// Flat hairline window list rows (no nested rounded pills).
	Column {
		anchors {
			left: parent.left
			right: parent.right
			top: mapFrame.bottom
			leftMargin: 18
			rightMargin: 18
			topMargin: 12
		}
		spacing: 0

		Repeater {
			model: root.cards

			delegate: Item {
				id: row

				required property var modelData
				required property int index

				width: parent.width
				height: 28

				Rectangle {
					anchors.fill: parent
					color: cardMouse.containsMouse ? Qt.alpha(Colors.foreground, 0.06) : "transparent"
				}

				Rectangle {
					anchors {
						left: parent.left
						right: parent.right
						bottom: parent.bottom
					}
					height: 1
					color: Qt.alpha(Colors.foreground, 0.06)
				}

				Text {
					id: cardClass

					anchors {
						left: parent.left
						verticalCenter: parent.verticalCenter
					}
					width: 72
					text: String(modelData.appClass || "win").toUpperCase()
					elide: Text.ElideRight
					color: Qt.alpha(Colors.accent, 0.85)
					font.family: "CaskaydiaCove Nerd Font Mono"
					font.pixelSize: 9
					font.weight: Font.DemiBold
					font.letterSpacing: 0.6
				}

				Text {
					anchors {
						left: cardClass.right
						right: parent.right
						verticalCenter: parent.verticalCenter
						leftMargin: 8
					}
					text: modelData.title || modelData.appClass
					elide: Text.ElideRight
					color: Qt.alpha(Colors.foreground, 0.82)
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 11
				}

				MouseArea {
					id: cardMouse

					anchors.fill: parent
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onClicked: root.windowActivated(modelData.address)
				}
			}
		}

		Text {
			visible: root.total > root.cards.length
			topPadding: 6
			text: "+" + (root.total - root.cards.length) + " more"
			color: Qt.alpha(Colors.foreground, 0.34)
			font.family: "CaskaydiaCove Nerd Font Mono"
			font.pixelSize: 9
			font.letterSpacing: 0.4
		}
	}
}
