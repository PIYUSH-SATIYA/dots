import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../common"
import "../services"

// Editorial control & notification sidecar anchored flush beneath the top-right
// edge of the bar. Single frosted surface divided by crisp 1px hairlines — no
// nested rounded cards or pill containers.
Scope {
	id: root

	property real reveal: 0

	readonly property int panelWidth: 396
	readonly property real slideOffset: (1 - root.reveal) * root.panelWidth

	function volumeIcon(value) {
		if (value <= 0) return "󰕿"
		if (value < 50) return "󰖀"
		return "󰕾"
	}

	function brightnessIcon(value) {
		if (value >= 75) return "󰃠"
		if (value >= 50) return "󰃟"
		if (value >= 25) return "󰃝"
		return "󰃞"
	}

	NumberAnimation {
		id: revealAnim

		target: root
		property: "reveal"
		duration: 240
		easing.type: Easing.OutCubic
	}

	Connections {
		target: NotificationHub

		function onCenterOpenChanged() {
			revealAnim.stop()
			revealAnim.from = root.reveal
			revealAnim.to = NotificationHub.centerOpen ? 1 : 0
			revealAnim.duration = NotificationHub.centerOpen ? 240 : 180
			revealAnim.start()
		}
	}

	Timer {
		id: volumeCommitTimer

		interval: 80
		onTriggered: {
			Osd.setVolume(volumeSlider.dragValue)
			Stats.volume = Math.round(volumeSlider.dragValue)
		}
	}

	Timer {
		id: brightnessCommitTimer

		interval: 80
		onTriggered: {
			Osd.setBrightness(brightnessSlider.dragValue)
			Stats.brightness = Math.round(brightnessSlider.dragValue)
		}
	}

	NotificationServer {
		id: server

		keepOnReload: true
		bodySupported: true
		actionsSupported: true
		imageSupported: false
		onNotification: notification => NotificationHub.register(notification)
	}

	Component.onCompleted: NotificationHub.server = server

	NotificationToasts {}

	PanelWindow {
		id: centerBackdrop

		visible: NotificationHub.centerOpen
		anchors {
			top: true
			bottom: true
			left: true
			right: true
		}
		exclusiveZone: 0
		focusable: false
		color: "transparent"
		WlrLayershell.namespace: "quickshell-notification-backdrop"
		WlrLayershell.layer: WlrLayer.Top
		WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

		MouseArea {
			anchors.fill: parent
			onClicked: NotificationHub.centerOpen = false
		}
	}

	PanelWindow {
		id: centerWindow

		visible: NotificationHub.centerOpen || root.reveal > 0
		anchors {
			top: true
			bottom: true
			right: true
		}
		margins {
			top: 28
			right: 0
		}
		implicitWidth: root.panelWidth
		exclusiveZone: 0
		focusable: true
		aboveWindows: true
		color: "transparent"
		WlrLayershell.namespace: "quickshell-notification-center"
		WlrLayershell.layer: WlrLayer.Overlay
		WlrLayershell.keyboardFocus: NotificationHub.centerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

		Shortcut {
			sequence: "Escape"
			context: Qt.WindowShortcut
			onActivated: NotificationHub.centerOpen = false
		}

		// Sliding frosted architectural sidecar flush with the right edge & bar.
		Rectangle {
			id: sheet

			x: root.slideOffset
			y: 0
			width: root.panelWidth
			height: parent.height
			color: Qt.alpha(Colors.color0, 0.60)
			opacity: Math.max(0, Math.min(1, root.reveal * 1.4))

			// Left hairline edge.
			Rectangle {
				anchors {
					left: parent.left
					top: parent.top
					bottom: parent.bottom
				}
				width: 1
				color: Qt.alpha(Colors.foreground, 0.14)
			}

			Column {
				anchors.fill: parent
				spacing: 0

				// ── Header ──────────────────────────────────────────────────
				Item {
					id: header

					width: parent.width
					height: 48

					Rectangle {
						id: brandMark

						x: 22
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
						text: "CONTROL"
						color: Colors.accent
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 10
						font.weight: Font.DemiBold
						font.letterSpacing: 2.2
					}

					Row {
						anchors {
							right: parent.right
							rightMargin: 22
							verticalCenter: parent.verticalCenter
						}
						spacing: 14

						Text {
							text: "ESC"
							color: Qt.alpha(Colors.foreground, 0.30)
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 9
							font.weight: Font.DemiBold
							font.letterSpacing: 1.0
							anchors.verticalCenter: parent.verticalCenter
						}

						Item {
							width: 20
							height: 20
							anchors.verticalCenter: parent.verticalCenter

							Text {
								anchors.centerIn: parent
								text: "×"
								color: closeMouse.containsMouse ? Colors.error : Qt.alpha(Colors.foreground, 0.55)
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 16
							}

							MouseArea {
								id: closeMouse

								anchors.fill: parent
								cursorShape: Qt.PointingHandCursor
								hoverEnabled: true
								onClicked: NotificationHub.centerOpen = false
							}
						}
					}

					Rectangle {
						anchors.bottom: parent.bottom
						anchors.left: parent.left
						anchors.right: parent.right
						height: 1
						color: Qt.alpha(Colors.foreground, 0.10)
					}
				}

				// ── Quick toggles (hairline 4-column strip) ─────────────────
				Row {
					id: quickRow

					width: parent.width
					height: 62
					spacing: 0

					ControlButton {
						width: quickRow.width / 4
						height: quickRow.height
						icon: "󰤨"
						label: "WI-FI"
						active: Stats.wifiConnected
						onClicked: Quickshell.execDetached(["foot", "--app-id", "floating_impala", "impala"])
					}

					Rectangle {
						width: 1
						height: quickRow.height
						color: Qt.alpha(Colors.foreground, 0.08)
					}

					ControlButton {
						width: quickRow.width / 4 - 1
						height: quickRow.height
						icon: "󰂯"
						label: "BT"
						active: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled
						onClicked: Quickshell.execDetached(["foot", "--app-id", "floating_bluetui", "bluetui"])
					}

					Rectangle {
						width: 1
						height: quickRow.height
						color: Qt.alpha(Colors.foreground, 0.08)
					}

					ControlButton {
						width: quickRow.width / 4 - 1
						height: quickRow.height
						icon: "󰏘"
						label: "PICK"
						onClicked: Quickshell.execDetached(["hyprpicker", "-a", "-n"])
					}

					Rectangle {
						width: 1
						height: quickRow.height
						color: Qt.alpha(Colors.foreground, 0.08)
					}

					ControlButton {
						width: quickRow.width / 4 - 1
						height: quickRow.height
						icon: NotificationHub.dnd ? "󰂛" : "󰂚"
						label: "DND"
						active: NotificationHub.dnd
						onClicked: NotificationHub.toggleDnd()
					}
				}

				Rectangle {
					width: parent.width
					height: 1
					color: Qt.alpha(Colors.foreground, 0.10)
				}

				// ── Levels (volume & brightness) ────────────────────────────
				Column {
					id: levels

					width: parent.width
					topPadding: 14
					bottomPadding: 14
					spacing: 12

					Item {
						width: levels.width
						height: 22

						Text {
							id: volIcon

							x: 22
							width: 22
							anchors.verticalCenter: parent.verticalCenter
							text: Stats.muted ? "󰝟" : root.volumeIcon(Stats.volume)
							color: Stats.muted ? Colors.muted : Qt.alpha(Colors.foreground, 0.78)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 15

							MouseArea {
								anchors.fill: parent
								cursorShape: Qt.PointingHandCursor
								onClicked: Osd.toggleMute()
							}
						}

						Text {
							id: volLabel

							anchors {
								left: volIcon.right
								leftMargin: 6
								verticalCenter: parent.verticalCenter
							}
							width: 32
							text: "VOL"
							color: Qt.alpha(Colors.foreground, 0.42)
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 9
							font.weight: Font.DemiBold
							font.letterSpacing: 1.0
						}

						ControlSlider {
							id: volumeSlider

							anchors {
								left: volLabel.right
								right: volPct.left
								leftMargin: 10
								rightMargin: 12
								verticalCenter: parent.verticalCenter
							}
							height: 20
							from: 0
							to: 100
							value: Stats.volume
							onMoved: volumeCommitTimer.restart()
							onReleased: (value) => {
								volumeCommitTimer.stop()
								Osd.setVolume(value)
								Stats.volume = Math.round(value)
							}
						}

						Text {
							id: volPct

							anchors {
								right: parent.right
								rightMargin: 22
								verticalCenter: parent.verticalCenter
							}
							width: 38
							horizontalAlignment: Text.AlignRight
							text: Math.round(volumeSlider.displayValue) + "%"
							color: Stats.muted ? Colors.muted : Colors.foreground
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 10
							font.weight: Font.DemiBold
						}
					}

					Item {
						width: levels.width
						height: 22

						Text {
							id: briIcon

							x: 22
							width: 22
							anchors.verticalCenter: parent.verticalCenter
							text: root.brightnessIcon(brightnessSlider.displayValue)
							color: Qt.alpha(Colors.foreground, 0.78)
							font.family: "CaskaydiaCove Nerd Font Propo"
							font.pixelSize: 15
						}

						Text {
							id: briLabel

							anchors {
								left: briIcon.right
								leftMargin: 6
								verticalCenter: parent.verticalCenter
							}
							width: 32
							text: "BRI"
							color: Qt.alpha(Colors.foreground, 0.42)
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 9
							font.weight: Font.DemiBold
							font.letterSpacing: 1.0
						}

						ControlSlider {
							id: brightnessSlider

							anchors {
								left: briLabel.right
								right: briPct.left
								leftMargin: 10
								rightMargin: 12
								verticalCenter: parent.verticalCenter
							}
							height: 20
							from: 0
							to: 100
							value: Stats.brightness
							onMoved: brightnessCommitTimer.restart()
							onReleased: (value) => {
								brightnessCommitTimer.stop()
								Osd.setBrightness(value)
								Stats.brightness = Math.round(value)
							}
						}

						Text {
							id: briPct

							anchors {
								right: parent.right
								rightMargin: 22
								verticalCenter: parent.verticalCenter
							}
							width: 38
							horizontalAlignment: Text.AlignRight
							text: Math.round(brightnessSlider.displayValue) + "%"
							color: Colors.foreground
							font.family: "CaskaydiaCove Nerd Font Mono"
							font.pixelSize: 10
							font.weight: Font.DemiBold
						}
					}
				}

				Rectangle {
					width: parent.width
					height: 1
					color: Qt.alpha(Colors.foreground, 0.10)
				}

				// ── Media ───────────────────────────────────────────────────
				ControlMedia {
					id: media

					width: parent.width
				}

				// ── Notifications section header ────────────────────────────
				Item {
					id: notifHeader

					width: parent.width
					height: 38

					Text {
						x: 22
						anchors.verticalCenter: parent.verticalCenter
						text: "NOTIFICATIONS"
						color: Qt.alpha(Colors.foreground, 0.44)
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 10
						font.weight: Font.DemiBold
						font.letterSpacing: 1.8
					}

					Text {
						anchors {
							right: parent.right
							rightMargin: 22
							verticalCenter: parent.verticalCenter
						}
						text: String(NotificationHub.count)
						color: NotificationHub.count > 0 ? Colors.accent : Qt.alpha(Colors.foreground, 0.34)
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 10
						font.weight: Font.DemiBold
					}

					Rectangle {
						anchors.bottom: parent.bottom
						anchors.left: parent.left
						anchors.right: parent.right
						height: 1
						color: Qt.alpha(Colors.foreground, 0.08)
					}
				}

				// ── Notification feed ───────────────────────────────────────
				Item {
					width: parent.width
					height: Math.max(0, parent.height - header.height - quickRow.height - 1 - levels.height - 1 - media.height - notifHeader.height - footer.height)

					ListView {
						anchors.fill: parent
						model: NotificationHub.history.slice()
						spacing: 0
						clip: true
						boundsBehavior: Flickable.StopAtBounds

						delegate: NotificationCard {
							required property var modelData

							width: ListView.view.width
							entry: modelData
						}
					}

					Text {
						anchors.centerIn: parent
						visible: NotificationHub.count === 0
						text: "all clear"
						color: Qt.alpha(Colors.foreground, 0.34)
						font.family: "CaskaydiaCove Nerd Font Mono"
						font.pixelSize: 11
						font.letterSpacing: 0.6
					}
				}

				// ── Footer actions ──────────────────────────────────────────
				Item {
					id: footer

					width: parent.width
					height: 46

					Rectangle {
						anchors.top: parent.top
						anchors.left: parent.left
						anchors.right: parent.right
						height: 1
						color: Qt.alpha(Colors.foreground, 0.12)
					}

					Row {
						anchors.fill: parent

						Item {
							width: footer.width / 2
							height: footer.height

							Rectangle {
								anchors.fill: parent
								color: dndMouse.containsMouse
									? Qt.alpha(Colors.accent, 0.12)
									: "transparent"
							}

							Text {
								anchors.centerIn: parent
								text: NotificationHub.dnd ? "DND · ON" : "DND · OFF"
								color: NotificationHub.dnd ? Colors.accent : Qt.alpha(Colors.foreground, 0.72)
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 10
								font.weight: Font.DemiBold
								font.letterSpacing: 1.2
							}

							MouseArea {
								id: dndMouse

								anchors.fill: parent
								hoverEnabled: true
								cursorShape: Qt.PointingHandCursor
								onClicked: NotificationHub.toggleDnd()
							}
						}

						Rectangle {
							width: 1
							height: footer.height
							color: Qt.alpha(Colors.foreground, 0.10)
						}

						Item {
							width: footer.width / 2 - 1
							height: footer.height

							Rectangle {
								anchors.fill: parent
								color: clearMouse.containsMouse
									? Qt.alpha(Colors.error, 0.14)
									: "transparent"
							}

							Text {
								anchors.centerIn: parent
								text: "CLEAR ALL"
								color: clearMouse.containsMouse ? Colors.error : Qt.alpha(Colors.foreground, 0.72)
								font.family: "CaskaydiaCove Nerd Font Mono"
								font.pixelSize: 10
								font.weight: Font.DemiBold
								font.letterSpacing: 1.2
							}

							MouseArea {
								id: clearMouse

								anchors.fill: parent
								hoverEnabled: true
								cursorShape: Qt.PointingHandCursor
								onClicked: NotificationHub.clearAll()
							}
						}
					}
				}
			}
		}
	}

	IpcHandler {
		target: "notifications"

		function toggleCenter() {
			NotificationHub.toggleCenter()
		}

		function openCenter() {
			NotificationHub.centerOpen = true
		}

		function closeCenter() {
			NotificationHub.centerOpen = false
		}

		function toggleDnd() {
			NotificationHub.toggleDnd()
		}

		function closeOldest() {
			NotificationHub.closeOldest()
		}

		function clearAll() {
			NotificationHub.clearAll()
		}
	}
}
