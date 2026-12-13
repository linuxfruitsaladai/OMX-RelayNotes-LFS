pragma Singleton
import QtQuick

// A replacement bar has no access to the service object. Share only
// display state and UI commands, never the note model or its contents.
QtObject {
  property bool opened: false
  property int count: 0
  signal requested(string action, string screenName)
}
