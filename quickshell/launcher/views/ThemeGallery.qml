import QtQuick
import "../../services"

// Wallpaper-led theme gallery. It loads small local previews only while the
// launcher is in Themes mode; applying a tile still uses the normal action.
GridView {
	id: gallery

	property var controller: null

	signal activated(var item)

	model: gallery.controller ? gallery.controller.results : []
	cellWidth: width / 2
	cellHeight: 118
	clip: true
	interactive: true
	boundsBehavior: Flickable.StopAtBounds

	delegate: Item {
		id: tile

		required property var modelData
		required property int index

		readonly property bool selected: gallery.controller !== null && index === gallery.controller.selected
		readonly property bool current: !!modelData.current
		readonly property bool hovered: tileMouse.containsMouse

		width: gallery.cellWidth
		height: gallery.cellHeight

		Rectangle {
			id: art

			anchors.fill: parent
			anchors.margins: 4
			color: Colors.color0
			clip: true

			Image {
				id: wallpaper

				anchors.fill: parent
				source: gallery.controller && gallery.controller.effectiveMode === "themes" && tile.modelData.preview
					? "file://" + tile.modelData.preview
					: ""
				fillMode: Image.PreserveAspectCrop
				asynchronous: true
				sourceSize.width: 400
				sourceSize.height: 120
				scale: tile.hovered ? 1.025 : 1

				Behavior on scale {
					NumberAnimation {
						duration: 140
						easing.type: Easing.OutCubic
					}
				}
			}

			Rectangle {
				anchors {
					left: parent.left
					right: parent.right
					bottom: parent.bottom
				}
				height: 44
				gradient: Gradient {
					GradientStop { position: 0; color: "transparent" }
					GradientStop { position: 1; color: Qt.alpha(Colors.background, 0.94) }
				}
			}

			Text {
				anchors {
					left: parent.left
					bottom: parent.bottom
					leftMargin: 10
					bottomMargin: tile.modelData.subtitle ? 21 : 7
				}
				text: tile.modelData.name || "Theme"
				color: Colors.foreground
				font.family: Tui.font
				font.pixelSize: 12
				font.weight: Font.DemiBold
			}

			Text {
				anchors {
					left: parent.left
					bottom: parent.bottom
					leftMargin: 10
					bottomMargin: 6
				}
				visible: !!tile.modelData.subtitle
				text: tile.modelData.subtitle || ""
				color: Qt.alpha(Colors.foreground, 0.72)
				font.family: Tui.font
				font.pixelSize: 9
			}

			Rectangle {
				anchors {
					right: parent.right
					top: parent.top
					rightMargin: 7
					topMargin: 7
				}
				width: status.implicitWidth + 12
				height: 20
				color: Qt.alpha(Colors.background, 0.82)

				Text {
					id: status

					anchors.centerIn: parent
					text: tile.current ? "current" : (tile.modelData.action === "dynamic" ? "auto" : "sample")
					color: tile.current ? Colors.accent : Qt.alpha(Colors.foreground, 0.72)
					font.family: Tui.font
					font.pixelSize: 9
					font.weight: Font.DemiBold
					font.letterSpacing: 0.3
				}
			}

			Rectangle {
				anchors {
					left: parent.left
					right: parent.right
					bottom: parent.bottom
				}
				height: tile.selected ? 2 : 0
				color: Colors.accent
			}

			Rectangle {
				anchors.fill: parent
				color: Qt.alpha(Colors.accent, tile.selected ? 0.07 : 0)
			}
		}

		MouseArea {
			id: tileMouse

			anchors.fill: parent
			hoverEnabled: true
			cursorShape: Qt.PointingHandCursor
			onClicked: gallery.activated(tile.modelData)
		}
	}
}
