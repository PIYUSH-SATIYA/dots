import QtQuick
import "../services"

// Border-free tonal workspace tile: subtle surface lift separates cells without
// drawing box lines or grid cages.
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

	Rectangle {
		anchors.fill: parent
		radius: UiPrefs.radiusControl
		color: root.selected
			? UiPrefs.surfaceSelected
			: root.current
				? Qt.alpha(Colors.accent, 0.09)
				: (root.total > 0 ? UiPrefs.surface : UiPrefs.surfaceSubtle)

		Behavior on color {
			ColorAnimation {
				duration: UiPrefs.animDuration(100)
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

	Item {
		id: cellHeader

		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			leftMargin: 16
			rightMargin: 16
			topMargin: 14
		}
		height: 30

		Text {
			anchors.left: parent.left
			anchors.verticalCenter: parent.verticalCenter
			text: root.workspaceId === 10 ? "0" : String(root.workspaceId)
			color: root.selected || root.current
				? Colors.accent
				: (root.total > 0 ? Colors.foreground : Qt.alpha(Colors.foreground, 0.34))
			font.family: UiPrefs.displayFont
			font.pixelSize: 22
			font.weight: Font.Bold
		}

		Text {
			anchors.right: parent.right
			anchors.verticalCenter: parent.verticalCenter
			text: root.current
				? "Current"
				: (root.total > 0 ? (root.total + (root.total === 1 ? " window" : " windows")) : "Empty")
			color: root.current
				? Colors.accent
				: (root.total > 0 ? Qt.alpha(Colors.foreground, 0.48) : Qt.alpha(Colors.foreground, 0.24))
			font.family: UiPrefs.font
			font.pixelSize: 11
			font.weight: root.current ? Font.Medium : Font.Normal
		}
	}

	// Clean tonal window schematic — no border boxes.
	Rectangle {
		id: mapFrame

		anchors {
			left: parent.left
			right: parent.right
			top: cellHeader.bottom
			leftMargin: 16
			rightMargin: 16
			topMargin: 10
		}
		height: Math.min(width * root.monitorHeight / Math.max(1, root.monitorWidth), root.height * 0.42)
		radius: UiPrefs.radiusSmall
		color: Qt.alpha(Colors.background, root.total > 0 ? 0.36 : 0.16)

		Repeater {
			model: root.windows

			delegate: Rectangle {
				id: mapWindow

				required property var modelData

				x: modelData.x / root.monitorWidth * mapFrame.width + 2
				y: modelData.y / root.monitorHeight * mapFrame.height + 2
				width: Math.max(4, modelData.width / root.monitorWidth * mapFrame.width - 4)
				height: Math.max(4, modelData.height / root.monitorHeight * mapFrame.height - 4)
				radius: 4
				color: mapMouse.containsMouse
					? UiPrefs.surfaceSelected
					: Qt.alpha(Colors.foreground, 0.10)

				Text {
					anchors {
						left: parent.left
						top: parent.top
						leftMargin: 6
						topMargin: 4
					}
					visible: mapWindow.width > 46 && mapWindow.height > 18
					text: String(modelData.appClass || "window")
					width: Math.max(0, mapWindow.width - 12)
					elide: Text.ElideRight
					color: Colors.accent
					font.family: UiPrefs.font
					font.pixelSize: 9
					font.weight: Font.DemiBold
				}

				Text {
					anchors {
						left: parent.left
						right: parent.right
						top: parent.top
						leftMargin: 6
						rightMargin: 6
						topMargin: 17
					}
					visible: mapWindow.width > 100 && mapWindow.height > 40
					text: modelData.title || ""
					elide: Text.ElideRight
					color: Qt.alpha(Colors.foreground, 0.62)
					font.family: UiPrefs.font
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
			top: mapFrame.bottom
			leftMargin: 16
			rightMargin: 16
			topMargin: 10
		}
		spacing: 4

		Repeater {
			model: root.cards

			delegate: Rectangle {
				id: row

				required property var modelData
				required property int index

				width: parent.width
				height: 26
				radius: 5
				color: cardMouse.containsMouse ? UiPrefs.surfaceHover : "transparent"

				Text {
					id: cardClass

					anchors {
						left: parent.left
						leftMargin: 6
						verticalCenter: parent.verticalCenter
					}
					width: 82
					text: String(modelData.appClass || "win")
					elide: Text.ElideRight
					color: Qt.alpha(Colors.accent, 0.9)
					font.family: UiPrefs.font
					font.pixelSize: 10
					font.weight: Font.DemiBold
				}

				Text {
					anchors {
						left: cardClass.right
						right: parent.right
						verticalCenter: parent.verticalCenter
						leftMargin: 6
						rightMargin: 6
					}
					text: modelData.title || modelData.appClass
					elide: Text.ElideRight
					color: Qt.alpha(Colors.foreground, 0.84)
					font.family: UiPrefs.font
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
			leftPadding: 6
			topPadding: 2
			text: "+" + (root.total - root.cards.length) + " more"
			color: Qt.alpha(Colors.foreground, 0.38)
			font.family: UiPrefs.font
			font.pixelSize: 10
		}
	}
}
