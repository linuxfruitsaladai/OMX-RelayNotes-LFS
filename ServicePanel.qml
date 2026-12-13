import QtQuick
import "./bridge"
import "./lib/Settings.mjs" as Settings

Panel {
    required property var serviceRoot
    moduleName: serviceRoot.moduleId
    store: serviceRoot
    cfg: Settings.normalize(serviceRoot.settings)
    onOpenedChanged: BoardControls.opened = opened
    onSettingChanged: function(key, value) {
      var patch = {}
      patch[key] = value
      apply(Settings.merge(serviceRoot.settings, patch))
    }
    onResetRequested: apply({prefix: cfg.prefix})
    function apply(next) {
      var entry = Settings.changed(next)
      entry.id = moduleName
      serviceRoot.settings = Settings.normalize(entry)
      if (serviceRoot.shell) serviceRoot.shell.updateEntryInline(moduleName, entry)
    }
}
