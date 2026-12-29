import QtQuick
import Quickshell
import "../common"
import "../services"

BarChunk {
	id: root

	// 0 = time, 1 = date only, 2 = date + calendar
	property int mode: 0
	property bool calendarOpen: false
	readonly property bool showDate: mode > 0

	function cycleMode() {
		root.mode = (root.mode + 1) % 3
	}

	function stepMode(direction) {
		root.mode = (root.mode + (direction > 0 ? 1 : 2)) % 3
	}

	function sameDay(left, right) {
		return left.getFullYear() === right.getFullYear()
			&& left.getMonth() === right.getMonth()
			&& left.getDate() === right.getDate()
	}

	function buildMonth(year, month, today) {
		const first = new Date(year, month, 1)
		const offset = (first.getDay() + 6) % 7
		const days = []

		for (let index = 0; index < 42; ++index) {
			const date = new Date(year, month, 1 - offset + index)
			const inMonth = date.getMonth() === month
			days.push({
				day: inMonth ? date.getDate() : 0,
				today: inMonth && root.sameDay(date, today),
			})
		}

		return {
			name: Qt.formatDateTime(first, "MMMM"),
			days: days,
		}
	}

	function buildYear(now) {
		const today = new Date(now.getFullYear(), now.getMonth(), now.getDate())
		const months = []

		for (let month = 0; month < 12; ++month)
			months.push(root.buildMonth(now.getFullYear(), month, today))

		return months
	}

	readonly property var calendarMonths: root.buildYear(clock.date)
	readonly property var weekdayLabels: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

	text: root.showDate ? Qt.formatDateTime(clock.date, "ddd dd MMM yyyy") : Qt.formatDateTime(clock.date, "HH:mm")
	horizontalPadding: 15
	fontSize: 14
	letterSpacing: 0.4

	SystemClock {
		id: clock

		precision: SystemClock.Minutes
	}

	Timer {
		id: calendarCloseTimer

		interval: 220
		onTriggered: root.calendarOpen = false
	}

	MouseArea {
		id: clockMouse

		anchors.fill: parent
		cursorShape: Qt.PointingHandCursor
		acceptedButtons: Qt.LeftButton | Qt.RightButton
		hoverEnabled: true
		onEntered: {
			if (root.mode !== 2)
				return

			calendarCloseTimer.stop()
			root.calendarOpen = true
		}
		onExited: calendarCloseTimer.restart()
		onClicked: (mouse) => {
			if (mouse.button === Qt.LeftButton) {
				LifeHub.toggleDrawer()
			} else {
				Quickshell.execDetached(["foot", "--app-id=peaclock", "peaclock"])
			}
		}
		onWheel: (wheel) => {
			if (wheel.angleDelta.y !== 0)
				root.stepMode(wheel.angleDelta.y > 0 ? 1 : -1)
		}
	}

	onModeChanged: {
		calendarCloseTimer.stop()
		root.calendarOpen = root.mode === 2
	}

	// Subtle Life-OS attention accent: a 2px line at the bar's bottom edge,
	// fully hidden when nothing needs attention. Not a button — the clock
	// itself remains the click target.
	Rectangle {
		id: lifeAccent

		anchors {
			bottom: parent.bottom
			horizontalCenter: parent.horizontalCenter
		}
		width: 22
		height: 2
		radius: 1
		color: Colors.accent
		// The drawer morphs directly out of this line; while the drawer overlay
		// owns that spot, let the morphing seed stand in for it.
		opacity: !LifeHub.drawerOpen && LifeHub.needsAttention ? 0.9 : 0
		visible: opacity > 0

		Behavior on opacity {
			NumberAnimation {
				duration: UiPrefs.animDuration(180)
				easing.type: Easing.OutCubic
			}
		}
	}

	PopupWindow {
		id: calendarPopup

		readonly property int currentMonthIndex: clock.date.getMonth()
		readonly property var currentMonthData: root.calendarMonths[currentMonthIndex]

		visible: root.calendarOpen
		anchor.item: root
		anchor.edges: Edges.Bottom
		anchor.gravity: Edges.Bottom
		anchor.margins.top: 4
		anchor.adjustment: PopupAdjustment.Slide
		implicitWidth: 780
		implicitHeight: 368
		color: "transparent"
		grabFocus: false

		Rectangle {
			anchors.fill: parent
			radius: UiPrefs.radiusSheet
			color: UiPrefs.surfaceDense

			HoverHandler {
				onHoveredChanged: {
					if (hovered)
						calendarCloseTimer.stop()
					else
						calendarCloseTimer.restart()
				}
			}

			Row {
				anchors.fill: parent
				anchors.margins: 20
				spacing: 22

				// ── Left hero: Today + readable current month ───────────────
				Rectangle {
					width: 266
					height: parent.height
					radius: UiPrefs.radiusControl
					color: UiPrefs.surfaceRaised

					Column {
						anchors {
							fill: parent
							margins: 18
						}
						spacing: 12

						Row {
							spacing: 12

							Text {
								height: 50
								verticalAlignment: Text.AlignVCenter
								text: Qt.formatDateTime(clock.date, "dd")
								color: Colors.accent
								font.family: UiPrefs.displayFont
								font.pixelSize: 44
								font.weight: Font.Bold
							}

							Column {
								anchors.verticalCenter: parent.verticalCenter
								spacing: 1

								Text {
									text: Qt.formatDateTime(clock.date, "dddd")
									color: Colors.foreground
									font.family: UiPrefs.displayFont
									font.pixelSize: 15
									font.weight: Font.DemiBold
								}

								Text {
									text: Qt.formatDateTime(clock.date, "MMMM yyyy")
									color: Qt.alpha(Colors.foreground, 0.56)
									font.family: UiPrefs.font
									font.pixelSize: 12
								}
							}
						}

						Row {
							width: parent.width
							height: 18

							Repeater {
								model: root.weekdayLabels

								delegate: Text {
									required property var modelData

									width: parent.width / 7
									text: modelData
									color: Qt.alpha(Colors.foreground, 0.38)
									horizontalAlignment: Text.AlignHCenter
									font.family: UiPrefs.font
									font.pixelSize: 10
									font.weight: Font.DemiBold
								}
							}
						}

						Grid {
							width: parent.width
							columns: 7
							rows: 6
							columnSpacing: 0
							rowSpacing: 4

							Repeater {
								model: calendarPopup.currentMonthData ? calendarPopup.currentMonthData.days : []

								delegate: Rectangle {
									required property var modelData

									width: parent.width / 7
									height: 28
									radius: 7
									color: modelData.today ? Colors.accent : "transparent"

									Text {
										anchors.centerIn: parent
										text: modelData.day > 0 ? modelData.day : ""
										color: modelData.today ? Colors.background : Qt.alpha(Colors.foreground, 0.86)
										font.family: UiPrefs.font
										font.pixelSize: 11
										font.weight: modelData.today ? Font.Bold : Font.Medium
									}
								}
							}
						}
					}
				}

				// ── Right: compact year overview ────────────────────────────
				Column {
					width: parent.width - 266 - 22
					height: parent.height
					spacing: 12

					Text {
						text: String(clock.date.getFullYear())
						color: Qt.alpha(Colors.foreground, 0.62)
						font.family: UiPrefs.displayFont
						font.pixelSize: 14
						font.weight: Font.DemiBold
					}

					Grid {
						width: parent.width
						columns: 4
						rows: 3
						columnSpacing: 14
						rowSpacing: 10

						Repeater {
							model: root.calendarMonths

							delegate: Column {
								required property var modelData
								required property int index

								readonly property bool isCurrent: index === calendarPopup.currentMonthIndex

								width: (parent.width - 42) / 4
								spacing: 3

								Text {
									width: parent.width
									text: String(modelData.name).slice(0, 3)
									color: isCurrent ? Colors.accent : Qt.alpha(Colors.foreground, 0.72)
									font.family: UiPrefs.displayFont
									font.pixelSize: 10
									font.weight: Font.DemiBold
								}

								Grid {
									width: parent.width
									columns: 7
									rows: 6
									columnSpacing: 0
									rowSpacing: 1

									Repeater {
										model: modelData.days

										delegate: Rectangle {
											required property var modelData

											width: parent.width / 7
											height: 11
											radius: 3
											color: modelData.today ? Colors.accent : "transparent"

											Text {
												anchors.centerIn: parent
												text: modelData.day > 0 ? modelData.day : ""
												color: modelData.today ? Colors.background : Qt.alpha(Colors.foreground, 0.68)
												font.family: UiPrefs.font
												font.pixelSize: 7
												font.weight: modelData.today ? Font.Bold : Font.Normal
											}
										}
									}
								}
							}
						}
					}
				}
			}
		}
	}
}
