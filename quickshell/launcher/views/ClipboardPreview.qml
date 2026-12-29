import QtQuick
import "../../services"

// Tonal clipboard preview with live type badge and character/line metrics.
Rectangle {
	id: pane

	property var item: null
	property string previewText: ""
	property string imageSource: ""
	property string notice: ""

	readonly property bool imageSelected: item !== null && item.image === true
	readonly property string effectiveText: pane.item
		? (pane.item.binary
			? "[binary clipboard entry]"
			: (pane.previewText || pane.item.preview || pane.item.name || ""))
		: ""
	readonly property int lineCount: pane.effectiveText ? pane.effectiveText.split("\n").length : 0
	readonly property string kindLabel: pane.imageSelected
		? "IMAGE"
		: (pane.item && pane.item.binary ? "BINARY" : "TEXT")

	radius: 12
	color: UiPrefs.surfaceRaised

	Item {
		id: header

		anchors {
			left: parent.left
			right: parent.right
			top: parent.top
			margins: 16
		}
		height: 22

		Rectangle {
			width: kindText.implicitWidth + 14
			height: 20
			radius: 5
			color: Qt.alpha(Colors.accent, 0.16)
			anchors.verticalCenter: parent.verticalCenter

			Text {
				id: kindText

				anchors.centerIn: parent
				text: pane.kindLabel
				color: Colors.accent
				font.family: UiPrefs.font
				font.pixelSize: 9
				font.weight: Font.Bold
				font.letterSpacing: 1.0
			}
		}

		Text {
			visible: !pane.imageSelected && !(pane.item && pane.item.binary) && pane.effectiveText.length > 0
			anchors {
				right: parent.right
				verticalCenter: parent.verticalCenter
			}
			text: pane.lineCount + (pane.lineCount === 1 ? " line" : " lines") + "  ·  " + pane.effectiveText.length + (pane.effectiveText.length === 1 ? " char" : " chars")
			color: Qt.alpha(Colors.foreground, 0.40)
			font.family: UiPrefs.font
			font.pixelSize: 10
		}
	}

	Flickable {
		visible: !pane.imageSelected
		anchors {
			left: parent.left
			right: parent.right
			top: header.bottom
			bottom: parent.bottom
			leftMargin: 16
			rightMargin: 16
			topMargin: 10
			bottomMargin: 16
		}
		contentWidth: width
		contentHeight: previewText.implicitHeight
		clip: true
		boundsBehavior: Flickable.StopAtBounds

		Text {
			id: previewText

			width: parent.width
			text: pane.effectiveText
			color: Qt.alpha(Colors.foreground, 0.88)
			wrapMode: Text.Wrap
			textFormat: Text.PlainText
			font.family: UiPrefs.monoFont
			font.pixelSize: 12
			lineHeight: 1.38
		}
	}

	Image {
		visible: pane.imageSelected && pane.imageSource !== ""
		anchors {
			left: parent.left
			right: parent.right
			top: header.bottom
			bottom: parent.bottom
			margins: 16
			topMargin: 10
		}
		source: pane.imageSource
		fillMode: Image.PreserveAspectFit
		asynchronous: true
		cache: false
	}

	Text {
		visible: pane.imageSelected && pane.imageSource === ""
		anchors.centerIn: parent
		text: "Loading image…"
		color: Qt.alpha(Colors.foreground, 0.46)
		font.family: UiPrefs.font
		font.pixelSize: 12
	}

	Rectangle {
		visible: pane.notice !== ""
		anchors {
			bottom: parent.bottom
			horizontalCenter: parent.horizontalCenter
			bottomMargin: 14
		}
		width: Math.min(parent.width - 24, noticeText.implicitWidth + 20)
		height: 26
		radius: 7
		color: UiPrefs.surfaceDeep

		Text {
			id: noticeText

			anchors.centerIn: parent
			text: pane.notice
			color: Colors.accent
			font.family: UiPrefs.font
			font.pixelSize: 11
			font.weight: Font.Medium
		}
	}
}
