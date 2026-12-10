import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "views"

// The launcher panel. Purely visual: reads LauncherController state, forwards
// activations/navigation back to it, and owns focus and scrolling. Styled as a
// terminal window: square corners, hairline border, monospace rows, inverse
// selection, and a status line with key hints.
PanelWindow {
	id: root

	property var controller: null

	function focusSearch() {
		if (!root.controller)
			return
		searchField.focusInput()
	}

	function panelWidth(mode) {
		if (mode === "clipboard")
			return 1040

		if (mode === "wallpapers")
			return 1180

		if (mode === "themes")
			return 820

		if (mode === "files" || mode === "keybinds")
			return 760

		if (mode === "symbols")
			return 500

		return 660
	}

	function panelHeight(mode) {
		if (mode === "clipboard")
			return 680

		if (mode === "wallpapers")
			return 760

		if (mode === "themes")
			return 600

		if (mode === "keybinds")
			return 600

		if (mode === "files" || mode === "symbols")
			return 560

		return 500
	}

	// Only the clipboard mode keeps a footer: it is the one mode with extra
	// actions (delete/clear/edit) that are not obvious from the list.
	readonly property string clipboardHints: "↑↓ move   ⏎ copy   ^d delete   ^⇧d clear   ^e edit"

	function statusRight() {
		const position = root.controller.results.length > 0 ? (root.controller.selected + 1) : 0

		return position + "/" + root.controller.results.length
	}

	visible: LauncherHub.open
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
	WlrLayershell.keyboardFocus: LauncherHub.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

	onVisibleChanged: {
		if (visible)
			Qt.callLater(root.focusSearch)
		else
			searchField.unfocus()
	}

	Connections {
		target: LauncherHub

		function onOpenChanged() {
			if (!LauncherHub.open) {
				searchField.text = ""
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

	Rectangle {
		anchors.fill: parent
		color: "transparent"

		MouseArea {
			anchors.fill: parent
			onClicked: root.controller.close()
		}
	}

	Rectangle {
		id: panel

		anchors.centerIn: parent
		anchors.verticalCenterOffset: -14
		width: Math.min(root.panelWidth(root.controller.effectiveMode), parent.width - 80)
		height: Math.min(root.panelHeight(root.controller.effectiveMode), parent.height - 100)
		radius: 0
		color: Colors.background
		border.width: 1
		border.color: Qt.alpha(Colors.foreground, 0.22)

		MouseArea {
			anchors.fill: parent
		}

		Column {
			anchors.fill: parent
			spacing: 0

			SearchField {
				id: searchField

				visible: true
				width: parent.width
				controller: root.controller
				placeholder: root.controller.placeholderText
				rightHint: root.controller.effectiveMode === "wallpapers"
					? (root.controller.wallpaperScope === "all" ? "ALL WALLPAPERS" : (root.controller.wallpaperTheme ? root.controller.wallpaperTheme.toUpperCase() : "CURRENT THEME")) + "   TAB ↔"
					: ""
			}

			Item {
				id: body

				width: parent.width
				height: Math.max(0, parent.height - searchField.height - (statusBar.visible ? statusBar.height : 0))

				Row {
					id: contentRow

					readonly property real previewWidth: root.controller.effectiveMode === "clipboard" ? Math.round(width * 0.58) : 0

					anchors.fill: parent
					anchors.margins: 8
					spacing: 8

					Item {
						id: listArea

						width: root.controller.effectiveMode === "clipboard"
							? Math.max(0, contentRow.width - contentRow.previewWidth - contentRow.spacing)
							: contentRow.width
						height: parent.height

						ResultList {
							id: launcherList

							visible: root.controller.effectiveMode !== "symbols" && root.controller.effectiveMode !== "wallpapers" && root.controller.effectiveMode !== "themes"
							anchors.fill: parent
							controller: root.controller
							onActivated: item => root.controller.activate(item)
						}

						ThemeGallery {
							id: themeGallery

							visible: root.controller.effectiveMode === "themes"
							anchors.fill: parent
							controller: root.controller
							onActivated: item => root.controller.activate(item)
						}

						SymbolGrid {
							id: symbolGrid

							visible: root.controller.effectiveMode === "symbols"
							anchors.fill: parent
							controller: root.controller
							onActivated: item => root.controller.activate(item)
						}

						WallpaperGrid {
							id: wallpaperGrid

							visible: root.controller.effectiveMode === "wallpapers"
							anchors.fill: parent
							controller: root.controller
							onActivated: item => root.controller.activate(item)
						}

						Text {
							anchors.centerIn: parent
							width: parent.width - 40
							visible: root.controller.results.length === 0
							text: root.controller.emptyText()
							color: Colors.muted
							horizontalAlignment: Text.AlignHCenter
							wrapMode: Text.Wrap
							textFormat: Text.PlainText
							font.family: Tui.font
							font.pixelSize: 12
						}
					}

					ClipboardPreview {
						id: previewPane

						visible: root.controller.effectiveMode === "clipboard"
						width: contentRow.previewWidth
						height: parent.height
						item: root.controller.selectedItem
						previewText: root.controller.clipboardPreview
						imageSource: root.controller.clipboardImageSource
						notice: root.controller.clipboardNotice
					}
				}
			}

			Rectangle {
				id: statusBar

				visible: root.controller.effectiveMode === "clipboard"
				width: parent.width
				height: 28
				color: Qt.alpha(Colors.foreground, 0.045)

				Rectangle {
					anchors {
						left: parent.left
						right: parent.right
						top: parent.top
					}
					height: 1
					color: Qt.alpha(Colors.foreground, 0.12)
				}

				Text {
					anchors {
						left: parent.left
						verticalCenter: parent.verticalCenter
						leftMargin: 10
					}
					text: root.clipboardHints
					color: Colors.muted
					font.family: Tui.font
					font.pixelSize: 12
				}

				Text {
					anchors {
						right: parent.right
						verticalCenter: parent.verticalCenter
						rightMargin: 10
					}
					text: root.statusRight()
					color: Colors.muted
					font.family: Tui.font
					font.pixelSize: 12
				}
			}
		}
	}
}
