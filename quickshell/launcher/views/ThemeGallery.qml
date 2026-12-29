import QtQuick
import "../../services"

// Cinematic Theme stage: big Hero wallpaper preview of the selected theme above
// a sleek horizontal filmstrip of all available themes.
Item {
	id: root

	property var controller: null
	signal activated(var item)

	readonly property var items: root.controller && root.controller.effectiveMode === "themes"
		? root.controller.results
		: []
	readonly property var selectedItem: root.controller && root.controller.effectiveMode === "themes"
		? root.controller.selectedItem
		: null
	readonly property string heroSource: root.selectedItem && root.selectedItem.preview
		? "file://" + root.selectedItem.preview
		: ""

	function positionViewAtIndex(index, mode) {
		filmstrip.positionViewAtIndex(index, mode)
	}

	Column {
		anchors.fill: parent
		spacing: 12

		// ── Large theme preview stage ───────────────────────────────────────
		Rectangle {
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

			Rectangle {
				visible: root.selectedItem !== null
				anchors {
					left: parent.left
					bottom: parent.bottom
					margins: 16
				}
				width: Math.min(parent.width - 32, Math.max(heroMeta.implicitWidth + 32, 220))
				height: 54
				radius: 10
				color: Qt.alpha(Colors.background, 0.88)

				Column {
					id: heroMeta

					anchors {
						left: parent.left
						leftMargin: 16
						verticalCenter: parent.verticalCenter
					}
					spacing: 1

					Text {
						text: root.selectedItem ? (root.selectedItem.name || "Theme") : ""
						color: Colors.foreground
						font.family: UiPrefs.displayFont
						font.pixelSize: 16
						font.weight: Font.Bold
					}

					Text {
						text: root.selectedItem && root.selectedItem.current
							? "Active theme"
							: "Enter to apply theme"
						color: root.selectedItem && root.selectedItem.current
							? Colors.accent
							: Qt.alpha(Colors.foreground, 0.62)
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.Medium
					}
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

		// ── Horizontal theme filmstrip ──────────────────────────────────────
		ListView {
			id: filmstrip

			width: parent.width
			height: 116
			orientation: ListView.Horizontal
			model: root.items
			spacing: 10
			clip: true
			cacheBuffer: 1600
			boundsBehavior: Flickable.StopAtBounds

			delegate: Item {
				id: tile

				required property var modelData
				required property int index

				readonly property bool selected: root.controller !== null && index === root.controller.selected
				readonly property bool current: !!(modelData && modelData.current)
				readonly property string thumbSource: {
					if (!tile.modelData)
						return ""
					const path = tile.modelData.thumb || tile.modelData.preview || ""
					return String(path).startsWith("/") ? ("file://" + path) : ""
				}

				width: 148
				height: filmstrip.height

				Rectangle {
					anchors.fill: parent
					radius: 8
					color: tile.selected
						? UiPrefs.surfaceSelected
						: (tileMouse.containsMouse ? UiPrefs.surfaceHover : UiPrefs.surfaceRaised)
					clip: true

					Column {
						anchors.fill: parent
						spacing: 0

						Image {
							width: parent.width
							height: parent.height - 32
							source: tile.thumbSource
							fillMode: Image.PreserveAspectCrop
							asynchronous: true
							cache: true
							sourceSize.width: 368
							sourceSize.height: 224
							opacity: tile.selected || tileMouse.containsMouse ? 1 : 0.72
						}

						Item {
							width: parent.width
							height: 32

							Text {
								anchors {
									left: parent.left
									right: dot.left
									leftMargin: 10
									rightMargin: 6
									verticalCenter: parent.verticalCenter
								}
								text: tile.modelData.name || "Theme"
								color: tile.selected ? Colors.foreground : Qt.alpha(Colors.foreground, 0.80)
								elide: Text.ElideRight
								font.family: UiPrefs.font
								font.pixelSize: 11
								font.weight: tile.selected ? Font.DemiBold : Font.Medium
							}

							Rectangle {
								id: dot

								visible: tile.current
								anchors {
									right: parent.right
									rightMargin: 10
									verticalCenter: parent.verticalCenter
								}
								width: 6
								height: 6
								radius: 3
								color: Colors.accent
							}
						}
					}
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
