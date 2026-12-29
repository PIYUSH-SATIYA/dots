import QtQuick
import "../../services"

// Cinematic Wallpaper stage: large hero preview of the selected wallpaper on
// top, smooth horizontal filmstrip of tiny cached thumbnails along the bottom.
// Uses far less memory than a giant multi-row image grid and feels intentional.
Item {
	id: root

	property var controller: null
	signal activated(var item)

	readonly property var items: root.controller && root.controller.effectiveMode === "wallpapers"
		? root.controller.results
		: []
	readonly property var selectedItem: root.controller && root.controller.effectiveMode === "wallpapers"
		? root.controller.selectedItem
		: null
	readonly property string heroSource: {
		if (!root.selectedItem)
			return ""
		const path = root.selectedItem.preview || root.selectedItem.arg || ""
		return String(path).startsWith("/") ? ("file://" + path) : ""
	}

	function positionViewAtIndex(index, mode) {
		filmstrip.positionViewAtIndex(index, mode)
	}

	Column {
		anchors.fill: parent
		spacing: 12

		// ── Large hero preview ──────────────────────────────────────────────
		Rectangle {
			id: hero

			width: parent.width
			height: Math.max(200, parent.height - filmstrip.height - 12)
			radius: 12
			color: UiPrefs.surfaceRaised
			clip: true

			Image {
				anchors.fill: parent
				source: root.heroSource
				fillMode: Image.PreserveAspectCrop
				asynchronous: true
				cache: true
				sourceSize.width: 1120
				sourceSize.height: 630
			}

			// Minimal quiet caption pill in bottom-left corner of the hero.
			Rectangle {
				visible: root.selectedItem !== null
				anchors {
					left: parent.left
					bottom: parent.bottom
					margins: 14
				}
				width: Math.min(parent.width - 28, heroCaption.implicitWidth + 24)
				height: 30
				radius: 8
				color: Qt.alpha(Colors.background, 0.86)

				Text {
					id: heroCaption

					anchors.centerIn: parent
					text: root.selectedItem
						? ((root.selectedItem.name || "Wallpaper") + "  ·  Enter to apply")
						: ""
					color: Colors.foreground
					font.family: UiPrefs.font
					font.pixelSize: 12
					font.weight: Font.Medium
				}
			}

			MouseArea {
				anchors.fill: parent
				cursorShape: Qt.PointingHandCursor
				onClicked: {
					if (root.selectedItem)
						root.activated(root.selectedItem)
				}
			}
		}

		// ── Compact horizontal filmstrip ────────────────────────────────────
		ListView {
			id: filmstrip

			width: parent.width
			height: 112
			orientation: ListView.Horizontal
			model: root.items
			spacing: 10
			clip: true
			cacheBuffer: 2400
			boundsBehavior: Flickable.StopAtBounds

			delegate: Item {
				id: tile

				required property var modelData
				required property int index

				readonly property bool selected: root.controller !== null && index === root.controller.selected
				readonly property string thumbSource: {
					if (!tile.modelData)
						return ""
					const path = tile.modelData.thumb || tile.modelData.arg || ""
					return String(path).startsWith("/") ? ("file://" + path) : ""
				}

				width: 184
				height: filmstrip.height

				Rectangle {
					anchors.fill: parent
					radius: 8
					color: tile.selected ? UiPrefs.surfaceSelected : UiPrefs.surfaceRaised
					clip: true

					Image {
						anchors.fill: parent
						anchors.margins: tile.selected ? 2 : 0
						source: tile.thumbSource
						fillMode: Image.PreserveAspectCrop
						asynchronous: true
						cache: true
						sourceSize.width: 368
						sourceSize.height: 224
						opacity: tile.selected || tileMouse.containsMouse ? 1 : 0.68
					}
				}

				Rectangle {
					visible: tile.selected
					anchors {
						bottom: parent.bottom
						horizontalCenter: parent.horizontalCenter
						bottomMargin: 6
					}
					width: 30
					height: 2.5
					radius: 1.25
					color: Colors.accent
				}

				MouseArea {
					id: tileMouse

					anchors.fill: parent
					hoverEnabled: true
					cursorShape: Qt.PointingHandCursor
					onClicked: root.activated(tile.modelData)
				}
			}
		}
	}
}
