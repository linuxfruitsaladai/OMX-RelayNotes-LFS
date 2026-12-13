import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Rectangle {
  id: root
  required property var board
  signal leave()
  readonly property var dataSet: board.projectData
  property var projects: dataSet.projects || []
  property int selected: 0
  property int filter: 0
  readonly property var project: projects[selected] || null
  readonly property bool compact: width < Style.space(720)
  readonly property color ink: board.ink
  readonly property color muted: Qt.alpha(ink, 0.66)
  readonly property color accent: Commons.Color.accent
  readonly property int pad: Style.space(compact ? 14 : 26)
  function trKey(key) { return board.strings.t("projects." + key) }
  function number(n) { return Commons.I18n.formatNumber(n) }
  function navigate(dx, dy) {
    if (!project) return
    if (dy) {
      selected = Math.max(0, Math.min(projects.length - 1, selected + dy))
      navigation.positionViewAtIndex(selected, ListView.Contain)
    }
    if (dx) {
      filter = (filter + dx + 3) % 3
      tasks.positionViewAtBeginning()
    }
  }
  function openNote() {
    if (project && project.uri.startsWith("obsidian://open?") && Qt.openUrlExternally(project.uri))
      leave()
  }
  function refresh() { board.readProjects() }
  color: Commons.Color.popups.background
  radius: Style.space(20)
  border.color: Qt.alpha(ink, 0.12)
  MouseArea { anchors.fill: parent }
  Component.onCompleted: {
    selected = board.projectIndex
    navigation.positionViewAtIndex(selected, ListView.Contain)
    enter.start()
  }
  NumberAnimation {
    id: enter
    target: root
    property: "opacity"
    from: 0
    to: 1
    duration: Style.duration(180)
    easing.type: Easing.OutCubic
  }
  component Label: Text {
    textFormat: Text.PlainText
    font.family: root.board.sans
    font.pixelSize: Style.space(15)
    color: root.ink
    elide: Text.ElideRight
  }
  component Action: Rectangle {
    id: action
    property string label
    property bool chosen: false
    signal clicked()
    width: caption.implicitWidth + Style.space(26)
    height: Style.space(36)
    radius: Style.space(10)
    color: Qt.alpha(chosen ? root.accent : root.ink, chosen ? 0.19 : hover.containsMouse ? 0.13 : 0.055)
    Behavior on color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    Label {
      id: caption
      anchors.centerIn: parent
      text: action.label
      font.pixelSize: Style.space(13)
      font.weight: Font.DemiBold
      color: action.chosen ? root.accent : root.ink
    }
    MouseArea {
      id: hover
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: action.clicked()
    }
  }

  Label {
    x: root.pad
    anchors.verticalCenter: refreshBtn.verticalCenter
    width: refreshBtn.x - 2 * x
    text: "Obsidian   /   " + (root.dataSet.vault || root.trKey("title"))
    color: root.muted
    font.weight: Font.DemiBold
  }
  Action {
    id: refreshBtn
    y: root.pad
    anchors.right: parent.right
    anchors.rightMargin: root.pad
    label: root.board.readingProjects ? "…" : root.trKey("refresh")
    onClicked: root.refresh()
  }
  Label {
    anchors.centerIn: parent
    width: parent.width - 2 * root.pad
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.Wrap
    visible: !root.project
    text: root.board.readingProjects ? "…" : root.trKey(root.dataSet.error || "empty")
  }
  ListView {
    id: navigation
    visible: !!root.project
    x: root.pad
    y: refreshBtn.y + refreshBtn.height + Style.space(20)
    width: root.compact ? root.width - 2*x : Math.min(root.width * 0.3, Style.space(300))
    height: root.compact ? Style.space(82) : root.height - y - root.pad
    orientation: root.compact ? ListView.Horizontal : ListView.Vertical
    spacing: Style.space(8)
    clip: true
    model: root.projects
    boundsBehavior: Flickable.StopAtBounds
    delegate: Rectangle {
      id: card
      required property var modelData
      required property int index
      property bool chosen: index === root.selected
      width: root.compact ? Style.space(222) : navigation.width
      height: Style.space(78)
      radius: Style.space(12)
      color: Qt.alpha(chosen ? root.accent : root.ink, chosen ? 0.15 : mouse.containsMouse ? 0.09 : 0.035)
      border.color: chosen ? Qt.alpha(root.accent, 0.42) : "transparent"
      Behavior on color { ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      Label {
        x: Style.space(16)
        y: Style.space(14)
        width: parent.width - 2*x
        text: card.modelData.title
        font.weight: Font.DemiBold
      }
      Label {
        x: Style.space(16)
        y: Style.space(42)
        width: parent.width - 2*x
        color: card.chosen ? root.accent : root.muted
        font.pixelSize: Style.space(13)
        text: root.trKey("pending") + "  " + root.number(card.modelData.pending) + "    /    " + root.number(card.modelData.tasks.length)
      }
      MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { root.selected = card.index; root.filter = 0 }
      }
    }
  }
  Item {
    id: detail
    visible: !!root.project
    x: root.compact ? root.pad : navigation.x + navigation.width + Style.space(34)
    y: navigation.y + (root.compact ? navigation.height + Style.space(8) : 0)
    width: root.width - x - root.pad
    height: root.height - y - root.pad
    readonly property var current: root.project || {title:"", group:"", pending:0, tasks:[]}
    readonly property int total: current.tasks.length
    readonly property int done: total - current.pending
    onCurrentChanged: { if (tasks) tasks.positionViewAtBeginning() }
    Label {
      width: openBtn.x - Style.space(10)
      text: detail.current.group + (detail.current.status ? "   ·   " + detail.current.status : "")
      color: root.muted
      font.pixelSize: Style.space(13)
    }
    Label {
      y: Style.space(21)
      width: openBtn.x - Style.space(10)
      text: detail.current.title
      font.pixelSize: Style.space(26)
      font.weight: Font.Bold
    }
    Action {
      id: openBtn
      anchors.right: parent.right
      y: Style.space(8)
      label: root.trKey("open") + "  ↗"
      chosen: true
      onClicked: root.openNote()
    }
    readonly property var images: current.images || []
    property int picture: 0
    onImagesChanged: picture = 0
    Image {
      id: banner
      y: Style.space(64)
      anchors.horizontalCenter: parent.horizontalCenter
      width: parent.width - (detail.images.length > 1 ? Style.space(110) : 0)
      height: detail.images.length ? Math.max(0, Math.min(width/3, detail.height - Style.space(320), Style.space(200))) : 0
      source: detail.images[detail.picture] || ""
      asynchronous: true
      cache: false
      sourceSize: Qt.size(1600, 900)
      fillMode: Image.PreserveAspectFit
    }
    Repeater {
      model: detail.images.length > 1 && banner.height > 0 ? [-1,1] : []
      Action {
        required property int modelData
        y: banner.y + (banner.height-height)/2
        x: modelData < 0 ? 0 : detail.width - width
        label: modelData < 0 ? "←" : "→"
        onClicked: detail.picture = (detail.picture + modelData + detail.images.length) % detail.images.length
      }
    }
    Label {
      y: banner.height + Style.space(75)
      color: root.muted
      text: root.trKey("progress").arg(root.number(detail.done)).arg(root.number(detail.total))
      font.pixelSize: Style.space(14)
    }
    Label {
      anchors.right: parent.right
      y: banner.height + Style.space(75)
      color: root.accent
      text: detail.total ? root.number(Math.round(100 * detail.done/detail.total)) + "%" : ""
      font.weight: Font.Bold
    }
    Rectangle {
      y: banner.height + Style.space(105)
      height: Style.space(7)
      width: parent.width
      color: Qt.alpha(root.ink, 0.09)
      radius: height/2
      Rectangle {
        height: parent.height
        radius: parent.radius
        color: root.accent
        width: detail.total ? parent.width * detail.done/detail.total : 0
        Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      }
    }
    Row {
      y: banner.height + Style.space(136)
      spacing: Style.space(6)
      Repeater {
        model: ["pending", "done", "all"]
        Action {
          required property int index
          required property string modelData
          label: root.trKey(modelData) + "  " + root.number([detail.current.pending,detail.done,detail.total][index])
          chosen: root.filter === index
          onClicked: { root.filter = index; tasks.positionViewAtBeginning() }
        }
      }
    }
    ListView {
      id: tasks
      y: banner.height + Style.space(188)
      width: parent.width
      height: Math.max(0,parent.height - y)
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      model: detail.current.tasks.filter(t => root.filter === 2 || t.done === (root.filter === 1))
      WheelScroll { flickable: tasks; stepHeight: Style.space(54) }
      Label {
        anchors.centerIn: parent
        visible: tasks.count === 0
        text: root.trKey(root.filter === 0 && detail.total ? "clear" : "none")
        color: root.muted
      }
      delegate: Item {
        id: task
        required property var modelData
        width: tasks.width
        height: description.implicitHeight + Style.space(modelData.section ? 52 : 32)
        Rectangle {
          width: parent.width
          height: 1
          color: Qt.alpha(root.ink, 0.09)
        }
        Label {
          y: Style.space(15)
          color: task.modelData.done ? root.accent : root.muted
          text: task.modelData.done ? "✓" : "○"
          font.pixelSize: Style.space(18)
        }
        Label {
          id: description
          x: Style.space(30)
          y: Style.space(16)
          width: parent.width - x
          text: task.modelData.label
          wrapMode: Text.Wrap
          color: task.modelData.done ? root.muted : root.ink
          font.strikeout: task.modelData.done
        }
        Label {
          x: description.x
          y: description.y + description.implicitHeight + Style.space(4)
          width: description.width
          text: task.modelData.section
          font.pixelSize: Style.space(12)
          color: root.muted
        }
      }
    }
  }
}
