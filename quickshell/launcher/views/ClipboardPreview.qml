import QtQuick
import "../../services"

// Clipboard detail pane for the launcher: decoded text or image preview plus
// transient notices (delete/clear feedback).
Rectangle {
	id: pane

	property var item: null
	property string previewText: ""
	property string imageSource: ""
	property string notice: ""

	readonly property bool imageSelected: item !== null && item.image === true

	radius: 10
	color: Qt.alpha(Colors.foreground, 0.035)

	Flickable {
		visible: !pane.imageSelected
		anchors {
			fill: parent
			margins: 12
		}
		contentWidth: width
		contentHeight: previewText.implicitHeight
		clip: true
		boundsBehavior: Flickable.StopAtBounds

		Text {
			id: previewText

			width: parent.width
			text: pane.item
				? (pane.item.binary
					? "[binary clipboard entry]"
					: (pane.previewText || pane.item.preview || pane.item.name || ""))
				: ""
			color: Colors.foreground
			wrapMode: Text.Wrap
			textFormat: Text.PlainText
			font.family: "Inter"
			font.pixelSize: 12
			font.weight: Font.Normal
		}
	}

	Image {
		visible: pane.imageSelected && pane.imageSource !== ""
		anchors {
			fill: parent
			margins: 12
		}
		source: pane.imageSource
		fillMode: Image.PreserveAspectFit
		asynchronous: true
		cache: false
	}

	Text {
		visible: pane.imageSelected && pane.imageSource === ""
		anchors.centerIn: parent
		text: "Loading image..."
		color: Colors.muted
		font.family: "Inter"
		font.pixelSize: 12
		font.weight: Font.Normal
	}

	Rectangle {
		visible: pane.notice !== ""
		anchors {
			bottom: parent.bottom
			horizontalCenter: parent.horizontalCenter
			bottomMargin: 10
		}
		width: Math.min(parent.width - 24, noticeText.implicitWidth + 24)
		height: 26
		radius: 7
		color: Qt.alpha("#0a0b0a", 0.97)

		Text {
			id: noticeText

			anchors.centerIn: parent
			text: pane.notice
			color: Colors.accent
			font.family: "Inter"
			font.pixelSize: 10
			font.weight: Font.Medium
		}
	}
}
