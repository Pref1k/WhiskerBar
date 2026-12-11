// CatImages.swift - embedded menu bar icons.

import Cocoa

/// The two menu bar icons (template images: macOS tints them for light and dark menu bars).
/// 32x36 px bitmaps shown at 16x18 pt, i.e. 1:1 pixels on Retina displays.
/// Source files: Icons/cat_awake.png and Icons/cat_sleep.png.
enum CatImages {
    /// Shown while the icons are visible (awake cat).
    static let awake: NSImage? = make(awakeB64)
    /// Shown while the icons are hidden (sleeping cat).
    static let sleeping: NSImage? = make(sleepB64)

    private static let awakeB64 = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAkCAYAAADo6zjiAAAB7klEQVR42sWXQStEURTHfx7GbGwUVlOyshEpK5Gs2EhKSZGUspSVLKx8AFHKB6B8ARslaaihJLGYiJIspFkpaWRszqvX68275753jVO3effec+//f8495547oJcK8Ewyycr66fCEZ7lRTjaykUHgsxqel9AiLYll4DTQryeFVEItb9Bfj1gzE1ZqSEFoQGLiRSzzvfkDlGXeiJeGgB8TuTQbeNRWsv9N4CPpwqWIgErSzl1lQAUoArcGwOuIsTkXBB6APqAXuKoCfgh0AfN/QYAq31E6ZaA1ML6oTcNmsXAsRqfOcFPWAV+huVngAsgAl3FWrwIFoBRjHQYP+HMjobkr4Ebr/rWYIAuCnwCbwLf0v4CeiDUF7T2wAhwBLcC2oijtSfG5kH5GsiAob8AZcAAca6xvkt9dZZ5jmC8BE6LXr7kJh4At4E6qWzV5AoYFpC1Gb0P0dkwBaHspmVpTaI9uUxq5eIyoMLw/Bgd4dFXJ0hShfFrwVweV0P58UrpeheXVCNwYhAvy6AhL3hHOpzbAOh0GnvH8fQ8EFcqB745aPRR9lpMW1rdbWD+uJTDsyP39WvdHAfVYEAB4V1RE1b/X4IIpCwIlFwQA7i3d/C3r9l0RsD3zaWBU8WK2JlFMkN/a8cYkKXqkIPCTxgu/U3eKTzrtqVAAAAAASUVORK5CYII="
    private static let sleepB64 = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAkCAYAAADo6zjiAAAB2klEQVR42sWWPUsDQRCGn8TPRkErQQI2kWiTJqLYpA0KQcHPQgtBEH+BCKKkEESRFIKVYCWIjVhb+ANEtBGLlGIV7SWas9nAsm4uc3uX5IUtMpmZfWd3550DGQqAB6Rww4mKd8axSuABiwFj77VYZxS1JB6wIox7MOKccWok8oCtBjFnlph/6AxB6hwYAqpGviowCqxKkkgJ/Nax7xMScaFfF02ClMB3uwlMRLTfpEvQkeU1h1mBTyBOEyFJXqVNiAO9wLNxhJWQV7Cm8gIQ8yHwBQxY7LPAAtANvAIZYN7wWQZmVBGPSjXHLEK2LTmJJ0sVe8AuUPKpdEct056XXsEBcFeHgLluVUy+gV9Zncg1kG1EoDZ2e4ArYXs18ikov1Tt28KvC26AOeAC6Ac+fXw71AbDwIvPd0EGuAT6gDfJNawbv5OOL3/EyJNzbc1Nh82TUenCuGP1lSg2T4QUn1JYAuWoh1AQZJsxBSVSjNbbUSDmMg1/WjHxdAVLWASmadXXCOhHrLfMYKvmfq36Yh27bS0FeHw5KYGpAATeff47DNp+unNaSMBv+hGUwIYRMN1KAjHHXvcsD1jP6Um1Jh5AkHSk1XCKXMg+HORVaneSYk9whZ7Qbt3rD5HhWfdQwIz8AAAAAElFTkSuQmCC"

    private static func make(_ b64: String) -> NSImage? {
        guard let d = Data(base64Encoded: b64), let rep = NSBitmapImageRep(data: d) else { return nil }
        let size = NSSize(width: CGFloat(rep.pixelsWide) / 2, height: CGFloat(rep.pixelsHigh) / 2)
        rep.size = size
        let img = NSImage(size: size)
        img.addRepresentation(rep)
        img.isTemplate = true
        return img
    }
}
