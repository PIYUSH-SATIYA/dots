import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "views"

// Spotlight Command Deck: a persistent left mode rail makes every launcher mode
// discoverable at a glance; list modes get a live Inspector card; Wallpapers
// and Themes use a cinematic Hero preview above a fast horizontal filmstrip;
// Symbols get a giant glyph preview. Solid calm matte, zero borders, GPU motion.
PanelWindow {
	id: root

	property var controller: null
	property real reveal: 0

	readonly property string activeMode: root.controller ? root.controller.effectiveMode : "apps"
	readonly property bool isListMode: root.activeMode !== "symbols" && root.activeMode !== "wallpapers" && root.activeMode !== "themes" && root.activeMode !== "clipboard"
	readonly property bool isVisualHeroMode: root.activeMode === "wallpapers" || root.activeMode === "themes"
	readonly property var selectedItem: root.controller ? root.controller.selectedItem : null

	readonly property var modeTabs: [
		{ id: "apps", label: "Apps", icon: "󰀻" },
		{ id: "files", label: "Files", icon: "󰈞" },
		{ id: "clipboard", label: "Clipboard", icon: "󰅌" },
		{ id: "wallpapers", label: "Walls", icon: "󰸉" },
		{ id: "themes", label: "Themes", icon: "󰏘" },
		{ id: "keybinds", label: "Keys", icon: "󰌌" },
		{ id: "symbols", label: "Symbols", icon: "󰞅" }
	]

	function focusSearch() {
		if (!root.controller)
			return
		searchField.focusInput()
	}

	function panelWidth(mode) {
		if (mode === "wallpapers") return 1120
		if (mode === "themes") return 1020
		if (mode === "clipboard") return 1040
		if (mode === "symbols") return 760
		return 940
	}

	function panelHeight(mode) {
		if (mode === "wallpapers") return 680
		if (mode === "themes") return 640
		if (mode === "clipboard") return 600
		if (mode === "symbols") return 500
		return 520
	}

	function statusRight() {
		const len = root.controller ? root.controller.results.length : 0
		const pos = len > 0 ? (root.controller.selected + 1) : 0
		return pos + " / " + len
	}

	function itemInitial(item) {
		const name = item && item.name ? String(item.name).trim() : ""
		return name.length > 0 ? name.charAt(0).toUpperCase() : "·"
	}

	function actionVerb(mode) {
		if (mode === "clipboard") return "Copy"
		if (mode === "files") return "Open"
		if (mode === "wallpapers" || mode === "themes") return "Apply"
		if (mode === "symbols") return "Copy glyph"
		if (mode === "calc") return "Copy result"
		if (mode === "windows") return "Focus"
		if (mode === "keybinds") return "Run"
		return "Launch"
	}

	readonly property string clipboardHints: "Enter copy  ·  Ctrl+D delete  ·  Ctrl+Shift+D clear  ·  Ctrl+E edit"
	readonly property real targetWidth: Math.min(root.panelWidth(root.activeMode), width - 64)
	readonly property real targetHeight: Math.min(root.panelHeight(root.activeMode), height - 32)

	visible: LauncherHub.open || root.reveal > 0
	anchors {
		top: true
		bottom: true
		left: true
		right: true
	}
	exclusiveZone: 0
	focusable: true
	aboveWindows: true
	color: "transparent"
	WlrLayershell.namespace: "quickshell-launcher"
	WlrLayershell.layer: WlrLayer.Overlay
	WlrLayershell.keyboardFocus: LauncherHub.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

	NumberAnimation {
		id: revealAnim

		target: root
		property: "reveal"
		easing.type: Easing.OutCubic
	}

	onVisibleChanged: {
		if (LauncherHub.open)
			Qt.callLater(root.focusSearch)
		else if (!visible)
			searchField.unfocus()
	}

	Connections {
		target: LauncherHub

		function onOpenChanged() {
			revealAnim.stop()
			const dur = UiPrefs.animDuration(LauncherHub.open ? 190 : 120)
			if (dur === 0) {
				root.reveal = LauncherHub.open ? 1 : 0
			} else {
				revealAnim.from = root.reveal
				revealAnim.to = LauncherHub.open ? 1 : 0
				revealAnim.duration = dur
				revealAnim.start()
			}

			if (!LauncherHub.open) {
				searchField.text = ""
				searchField.unfocus()
				return
			}

			searchField.text = LauncherHub.query
			Qt.callLater(root.focusSearch)
		}

		function onModeChanged() {
			if (!LauncherHub.open)
				return

			searchField.text = LauncherHub.query
			Qt.callLater(root.focusSearch)
		}

		function onQueryChanged() {
			if (searchField.text !== LauncherHub.query)
				searchField.text = LauncherHub.query
		}
	}

	Connections {
		target: root.controller

		function onSelectedChanged() {
			if (!root.controller)
				return

			const selected = root.controller.selected
			if (selected < 0 || selected >= root.controller.results.length)
				return

			if (root.controller.effectiveMode === "symbols")
				symbolGrid.positionViewAtIndex(selected, GridView.Contain)
			else if (root.controller.effectiveMode === "themes")
				themeGallery.positionViewAtIndex(selected, ListView.Contain)
			else if (root.controller.effectiveMode === "wallpapers")
				wallpaperGrid.positionViewAtIndex(selected, ListView.Contain)
			else
				launcherList.positionViewAtIndex(selected, ListView.Contain)
		}

		function onFocusRequested() {
			Qt.callLater(root.focusSearch)
		}
	}

	Shortcut {
		sequence: "Escape"
		context: Qt.WindowShortcut
		onActivated: root.controller.close()
	}

	Rectangle {
		anchors.fill: parent
		color: Qt.alpha(Colors.background, 0.10 * root.reveal)

		MouseArea {
			anchors.fill: parent
			onClicked: root.controller.close()
		}
	}

	// Solid calm matte deck flush under the bar — GPU Translate + opacity.
	Rectangle {
		id: panel

		anchors.horizontalCenter: parent.horizontalCenter
		y: 0
		width: root.targetWidth
		height: root.targetHeight
		color: UiPrefs.surface
		opacity: root.reveal
		bottomLeftRadius: UiPrefs.radiusSheet
		bottomRightRadius: UiPrefs.radiusSheet

		transform: Translate {
			y: (1 - root.reveal) * -16
		}

		MouseArea {
			anchors.fill: parent
		}

		Row {
			anchors.fill: parent
			spacing: 0

			// ── Left mode rail ──────────────────────────────────────────────
			Rectangle {
				id: modeRail

				width: 132
				height: parent.height
				color: Qt.alpha(Colors.background, 0.28)
				bottomLeftRadius: UiPrefs.radiusSheet

				Column {
					anchors {
						left: parent.left
						right: parent.right
						top: parent.top
						margins: 12
						topMargin: 18
					}
					spacing: 4

					Repeater {
						model: root.modeTabs

						delegate: Rectangle {
							id: tab

							required property var modelData
							readonly property bool active: root.activeMode === modelData.id

							width: parent.width
							height: 36
							radius: 8
							color: tab.active
								? UiPrefs.surfaceSelected
								: (tabMouse.containsMouse ? UiPrefs.surfaceRaised : "transparent")

							Row {
								anchors {
									left: parent.left
									leftMargin: 12
									verticalCenter: parent.verticalCenter
								}
								spacing: 10

								Text {
									anchors.verticalCenter: parent.verticalCenter
									text: tab.modelData.icon
									color: tab.active ? Colors.accent : Qt.alpha(Colors.foreground, 0.48)
									font.family: UiPrefs.iconFont
									font.pixelSize: 13
								}

								Text {
									anchors.verticalCenter: parent.verticalCenter
									text: tab.modelData.label
									color: tab.active ? Colors.foreground : Qt.alpha(Colors.foreground, 0.62)
									font.family: UiPrefs.font
									font.pixelSize: 12
									font.weight: tab.active ? Font.DemiBold : Font.Medium
								}
							}

							MouseArea {
								id: tabMouse

								anchors.fill: parent
								hoverEnabled: true
								cursorShape: Qt.PointingHandCursor
								onClicked: {
									LauncherHub.show(tab.modelData.id)
									Qt.callLater(root.focusSearch)
								}
							}
						}
					}
				}

				Text {
					anchors {
						left: parent.left
						leftMargin: 22
						bottom: parent.bottom
						bottomMargin: 18
					}
					text: root.statusRight()
					color: Qt.alpha(Colors.foreground, 0.36)
					font.family: UiPrefs.font
					font.pixelSize: 11
					font.weight: Font.Medium
				}
			}

			// ── Right main stage ────────────────────────────────────────────
			Item {
				id: stage

				width: parent.width - modeRail.width
				height: parent.height

				Column {
					anchors.fill: parent
					spacing: 0

					Item {
						width: parent.width
						height: 14
					}

					SearchField {
						id: searchField

						width: parent.width
						controller: root.controller
						placeholder: root.controller ? root.controller.placeholderText : ""
						rightHint: root.activeMode === "wallpapers"
							? ((root.controller && root.controller.wallpaperScope === "all"
								? "All walls"
								: (root.controller && root.controller.wallpaperTheme ? root.controller.wallpaperTheme : "Theme")) + " · Tab")
							: ""
					}

					// Body area adapts cleanly per mode.
					Item {
						id: body

						width: parent.width
						height: Math.max(0, parent.height - 14 - searchField.height - (statusBar.visible ? statusBar.height : 12))

						Row {
							id: contentRow

							readonly property bool hasSplit: root.isListMode || root.activeMode === "clipboard" || root.activeMode === "symbols"
							readonly property real sideWidth: root.activeMode === "clipboard"
								? Math.round((width - 14) * 0.56)
								: (root.activeMode === "symbols" ? 210 : (root.isListMode ? 248 : 0))

							anchors {
								fill: parent
								leftMargin: 16
								rightMargin: 16
								topMargin: 10
								bottomMargin: 4
							}
							spacing: contentRow.hasSplit ? 14 : 0

							Item {
								id: primaryPane

								width: contentRow.hasSplit
									? Math.max(0, contentRow.width - contentRow.sideWidth - contentRow.spacing)
									: contentRow.width
								height: parent.height

								ResultList {
									id: launcherList

									visible: root.isListMode || root.activeMode === "clipboard"
									anchors.fill: parent
									controller: root.controller
									onActivated: item => root.controller.activate(item)
								}

								ThemeGallery {
									id: themeGallery

									visible: root.activeMode === "themes"
									anchors.fill: parent
									controller: root.controller
									onActivated: item => root.controller.activate(item)
								}

								SymbolGrid {
									id: symbolGrid

									visible: root.activeMode === "symbols"
									anchors.fill: parent
									controller: root.controller
									onActivated: item => root.controller.activate(item)
								}

								WallpaperGrid {
									id: wallpaperGrid

									visible: root.activeMode === "wallpapers"
									anchors.fill: parent
									controller: root.controller
									onActivated: item => root.controller.activate(item)
								}

								Text {
									anchors.centerIn: parent
									width: parent.width - 32
									visible: root.controller && root.controller.results.length === 0
									text: root.controller ? root.controller.emptyText() : ""
									color: Qt.alpha(Colors.foreground, 0.48)
									horizontalAlignment: Text.AlignHCenter
									wrapMode: Text.Wrap
									textFormat: Text.PlainText
									font.family: UiPrefs.font
									font.pixelSize: 13
								}
							}

							// Live Inspector card for list modes (apps/files/keys/calc/windows/commands).
							Rectangle {
								visible: root.isListMode
								width: contentRow.sideWidth
								height: parent.height
								radius: UiPrefs.radiusCard
								color: UiPrefs.surfaceRaised

								Column {
									visible: root.selectedItem !== null
									anchors {
										left: parent.left
										right: parent.right
										top: parent.top
										margins: 22
										topMargin: 28
									}
									spacing: 12

									Rectangle {
										width: 58
										height: 58
										radius: 14
										color: Qt.alpha(Colors.accent, 0.16)

										Text {
											anchors.centerIn: parent
											text: root.itemInitial(root.selectedItem)
											color: Colors.accent
											font.family: UiPrefs.displayFont
											font.pixelSize: 28
											font.weight: Font.Bold
										}
									}

									Text {
										width: parent.width
										text: root.selectedItem ? (root.selectedItem.name || "") : ""
										color: Colors.foreground
										wrapMode: Text.Wrap
										maximumLineCount: 2
										elide: Text.ElideRight
										font.family: UiPrefs.displayFont
										font.pixelSize: 18
										font.weight: Font.DemiBold
									}

									Text {
										width: parent.width
										visible: text !== ""
										text: root.selectedItem ? (root.selectedItem.subtitle || "") : ""
										color: Qt.alpha(Colors.foreground, 0.56)
										wrapMode: Text.Wrap
										maximumLineCount: 5
										elide: Text.ElideRight
										font.family: UiPrefs.font
										font.pixelSize: 12
										lineHeight: 1.35
									}
								}

								Rectangle {
									visible: root.selectedItem !== null
									anchors {
										left: parent.left
										right: parent.right
										bottom: parent.bottom
										margins: 18
									}
									height: 36
									radius: 8
									color: launchBtnMouse.containsMouse ? Colors.accent : Qt.alpha(Colors.accent, 0.18)

									Text {
										anchors.centerIn: parent
										text: root.actionVerb(root.activeMode) + "  ·  Enter"
										color: launchBtnMouse.containsMouse ? Colors.background : Colors.accent
										font.family: UiPrefs.font
										font.pixelSize: 12
										font.weight: Font.DemiBold
									}

									MouseArea {
										id: launchBtnMouse

										anchors.fill: parent
										hoverEnabled: true
										cursorShape: Qt.PointingHandCursor
										onClicked: root.controller.activateSelected()
									}
								}
							}

							// Live Glyph Hero Inspector for Symbols mode.
							Rectangle {
								visible: root.activeMode === "symbols"
								width: contentRow.sideWidth
								height: parent.height
								radius: UiPrefs.radiusCard
								color: UiPrefs.surfaceRaised

								Column {
									anchors.centerIn: parent
									width: parent.width - 24
									spacing: 12

									Text {
										anchors.horizontalCenter: parent.horizontalCenter
										text: root.selectedItem && root.selectedItem.glyph ? root.selectedItem.glyph : ""
										color: Colors.accent
										font.family: root.selectedItem && root.selectedItem.isEmoji ? "Noto Color Emoji" : UiPrefs.iconFont
										font.pixelSize: 64
									}

									Text {
										anchors.horizontalCenter: parent.horizontalCenter
										width: parent.width
										horizontalAlignment: Text.AlignHCenter
										text: root.selectedItem ? (root.selectedItem.name || "") : ""
										color: Colors.foreground
										wrapMode: Text.Wrap
										maximumLineCount: 2
										font.family: UiPrefs.displayFont
										font.pixelSize: 13
										font.weight: Font.DemiBold
									}

									Text {
										anchors.horizontalCenter: parent.horizontalCenter
										width: parent.width
										horizontalAlignment: Text.AlignHCenter
										visible: text !== ""
										text: root.selectedItem ? (root.selectedItem.subtitle || "") : ""
										color: Qt.alpha(Colors.foreground, 0.48)
										wrapMode: Text.Wrap
										maximumLineCount: 2
										elide: Text.ElideRight
										font.family: UiPrefs.font
										font.pixelSize: 10
									}

									Text {
										anchors.horizontalCenter: parent.horizontalCenter
										text: "Enter to copy"
										color: Qt.alpha(Colors.foreground, 0.42)
										font.family: UiPrefs.font
										font.pixelSize: 11
									}
								}
							}

							// Clipboard detail preview.
							ClipboardPreview {
								id: previewPane

								visible: root.activeMode === "clipboard"
								width: contentRow.sideWidth
								height: parent.height
								item: root.selectedItem
								previewText: root.controller ? root.controller.clipboardPreview : ""
								imageSource: root.controller ? root.controller.clipboardImageSource : ""
								notice: root.controller ? root.controller.clipboardNotice : ""
							}
						}
					}

					// Clipboard hints footer.
					Item {
						id: statusBar

						visible: root.activeMode === "clipboard"
						width: parent.width
						height: 36

						Text {
							anchors {
								left: parent.left
								verticalCenter: parent.verticalCenter
								leftMargin: 20
							}
							text: root.clipboardHints
							color: Qt.alpha(Colors.foreground, 0.44)
							font.family: UiPrefs.font
							font.pixelSize: 11
						}
					}
				}
			}
		}
	}
}
