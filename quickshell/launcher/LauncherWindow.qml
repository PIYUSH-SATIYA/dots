import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "views"

// Calm matte command sheet anchored flush beneath the top bar. Uses constant
// layout geometry with pure GPU Translate+opacity so Wallpapers and Themes
// open smoothly without reflow or compositor blur thrash.
PanelWindow {
	id: root

	property var controller: null
	property real reveal: 0

	readonly property string activeMode: root.controller ? root.controller.effectiveMode : "apps"

	function focusSearch() {
		if (!root.controller)
			return
		searchField.focusInput()
	}

	function panelWidth(mode) {
		if (mode === "clipboard") return 1040
		if (mode === "wallpapers") return 1140
		if (mode === "themes") return 840
		if (mode === "files" || mode === "keybinds") return 780
		if (mode === "symbols") return 520
		return 660
	}

	function panelHeight(mode) {
		if (mode === "clipboard") return 620
		if (mode === "wallpapers") return 700
		if (mode === "themes") return 560
		if (mode === "keybinds") return 560
		if (mode === "files" || mode === "symbols") return 520
		return 472
	}

	function modeTitle(mode) {
		if (mode === "clipboard") return "Clipboard"
		if (mode === "wallpapers") return "Wallpapers"
		if (mode === "themes") return "Themes"
		if (mode === "files") return "Files"
		if (mode === "keybinds") return "Keybinds"
		if (mode === "symbols") return "Symbols"
		if (mode === "calc") return "Calculate"
		if (mode === "windows") return "Windows"
		if (mode === "commands") return "Commands"
		return "Apps"
	}

	function statusRight() {
		const len = root.controller ? root.controller.results.length : 0
		const pos = len > 0 ? (root.controller.selected + 1) : 0
		return pos + " / " + len
	}

	readonly property string clipboardHints: "Enter copy  ·  Ctrl+D delete  ·  Ctrl+Shift+D clear  ·  Ctrl+E edit"

	// Bar already reserves 28px via exclusiveZone; top margin 0 keeps it flush.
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
				themeGallery.positionViewAtIndex(selected, GridView.Contain)
			else if (root.controller.effectiveMode === "wallpapers")
				wallpaperGrid.positionViewAtIndex(selected, GridView.Contain)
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

	// Soft click-outside backdrop.
	Rectangle {
		anchors.fill: parent
		color: Qt.alpha(Colors.background, 0.30 * root.reveal)

		MouseArea {
			anchors.fill: parent
			onClicked: root.controller.close()
		}
	}

	// Constant-size calm matte sheet — animated via GPU Translate + opacity.
	Rectangle {
		id: panel

		anchors.horizontalCenter: parent.horizontalCenter
		y: 0
		width: root.targetWidth
		height: root.targetHeight
		color: UiPrefs.surface
		opacity: root.reveal

		transform: Translate {
			y: (1 - root.reveal) * -16
		}

		// Bottom rounded corners only so the top merges cleanly with the bar.
		bottomLeftRadius: 12
		bottomRightRadius: 12
		topLeftRadius: 0
		topRightRadius: 0

		MouseArea {
			anchors.fill: parent
		}

		Column {
			anchors.fill: parent
			spacing: 0

			// ── Calm header ───────────────────────────────────────────────
			Item {
				id: metaHeader

				width: parent.width
				height: 40

				Text {
					anchors {
						left: parent.left
						leftMargin: 22
						verticalCenter: parent.verticalCenter
					}
					text: root.modeTitle(root.activeMode)
					color: Qt.alpha(Colors.foreground, 0.56)
					font.family: UiPrefs.displayFont
					font.pixelSize: 12
					font.weight: Font.DemiBold
				}

				Row {
					anchors {
						right: parent.right
						rightMargin: 22
						verticalCenter: parent.verticalCenter
					}
					spacing: 14

					Text {
						visible: root.activeMode === "wallpapers"
						text: (root.controller && root.controller.wallpaperScope === "all"
							? "All wallpapers"
							: (root.controller && root.controller.wallpaperTheme
								? root.controller.wallpaperTheme
								: "Current theme")) + "  ·  Tab"
						color: Colors.accent
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.Medium
					}

					Text {
						text: root.statusRight()
						color: Qt.alpha(Colors.foreground, 0.42)
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.Medium
					}
				}
			}

			// ── Clean search field (no prompt symbol) ─────────────────────
			SearchField {
				id: searchField

				width: parent.width
				controller: root.controller
				placeholder: root.controller ? root.controller.placeholderText : ""
				rightHint: ""
			}

			// ── Body ──────────────────────────────────────────────────────
			Item {
				id: body

				width: parent.width
				height: Math.max(0, parent.height - metaHeader.height - searchField.height - (statusBar.visible ? statusBar.height : 0) - 10)

				Row {
					id: contentRow

					readonly property real previewWidth: root.activeMode === "clipboard" ? Math.round(width * 0.55) : 0

					anchors.fill: parent
					anchors.leftMargin: 12
					anchors.rightMargin: 12
					anchors.topMargin: 8
					spacing: root.activeMode === "clipboard" ? 16 : 0

					Item {
						id: listArea

						width: root.activeMode === "clipboard"
							? Math.max(0, contentRow.width - contentRow.previewWidth - contentRow.spacing)
							: contentRow.width
						height: parent.height

						ResultList {
							id: launcherList

							visible: root.activeMode !== "symbols" && root.activeMode !== "wallpapers" && root.activeMode !== "themes"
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
							width: parent.width - 40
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

					ClipboardPreview {
						id: previewPane

						visible: root.activeMode === "clipboard"
						width: contentRow.previewWidth
						height: parent.height
						item: root.controller ? root.controller.selectedItem : null
						previewText: root.controller ? root.controller.clipboardPreview : ""
						imageSource: root.controller ? root.controller.clipboardImageSource : ""
						notice: root.controller ? root.controller.clipboardNotice : ""
					}
				}
			}

			// ── Clipboard hints footer ────────────────────────────────────
			Item {
				id: statusBar

				visible: root.activeMode === "clipboard"
				width: parent.width
				height: 36

				Text {
					anchors {
						left: parent.left
						verticalCenter: parent.verticalCenter
						leftMargin: 22
					}
					text: root.clipboardHints
					color: Qt.alpha(Colors.foreground, 0.44)
					font.family: UiPrefs.font
					font.pixelSize: 11
				}

				Text {
					anchors {
						right: parent.right
						verticalCenter: parent.verticalCenter
						rightMargin: 22
					}
					text: root.statusRight()
					color: Qt.alpha(Colors.foreground, 0.44)
					font.family: UiPrefs.font
					font.pixelSize: 11
					font.weight: Font.Medium
				}
			}
		}
	}
}
