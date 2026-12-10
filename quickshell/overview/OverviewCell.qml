import QtQuick
import "../services"

// One workspace in the overview grid: its number, its window count, and up to
// five window cards. Cards are honest text rows (class + title) rather than
// fake icons, which fits the rest of this shell and costs nothing to draw.
Item {
	id: root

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

	readonly property color numberColor: root.selected || root.current
		? Colors.accent
		: Qt.alpha(Colors.foreground, 0.72)

	Rectangle {
		anchors.fill: parent
		radius: 14
		color: root.selected
			? Qt.alpha(Colors.accent, 0.15)
			: root.current
				? Qt.alpha(Colors.accent, 0.08)
				: root.total > 0
					? Qt.alpha(Colors.color0, 0.4)
					: Qt.alpha(Colors.color0, 0.26)

		Behavior on color {
			ColorAnimation {
				duration: 90
			}
		}
	}

	// Declared before the cards so the cards sit above it and keep their own
	// clicks; plain text lets clicks fall through to the cell.
	MouseArea {
		id: cellMouse

		anchors.fill: parent
		hoverEnabled: true
		cursorShape: Qt.PointingHandCursor
		onClicked: root.activated()
	}

	Text {
		anchors {
			left: parent.left
			top: parent.top
			leftMargin: 16
			topMargin: 13
		}
		text: root.workspaceId === 10 ? "0" : String(root.workspaceId)
		color: root.numberColor
		font.family: "CaskaydiaCove Nerd Font Propo"
		font.pixelSize: 17
		font.weight: Font.DemiBold
	}

	Text {
		anchors {
			right: parent.right
			top: parent.top
			rightMargin: 16
			topMargin: 17
		}
		text: root.total > 0 ? String(root.total) : "empty"
		color: root.total > 0
			? Qt.alpha(Colors.foreground, 0.45)
			: Qt.alpha(Colors.foreground, 0.26)
		font.family: "CaskaydiaCove Nerd Font Propo"
		font.pixelSize: 10
		font.weight: Font.Medium
	}

	// A schematic of the tiling layout, not a screenshot: rectangles are the
	// real window geometry scaled to the cell. It costs no capture and still
	// answers "how is this workspace arranged?" at a glance.
	Item {
		id: map

		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			leftMargin: 16
			rightMargin: 16
			topMargin: 44
		}
		height: Math.min(width * root.monitorHeight / Math.max(1, root.monitorWidth), root.height * 0.44)

		Repeater {
			model: root.windows

			delegate: Rectangle {
				id: mapWindow

				required property var modelData

				x: modelData.x / root.monitorWidth * map.width + 0.5
				y: modelData.y / root.monitorHeight * map.height + 0.5
				width: Math.max(3, modelData.width / root.monitorWidth * map.width - 1)
				height: Math.max(3, modelData.height / root.monitorHeight * map.height - 1)
				radius: 2
				color: mapMouse.containsMouse
					? Qt.alpha(Colors.foreground, 0.12)
					: Qt.alpha(Colors.foreground, 0.06)

				Behavior on color {
					ColorAnimation {
						duration: 80
					}
				}

				Text {
					anchors {
						left: parent.left
						top: parent.top
						leftMargin: 5
						topMargin: 3
					}
					visible: mapWindow.width > 46 && mapWindow.height > 18
					text: String(modelData.appClass || "window").toUpperCase()
					width: Math.max(0, mapWindow.width - 10)
					elide: Text.ElideRight
					color: Qt.alpha(Colors.accent, 0.8)
					font.family: "CaskaydiaCove Nerd Font Propo"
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
						topMargin: 16
					}
					visible: mapWindow.width > 110 && mapWindow.height > 44
					text: modelData.title || ""
					elide: Text.ElideRight
					color: Qt.alpha(Colors.foreground, 0.55)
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

	Column {
		anchors {
			left: parent.left
			right: parent.right
			top: map.bottom
			leftMargin: 16
			rightMargin: 16
			topMargin: 10
		}
		spacing: 6

		Repeater {
			model: root.cards

			delegate: Rectangle {
				id: card

				required property var modelData

				width: parent.width
				height: 30
				radius: 7
				color: cardMouse.containsMouse
					? Qt.alpha(Colors.foreground, 0.11)
					: Qt.alpha(Colors.foreground, 0.06)

				Behavior on color {
					ColorAnimation {
						duration: 80
					}
				}

				Text {
					id: cardClass

					anchors {
						left: parent.left
						verticalCenter: parent.verticalCenter
						leftMargin: 9
					}
					width: 58
					text: String(modelData.appClass || "window").toUpperCase()
					elide: Text.ElideRight
					color: Qt.alpha(Colors.accent, 0.85)
					font.family: "CaskaydiaCove Nerd Font Propo"
					font.pixelSize: 9
					font.weight: Font.DemiBold
					font.letterSpacing: 0.5
				}

				Text {
					anchors {
						left: cardClass.right
						right: parent.right
						verticalCenter: parent.verticalCenter
						leftMargin: 8
						rightMargin: 9
					}
					text: modelData.title || modelData.appClass
					elide: Text.ElideRight
					color: Qt.alpha(Colors.foreground, 0.86)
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
			text: "+" + (root.total - root.cards.length) + " more"
			color: Qt.alpha(Colors.foreground, 0.35)
			font.family: "CaskaydiaCove Nerd Font Propo"
			font.pixelSize: 10
			font.weight: Font.Medium
			leftPadding: 9
		}
	}
}
