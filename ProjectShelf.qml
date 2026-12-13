import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: shelf
  required property var host
  readonly property var projects: host.projectData.projects || []
  readonly property int gap: Style.space(14)
  readonly property int columns: Math.max(1, Math.min(projects.length, 3, Math.floor(width / Style.space(335))))
  property int page: 0
  readonly property int pages: Math.ceil(projects.length / columns)
  readonly property color accent: Commons.Color.accent
  function number(n) { return Commons.I18n.formatNumber(n) }
  onPagesChanged: page = 0
  onVisibleChanged: if (!visible) page = 0
  readonly property var shown: projects.slice(page * columns, (page + 1) * columns)
  readonly property real cover: shown.some(p => p.images?.length) ?
    Math.min(Style.space(142), ((width - (columns - 1)*gap)/columns - Style.space(24))/3) : 0
  height: visible ? Style.space(204) + cover : 0

  component Caption: Text {
    textFormat: Text.PlainText
    color: shelf.host.ink
    font.family: shelf.host.sans
    font.pixelSize: Style.space(14)
    elide: Text.ElideRight
  }
  Caption {
    text: shelf.host.strings.t("projects.title") + "   ·   " + shelf.number(shelf.projects.length)
    font.weight: Font.DemiBold
    anchors.verticalCenter: paging.verticalCenter
  }
  Row {
    id: paging
    anchors.right: parent.right
    height: Style.space(28)
    spacing: Style.space(8)
    visible: shelf.pages > 1
    Repeater {
      model: [-1, 1]
      Rectangle {
        required property int modelData
        enabled: shelf.page + modelData >= 0 && shelf.page + modelData < shelf.pages
        opacity: enabled ? 1 : 0.35
        radius: height / 2
        height: paging.height
        width: Style.space(38)
        color: Qt.alpha(shelf.host.ink, arrow.containsMouse ? 0.2 : 0.1)
        Caption {
          anchors.centerIn: parent
          text: (parent.modelData < 0) !== Commons.I18n.rightToLeft ? "←" : "→"
        }
        MouseArea {
          id: arrow
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: shelf.page += parent.modelData
        }
      }
    }
  }
  Row {
    y: Style.space(38)
    spacing: shelf.gap
    Repeater {
      model: shelf.shown
      Rectangle {
        id: card
        required property var modelData
        required property int index
        readonly property int total: modelData.tasks.length
        readonly property int pad: Style.space(18)
        width: Math.floor((shelf.width - (shelf.columns - 1) * shelf.gap) / shelf.columns)
        height: Style.space(146) + shelf.cover
        radius: Style.space(16)
        color: Commons.Color.popups.background
        border.color: Qt.alpha(shelf.accent, hit.containsMouse ? 0.85 : 0.26)
        Behavior on border.color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
        Image {
          x: Style.space(12)
          y: x
          width: parent.width - 2*x
          height: shelf.cover
          asynchronous: true
          cache: false
          sourceSize: Qt.size(1000, 500)
          fillMode: Image.PreserveAspectFit
          source: card.modelData.images?.[0] || ""
        }
        Caption {
          id: count
          anchors.right: parent.right
          anchors.rightMargin: card.pad
          y: shelf.cover + Style.space(20)
          text: shelf.host.strings.t("projects.pending") + "  " + shelf.number(card.modelData.pending)
          color: shelf.accent
          font.weight: Font.DemiBold
        }
        Caption {
          x: card.pad
          y: shelf.cover + Style.space(16)
          width: count.x - x - Style.space(8)
          text: card.modelData.title
          font.pixelSize: Style.space(19)
          font.weight: Font.DemiBold
        }
        Column {
          x: card.pad
          y: shelf.cover + Style.space(52)
          width: parent.width - 2*x
          spacing: Style.space(8)
          Repeater {
            model: card.modelData.tasks.filter(t => !t.done).slice(0,2)
            Caption {
              required property var modelData
              width: parent.width
              text: "○   " + modelData.label
            }
          }
          Caption {
            visible: !card.modelData.pending
            width: parent.width
            color: shelf.host.inkDim
            text: card.total ? shelf.host.strings.t("projects.clear") : card.modelData.group
          }
        }
        Rectangle {
          x: card.pad
          y: shelf.cover + Style.space(122)
          width: parent.width - 2*x
          height: Style.space(5)
          radius: height/2
          color: shelf.host.chip
          Rectangle {
            height: parent.height
            radius: parent.radius
            width: card.total ? parent.width * (card.total - card.modelData.pending) / card.total : 0
            color: shelf.accent
          }
        }
        MouseArea {
          id: hit
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: shelf.host.openProject(shelf.page * shelf.columns + card.index)
        }
      }
    }
  }
}
