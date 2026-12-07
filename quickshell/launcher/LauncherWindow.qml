import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"
import "views"

// The launcher panel. Purely visual: reads LauncherController state, forwards
// activations/navigation back to it, and owns focus and scrolling.
PanelWindow {
	id: root

	property var controller: null

	function focusSearch() {
		if (!root.controller)
			return

		if (root.controller.effectiveMode === "wallpapers") {
			wallpaperCarousel.forceActiveFocus()
			return
		}

		searchField.focusInput()
	}

	function panelWidth(mode) {
		if (mode === "clipboard")
			return 1040

		if (mode === "wallpapers")
			return 1180

		if (mode === "files" || mode === "keybinds")
			return 760

		if (mode === "symbols")
			return 500

		return 660
	}

	function panelHeight(mode) {
		if (mode === "clipboard")
			return 680

		if (mode === "keybinds")
			return 600

		if (mode === "files" || mode === "symbols")
			return 560

		return 500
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
			else if (root.controller.effectiveMode === "wallpapers")
				wallpaperCarousel.currentIndex = selected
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

		readonly property bool wallpaperMode: root.controller.effectiveMode === "wallpapers"

		anchors.centerIn: parent
		anchors.verticalCenterOffset: -14
		width: Math.min(root.panelWidth(root.controller.effectiveMode), parent.width - 80)
		height: panel.wallpaperMode
			? Math.round(panel.width * 0.82 * 9 / 16)
			: Math.min(root.panelHeight(root.controller.effectiveMode), parent.height - 100)
		radius: 14
		color: panel.wallpaperMode ? "transparent" : Qt.alpha("#050605", 0.985)

		MouseArea {
			anchors.fill: parent
		}

		Column {
			anchors {
				fill: parent
				margins: panel.wallpaperMode ? 0 : 12
			}
			spacing: 0

			SearchField {
				id: searchField

				visible: root.controller.effectiveMode !== "wallpapers"
				width: parent.width
				controller: root.controller
				placeholder: root.controller.placeholderText
			}

			Row {
				id: contentRow

				readonly property real previewWidth: root.controller.effectiveMode === "clipboard" ? Math.round(width * 0.58) : 0

				width: parent.width
				height: Math.max(0, parent.height - (searchField.visible ? searchField.height : 0))
				spacing: 10

				Item {
					id: listArea

					width: root.controller.effectiveMode === "clipboard"
						? Math.max(0, contentRow.width - contentRow.previewWidth - contentRow.spacing)
						: contentRow.width
					height: parent.height

					ResultList {
						id: launcherList

						visible: root.controller.effectiveMode !== "symbols" && root.controller.effectiveMode !== "wallpapers"
						anchors.fill: parent
						items: root.controller.results
						selectedIndex: root.controller.selected
						onActivated: item => root.controller.activate(item)
					}

					SymbolGrid {
						id: symbolGrid

						visible: root.controller.effectiveMode === "symbols"
						anchors.fill: parent
						items: root.controller.results
						selectedIndex: root.controller.selected
						onActivated: item => root.controller.activate(item)
					}

					WallpaperCarousel {
						id: wallpaperCarousel

						visible: root.controller.effectiveMode === "wallpapers"
						anchors.fill: parent
						items: root.controller.results
						selectedIndex: root.controller.selected
						controller: root.controller
						focus: root.controller.effectiveMode === "wallpapers"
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
						font.family: "Inter"
						font.pixelSize: 13
						font.weight: Font.Normal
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
	}
}
