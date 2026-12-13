import QtQuick
import Quickshell
import "./bridge"
import qs.Commons
import qs.Commons as Commons
import qs.Ui
// Qualified, because qs.Ui has a Panel of its own, which would win.
import "." as Local
import "./lib/Glyphs.mjs" as Glyphs
import "./lib/Settings.mjs" as Settings

// The bar button and the host of the panel. There is one of these per monitor;
// the notes belong to the plugin's service, which all of them share.
//
// Left click opens the panel, middle click starts a new note in it.
BarWidget {
  id: root
  moduleName: "lfs.relay-notes"

  readonly property var store: bar && bar.shell && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor(moduleName) : null
  // The widget's shell.json entry, with every setting filled in.
  readonly property var cfg: Settings.normalize(settings)
  readonly property int count: store ? store.notes.count : BoardControls.count

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // A note added from the command line takes the new note color, which only
  // the widget's settings know.
  onCfgChanged: if (store) store.settings = cfg
  onStoreChanged: if (store) store.settings = cfg

  // Applied here at once, then written to shell.json, which comes back
  // through the bar as the same value.
  function applySettings(next) {
    var entry = Settings.changed(next)
    entry.id = moduleName
    settings = entry
    if (bar && bar.shell && typeof bar.shell.updateEntryInline === "function") {
      bar.shell.updateEntryInline(moduleName, entry)
    }
  }

  function applySetting(key, value) {
    var patch = {}
    patch[key] = value
    applySettings(Settings.merge(settings, patch))
  }

  // ---- the contract shell.summon/hide/toggle and the bar rely on
  readonly property bool opened: store ? panel.opened : BoardControls.opened
  readonly property bool popoutSwitchClosing: panel.popoutSwitchClosing

  function request(action) {
    var window = button.QsWindow.window
    BoardControls.requested(action, window && window.screen ? window.screen.name : "")
  }
  function open() { if (store) panel.open(); else request("open") }
  function close() { if (store) panel.close(); else request("close") }
  function toggle() { if (store) panel.toggle(); else request("toggle") }
  function closeForPopoutSwitch() { if (store) panel.closeForPopoutSwitch(); else close() }

  function newNote() {
    if (!store) { request("new"); return }
    store.addNote({ body: "", color: cfg.defaultColor, focus: true })
    open()
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  Local.Panel {
    id: panel
    bar: root.bar
    moduleName: root.moduleName
    anchorItem: button
    hostWidget: root
    store: root.store
    cfg: root.cfg
    onSettingChanged: function(key, value) { root.applySetting(key, value) }
    // The style goes back to its defaults; the keys stay as the user set them.
    onResetRequested: root.applySettings({ prefix: root.cfg.prefix })
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: Glyphs.NOTE
    tooltipText: strings.tn("bar.tooltip", root.count).arg(Commons.I18n.formatNumber(root.count))
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) { root.bar.run('omarchy-launch-tui --title="Relay Notes" python3 "$HOME/.config/omarchy/plugins/lfs.relay-notes/accounts.py"'); return }
      if (mouseButton === Qt.MiddleButton) root.newNote()
      else root.toggle()
    }
  }
}
