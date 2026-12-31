import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // A sidebar beside a table of six columns stops being readable below
    // this, and Dart's layout should not have to cope with a window nobody
    // can usefully work in. Matches `minimumWindow` in lib/ui/theme.dart.
    self.minSize = NSSize(width: 980, height: 660)

    // Opens wide enough to show the register without being dragged first.
    self.setContentSize(NSSize(width: 1180, height: 780))
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
