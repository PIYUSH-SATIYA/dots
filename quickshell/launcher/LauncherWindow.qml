import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "views"

// Editorial command sheet anchored flush beneath the top bar — sibling to the
// Life shelf. Single-layer frosted surface with a thin accent rail, hairline
// dividers, mono micro-header, and a blind-style unroll reveal.
PanelWindow {
	id: root

	property var controller: null
	property real reveal: 0

	readonly property int barHeight: 28
	readonly property real heightProgress: Math.max(0, Math.min(1, root.reveal / 0.85))
	readonly property real contentOpacity: Math.max(0, Math.min(1, (root.reveal - 0.18) / 0.62))

	function focusSearch() {
		if (!root.controller)
			return
		searchField.focusInput()
	}

	function panelWidth(mode) {
		if (mode === "clipboard")
			return 1080
		if (mode === "wallpapers")
			return 1180
		if (mode === "themes")
			return 860
		if (mode === "files" || mode === "keybinds")
			return 820
		if (mode === "symbols")
			return 540
		return 700
	}

	function panelHeight(mode) {
		if (mode === "clipboard")
			return 640
		if (mode === "wallpapers")
			return 720
		if (mode === "themes")
			return 580
		if (mode === "keybinds")
			return 580
		if (mode === "files" || mode === "symbols")
			return 540
		// Exact fit: 38 header + 54 search + 1 rule + 12 padding + 9×40 rows.
		return 466
	}

	function modeTitle(mode) {
		if (mode === "clipboard") return "CLIPBOARD"
		if (mode === "wallpapers") return "WALLPAPERS"
		if (mode === "themes") return "THEMES"
		if (mode === "files") return "FILES"
		if (mode === "keybinds") return "KEYBINDS"
		if (mode === "symbols") return "SYMBOLS"
		if (mode === "calc") return "CALCULATE"
		if (mode === "windows") return "WINDOWS"
		if (mode === "commands") return "COMMANDS"
		return "APPS"
	}

	function statusRight() {
		const len = root.controller ? root.controller.results.length : 0
		const pos = len > 0 ? (root.controller.selected + 1) : 0
		return String(pos).padStart(2, "0") + "/" + String(len).padStart(2, "0")
	}

	readonly property string clipboardHints: "↑↓ move   ⏎ copy   ^d delete   ^⇧d clear   ^e edit"

	readonly property string activeMode: root.controller ? root.controller.effectiveMode : "apps"
	readonly property real targetWidth: Math.min(root.panelWidth(root.activeMode), width - 64)
	readonly property real targetHeight: Math.min(root.panelHeight(root.activeMode), height - root.barHeight - 48)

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
		duration: 240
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
			revealAnim.from = root.reveal
			revealAnim.to = LauncherHub.open ? 1 : 0
			revealAnim.duration = LauncherHub.open ? 250 : 160
			revealAnim.start()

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

	// Click anywhere outside the sheet to dismiss.
	Rectangle {
		anchors.fill: parent
		color: "transparent"

		MouseArea {
			anchors.fill: parent
			onClicked: root.controller.close()
		}
	}

	// Top-attached frosted sheet descending cleanly beneath the bar.
	Rectangle {
		id: panel

		anchors.horizontalCenter: parent.horizontalCenter
		y: root.barHeight
		width: root.targetWidth
		height: root.targetHeight * root.heightProgress
		color: Qt.alpha(Colors.color0, 0.70)
		clip: true

		Behavior on width {
			NumberAnimation {
				duration: 180
				easing.type: Easing.OutCubic
			}
		}

		// Swallow clicks inside the sheet.
		MouseArea {
			anchors.fill: parent
		}

		// Left hairline.
		Rectangle {
			anchors.left: parent.left
			anchors.top: parent.top
			anchors.bottom: parent.bottom
			width: 1
			color: Qt.alpha(Colors.foreground, 0.12)
		}

		// Right hairline.
		Rectangle {
			anchors.right: parent.right
			anchors.top: parent.top
			anchors.bottom: parent.bottom
			width: 1
			color: Qt.alpha(Colors.foreground, 0.12)
		}

		// Fixed-height inner surface clipped by the unrolling sheet.
		Item {
			width: parent.width
			height: root.targetHeight
			opacity: root.contentOpacity

			Column {
				anchors.fill: parent
				spacing: 0

				// ── Micro-header ────────────────────────────────────────────
				Item {
					id: metaHeader

					width: parent.width
					height: 38

					Rectangle {
						id: brandMark

						x: 24
						anchors.verticalCenter: parent.verticalCenter
						width: 6
						height: 6
						color: Colors.accent
					}

					Text {
						anchors {
							left: brandMark.right
							leftMargin: 8
							verticalCenter: brandMark.verticalCenter
						}
						text: root.modeTitle(root.activeMode)
						color: Colors.accent
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 10
						font.weight: Font.DemiBold
						font.letterSpacing: 2.2
					}

					Row {
						anchors {
							right: parent.right
							rightMargin: 24
							verticalCenter: parent.verticalCenter
						}
						spacing: 16

						Text {
							visible: root.activeMode === "wallpapers"
							text: (root.controller && root.controller.wallpaperScope === "all"
								? "ALL"
								: (root.controller && root.controller.wallpaperTheme
									? root.controller.wallpaperTheme.toUpperCase()
									: "THEME")) + "   TAB ↔"
							color: Colors.accent
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 10
							font.weight: Font.DemiBold
							font.letterSpacing: 1.0
						}

						Text {
							text: root.statusRight()
							color: Qt.alpha(Colors.foreground, 0.48)
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 10
							font.weight: Font.DemiBold
							font.letterSpacing: 0.6
						}

						Text {
							text: "ESC"
							color: Qt.alpha(Colors.foreground, 0.30)
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 9
							font.weight: Font.DemiBold
							font.letterSpacing: 1.0
						}
					}

					Rectangle {
						anchors.bottom: parent.bottom
						anchors.left: parent.left
						anchors.right: parent.right
						height: 1
						color: Qt.alpha(Colors.foreground, 0.08)
					}
				}

				// ── Search input ────────────────────────────────────────────
				SearchField {
					id: searchField

					width: parent.width
					controller: root.controller
					placeholder: root.controller ? root.controller.placeholderText : ""
					rightHint: ""
				}

				Rectangle {
					width: parent.width
					height: 1
					color: Qt.alpha(Colors.foreground, 0.12)
				}

				// ── Body ────────────────────────────────────────────────────
				Item {
					id: body

					width: parent.width
					height: Math.max(0, parent.height - metaHeader.height - searchField.height - 1 - (statusBar.visible ? statusBar.height : 0))

					Row {
						id: contentRow

						readonly property real previewWidth: root.activeMode === "clipboard" ? Math.round(width * 0.56) : 0

						anchors.fill: parent
						spacing: 0

						Item {
							id: listArea

							width: root.activeMode === "clipboard"
								? Math.max(0, contentRow.width - contentRow.previewWidth - 1)
								: contentRow.width
							height: parent.height

							ResultList {
								id: launcherList

								visible: root.activeMode !== "symbols" && root.activeMode !== "wallpapers" && root.activeMode !== "themes"
								anchors.fill: parent
								anchors.topMargin: 6
								anchors.bottomMargin: 6
								controller: root.controller
								onActivated: item => root.controller.activate(item)
							}

							ThemeGallery {
								id: themeGallery

								visible: root.activeMode === "themes"
								anchors.fill: parent
								anchors.margins: 16
								controller: root.controller
								onActivated: item => root.controller.activate(item)
							}

							SymbolGrid {
								id: symbolGrid

								visible: root.activeMode === "symbols"
								anchors.fill: parent
								anchors.margins: 16
								controller: root.controller
								onActivated: item => root.controller.activate(item)
							}

							WallpaperGrid {
								id: wallpaperGrid

								visible: root.activeMode === "wallpapers"
								anchors.fill: parent
								anchors.margins: 16
								controller: root.controller
								onActivated: item => root.controller.activate(item)
							}

							Text {
								anchors.centerIn: parent
								width: parent.width - 48
								visible: root.controller && root.controller.results.length === 0
								text: root.controller ? root.controller.emptyText() : ""
								color: Qt.alpha(Colors.foreground, 0.50)
								horizontalAlignment: Text.AlignHCenter
								wrapMode: Text.Wrap
								textFormat: Text.PlainText
								font.family: "CaskaydiaCove Nerd Font Propo"
								font.pixelSize: 14
							}
						}

						// Vertical divider for clipboard split.
						Rectangle {
							visible: root.activeMode === "clipboard"
							width: 1
							height: parent.height
							color: Qt.alpha(Colors.foreground, 0.10)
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

				// ── Clipboard footer ────────────────────────────────────────
				Item {
					id: statusBar

					visible: root.activeMode === "clipboard"
					width: parent.width
					height: 32

					Rectangle {
						anchors {
							left: parent.left
							right: parent.right
							top: parent.top
						}
						height: 1
						color: Qt.alpha(Colors.foreground, 0.10)
					}

					Text {
						anchors {
							left: parent.left
							verticalCenter: parent.verticalCenter
							leftMargin: 24
						}
						text: root.clipboardHints
						color: Qt.alpha(Colors.foreground, 0.44)
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 10
						font.weight: Font.Medium
						font.letterSpacing: 0.4
					}

					Text {
						anchors {
							right: parent.right
							verticalCenter: parent.verticalCenter
							rightMargin: 24
						}
						text: root.statusRight()
						color: Qt.alpha(Colors.foreground, 0.44)
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 10
						font.weight: Font.DemiBold
					}
				}
			}
		}

		// Crisp bottom edge traveling with the unrolling sheet.
		Rectangle {
			anchors.bottom: parent.bottom
			width: parent.width
			height: 1
			color: Qt.alpha(Colors.foreground, 0.16)
		}
	}
}
