import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../common"
import "../services"

// Calm matte control & notification sidecar anchored FLUSH beneath the bar
// (top margin 0 because the bar already reserves 28px via exclusiveZone).
// Includes a reactive Motion/Animations toggle (auto-off in battery saver).
Scope {
	id: root

	property real reveal: 0

	readonly property int panelWidth: 392
	readonly property real slideOffset: (1 - root.reveal) * 28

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
		easing.type: Easing.OutCubic
	}

	Connections {
		target: NotificationHub

		function onCenterOpenChanged() {
			revealAnim.stop()
			const dur = UiPrefs.animDuration(NotificationHub.centerOpen ? 190 : 130)
			if (dur === 0) {
				root.reveal = NotificationHub.centerOpen ? 1 : 0
				return
			}
			revealAnim.from = root.reveal
			revealAnim.to = NotificationHub.centerOpen ? 1 : 0
			revealAnim.duration = dur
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
		// Bar already owns the top 28px via exclusiveZone: 0 sits 100% flush.
		margins {
			top: 0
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

		Rectangle {
			id: sheet

			anchors.fill: parent
			color: UiPrefs.surface
			opacity: root.reveal

			transform: Translate {
				x: root.slideOffset
			}

			Column {
				anchors.fill: parent
				spacing: 0

				// ── Header ──────────────────────────────────────────────────
				Item {
					id: header

					width: parent.width
					height: 48

					Text {
						anchors {
							left: parent.left
							leftMargin: 20
							verticalCenter: parent.verticalCenter
						}
						text: "Control"
						color: Colors.foreground
						font.family: UiPrefs.displayFont
						font.pixelSize: 15
						font.weight: Font.DemiBold
					}

					Item {
						width: 24
						height: 24
						anchors {
							right: parent.right
							rightMargin: 16
							verticalCenter: parent.verticalCenter
						}

						Text {
							anchors.centerIn: parent
							text: "×"
							color: closeMouse.containsMouse ? Colors.error : Qt.alpha(Colors.foreground, 0.55)
							font.family: UiPrefs.font
							font.pixelSize: 18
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

				// ── Quick toggles (border-free tonal grid) ──────────────────
				Row {
					id: quickRow

					anchors.horizontalCenter: parent.horizontalCenter
					width: parent.width - 32
					height: 58
					spacing: 6

					readonly property real btnW: (width - spacing * 4) / 5

					ControlButton {
						width: quickRow.btnW
						height: quickRow.height
						icon: "󰤨"
						label: "Wi-Fi"
						active: Stats.wifiConnected
						onClicked: Quickshell.execDetached(["foot", "--app-id", "floating_impala", "impala"])
					}

					ControlButton {
						width: quickRow.btnW
						height: quickRow.height
						icon: "󰂯"
						label: "BT"
						active: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled
						onClicked: Quickshell.execDetached(["foot", "--app-id", "floating_bluetui", "bluetui"])
					}

					ControlButton {
						width: quickRow.btnW
						height: quickRow.height
						icon: "󰏘"
						label: "Pick"
						onClicked: Quickshell.execDetached(["hyprpicker", "-a", "-n"])
					}

					ControlButton {
						width: quickRow.btnW
						height: quickRow.height
						icon: NotificationHub.dnd ? "󰂛" : "󰂚"
						label: "DND"
						active: NotificationHub.dnd
						onClicked: NotificationHub.toggleDnd()
					}

					ControlButton {
						width: quickRow.btnW
						height: quickRow.height
						icon: UiPrefs.animationsEnabled ? "󰓅" : "󰌪"
						label: UiPrefs.animationMode === "auto"
							? (UiPrefs.powerSaver ? "Off*" : "Auto")
							: (UiPrefs.animationMode === "on" ? "On" : "Off")
						active: UiPrefs.animationsEnabled
						onClicked: UiPrefs.cycleAnimationMode()
					}
				}

				// ── Levels (volume & brightness) ────────────────────────────
				Column {
					id: levels

					width: parent.width
					topPadding: 16
					bottomPadding: 12
					spacing: 10

					Item {
						width: levels.width
						height: 24

						Text {
							id: volIcon

							x: 20
							width: 22
							anchors.verticalCenter: parent.verticalCenter
							text: Stats.muted ? "󰝟" : root.volumeIcon(Stats.volume)
							color: Stats.muted ? Colors.muted : Qt.alpha(Colors.foreground, 0.80)
							font.family: UiPrefs.iconFont
							font.pixelSize: 15

							MouseArea {
								anchors.fill: parent
								cursorShape: Qt.PointingHandCursor
								onClicked: Osd.toggleMute()
							}
						}

						ControlSlider {
							id: volumeSlider

							anchors {
								left: volIcon.right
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
								rightMargin: 20
								verticalCenter: parent.verticalCenter
							}
							width: 38
							horizontalAlignment: Text.AlignRight
							text: Math.round(volumeSlider.displayValue) + "%"
							color: Stats.muted ? Colors.muted : Qt.alpha(Colors.foreground, 0.86)
							font.family: UiPrefs.font
							font.pixelSize: 11
							font.weight: Font.Medium
						}
					}

					Item {
						width: levels.width
						height: 24

						Text {
							id: briIcon

							x: 20
							width: 22
							anchors.verticalCenter: parent.verticalCenter
							text: root.brightnessIcon(brightnessSlider.displayValue)
							color: Qt.alpha(Colors.foreground, 0.80)
							font.family: UiPrefs.iconFont
							font.pixelSize: 15
						}

						ControlSlider {
							id: brightnessSlider

							anchors {
								left: briIcon.right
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
								rightMargin: 20
								verticalCenter: parent.verticalCenter
							}
							width: 38
							horizontalAlignment: Text.AlignRight
							text: Math.round(brightnessSlider.displayValue) + "%"
							color: Qt.alpha(Colors.foreground, 0.86)
							font.family: UiPrefs.font
							font.pixelSize: 11
							font.weight: Font.Medium
						}
					}
				}

				// ── Media ───────────────────────────────────────────────────
				ControlMedia {
					id: media

					width: parent.width
				}

				// ── Notifications header ────────────────────────────────────
				Item {
					id: notifHeader

					width: parent.width
					height: 36

					Text {
						anchors {
							left: parent.left
							leftMargin: 20
							verticalCenter: parent.verticalCenter
						}
						text: "Notifications"
						color: Qt.alpha(Colors.foreground, 0.56)
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.DemiBold
					}

					Text {
						anchors {
							right: parent.right
							rightMargin: 20
							verticalCenter: parent.verticalCenter
						}
						visible: NotificationHub.count > 0
						text: String(NotificationHub.count)
						color: Colors.accent
						font.family: UiPrefs.font
						font.pixelSize: 11
						font.weight: Font.DemiBold
					}
				}

				// ── Notification feed ───────────────────────────────────────
				Item {
					width: parent.width
					height: Math.max(0, parent.height - header.height - quickRow.height - levels.height - media.height - notifHeader.height - footer.height)

					ListView {
						anchors {
							fill: parent
							leftMargin: 16
							rightMargin: 16
						}
						model: NotificationHub.history.slice()
						spacing: 8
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
						text: "No notifications"
						color: Qt.alpha(Colors.foreground, 0.36)
						font.family: UiPrefs.font
						font.pixelSize: 12
					}
				}

				// ── Footer actions ──────────────────────────────────────────
				Item {
					id: footer

					width: parent.width
					height: 56

					Row {
						anchors {
							fill: parent
							leftMargin: 16
							rightMargin: 16
							topMargin: 10
							bottomMargin: 12
						}
						spacing: 8

						Rectangle {
							width: (parent.width - 8) / 2
							height: parent.height
							radius: 8
							color: NotificationHub.dnd
								? UiPrefs.surfaceSelected
								: (dndMouse.containsMouse ? UiPrefs.surfaceHover : UiPrefs.surfaceRaised)

							Text {
								anchors.centerIn: parent
								text: NotificationHub.dnd ? "DND On" : "DND Off"
								color: NotificationHub.dnd ? Colors.accent : Colors.foreground
								font.family: UiPrefs.font
								font.pixelSize: 12
								font.weight: Font.Medium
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
							width: (parent.width - 8) / 2
							height: parent.height
							radius: 8
							color: clearMouse.containsMouse
								? Qt.alpha(Colors.error, 0.16)
								: UiPrefs.surfaceRaised

							Text {
								anchors.centerIn: parent
								text: "Clear all"
								color: clearMouse.containsMouse ? Colors.error : Colors.foreground
								font.family: UiPrefs.font
								font.pixelSize: 12
								font.weight: Font.Medium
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

		function toggleCenter() { NotificationHub.toggleCenter() }
		function openCenter() { NotificationHub.centerOpen = true }
		function closeCenter() { NotificationHub.centerOpen = false }
		function toggleDnd() { NotificationHub.toggleDnd() }
		function closeOldest() { NotificationHub.closeOldest() }
		function clearAll() { NotificationHub.clearAll() }
	}
}
