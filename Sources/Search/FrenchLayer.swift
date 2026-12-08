import AppKit
import ObjectiveC
import SwiftUI

// Fork addition (not part of Office Commun's Search): the French interface.
//
// SwiftUI's Text("…"), Button("…") and Toggle("…") already look their text up
// in the app's Localizable.strings, so Localization/fr.lproj needs no code for
// them. What this file covers is the text AppKit shows on its own account —
// menu items, alert messages and buttons, tooltips — which is written as plain
// strings in the source and would stay English. It reads the same fr.lproj
// file and translates those strings as they are set, so no existing source
// file needs touching: the only other change is the one line that calls
// `FrenchLayer.install()` at launch (Links.swift), which keeps merges with the
// upstream project painless.
//
// Does nothing unless the Mac's language is French.
enum FrenchLayer {
    private static var table: [String: String] = [:]
    private struct Pattern { let prefix: String; let suffix: String; let regex: NSRegularExpression; let template: String }
    private static var patterns: [Pattern] = []
    private static var upper: [String: String] = [:]
    private static var installed = false

    static func install() {
        guard !installed, Bundle.main.preferredLocalizations.first?.hasPrefix("fr") == true,
              let path = Bundle.main.path(forResource: "Localizable", ofType: "strings",
                                          inDirectory: nil, forLocalization: "fr"),
              let strings = NSDictionary(contentsOfFile: path) as? [String: String]
        else { return }
        installed = true
        table = strings
        for (english, french) in strings where !english.contains("%") { upper[english.uppercased()] = french.uppercased() }
        for (english, french) in strings where english.contains("%@") || english.contains("%lld") {
            // “Close %lld Tabs” becomes ^Close (.+?) Tabs$, and the French is
            // filled with what was captured, in order.
            var regex = "^"
            var rest = Substring(english)
            while let hit = placeholder(in: rest) {
                regex += NSRegularExpression.escapedPattern(for: String(rest[..<hit.lowerBound])) + "(.+?)"
                rest = rest[hit.upperBound...]
            }
            regex += NSRegularExpression.escapedPattern(for: String(rest)) + "$"
            var template = ""
            var number = 0
            var tail = Substring(french)
            while let hit = placeholder(in: tail) {
                number += 1
                template += NSRegularExpression.escapedTemplate(for: String(tail[..<hit.lowerBound])) + "$\(number)"
                tail = tail[hit.upperBound...]
            }
            template += NSRegularExpression.escapedTemplate(for: String(tail))
            let head = english.range(of: "%").map { String(english[..<$0.lowerBound]) } ?? ""
            let last = english.range(of: "%@", options: .backwards)?.upperBound ?? english.range(of: "%lld", options: .backwards)?.upperBound
            let foot = last.map { String(english[$0...]) } ?? ""
            if let expression = try? NSRegularExpression(pattern: regex) {
                patterns.append(Pattern(prefix: head, suffix: foot, regex: expression, template: template))
            }
        }
        swap(NSMenuItem.self, #selector(setter: NSMenuItem.title), #selector(NSMenuItem.fr_setTitle(_:)))
        swap(NSMenu.self, #selector(NSMenu.addItem(_:)), #selector(NSMenu.fr_addItem(_:)))
        swap(NSMenu.self, #selector(NSMenu.insertItem(_:at:)), #selector(NSMenu.fr_insertItem(_:at:)))
        swap(NSMenu.self, #selector(setter: NSMenu.title), #selector(NSMenu.fr_setTitle(_:)))
        swap(NSButton.self, #selector(setter: NSButton.title), #selector(NSButton.fr_setTitle(_:)))
        swap(NSAlert.self, #selector(setter: NSAlert.messageText), #selector(NSAlert.fr_setMessageText(_:)))
        swap(NSAlert.self, #selector(setter: NSAlert.informativeText), #selector(NSAlert.fr_setInformativeText(_:)))
        swap(NSAlert.self, #selector(NSAlert.addButton(withTitle:)), #selector(NSAlert.fr_addButton(withTitle:)))
        swap(NSView.self, #selector(setter: NSView.toolTip), #selector(NSView.fr_setToolTip(_:)))
    }

    static func translate(_ text: String) -> String {
        guard installed, !text.isEmpty, text.utf16.count < 400 else { return text }
        if let known = table[text] { return known }
        let whole = NSRange(text.startIndex..., in: text)
        for pattern in patterns where text.hasPrefix(pattern.prefix) && text.hasSuffix(pattern.suffix) {
            if let hit = pattern.regex.firstMatch(in: text, range: whole), hit.range == whole {
                return pattern.regex.replacementString(for: hit, in: text, offset: 0, template: pattern.template)
            }
        }
        if let loud = upper[text] { return loud }
        return text
    }

    /// The first %@ or %lld in `text`.
    private static func placeholder(in text: Substring) -> Range<Substring.Index>? {
        let at = text.range(of: "%@"), count = text.range(of: "%lld")
        switch (at, count) {
        case let (a?, c?): return a.lowerBound < c.lowerBound ? a : c
        default: return at ?? count
        }
    }

    private static func swap(_ type: AnyClass, _ original: Selector, _ ours: Selector) {
        guard let a = class_getInstanceMethod(type, original), let b = class_getInstanceMethod(type, ours) else { return }
        method_exchangeImplementations(a, b)
    }
}

// After the exchange, calling fr_… runs the original implementation.
extension NSMenuItem {
    @objc fileprivate func fr_setTitle(_ title: String) { fr_setTitle(FrenchLayer.translate(title)) }
}
extension NSMenu {
    @objc fileprivate func fr_setTitle(_ title: String) { fr_setTitle(FrenchLayer.translate(title)) }
    @objc fileprivate func fr_addItem(_ item: NSMenuItem) { item.title = item.title; item.submenu.map { $0.title = $0.title }; fr_addItem(item) }
    @objc fileprivate func fr_insertItem(_ item: NSMenuItem, at index: Int) { item.title = item.title; item.submenu.map { $0.title = $0.title }; fr_insertItem(item, at: index) }
}
extension NSButton {
    @objc fileprivate func fr_setTitle(_ title: String) { fr_setTitle(FrenchLayer.translate(title)) }
}
extension NSAlert {
    @objc fileprivate func fr_setMessageText(_ text: String) { fr_setMessageText(FrenchLayer.translate(text)) }
    @objc fileprivate func fr_setInformativeText(_ text: String) { fr_setInformativeText(FrenchLayer.translate(text)) }
    @objc fileprivate func fr_addButton(withTitle title: String) -> NSButton { fr_addButton(withTitle: FrenchLayer.translate(title)) }
}
extension NSView {
    @objc fileprivate func fr_setToolTip(_ text: String?) { fr_setToolTip(text.map(FrenchLayer.translate)) }
}

// SwiftUI. Text("literal") is looked up in Localizable.strings by SwiftUI itself,
// but most of Search's text reaches Text as a String variable (a pane's title, a
// row's label), which SwiftUI shows as it is. These overloads, preferred for a
// String, send it through the same table first. Anything not in the table is
// shown unchanged, so page titles and addresses are never touched.
extension Text {
    init(_ text: String) { self.init(verbatim: FrenchLayer.translate(text)) }
}
extension SwiftUI.Button where Label == Text {
    init(_ title: String, action: @escaping @MainActor () -> Void) { self.init(action: action) { Text(title) } }
}
extension Toggle where Label == Text {
    init(_ title: String, isOn: Binding<Bool>) { self.init(isOn: isOn) { Text(title) } }
}
extension SwiftUI.Label where Title == Text, Icon == Image {
    init(_ title: String, systemImage name: String) { self.init { Text(title) } icon: { Image(systemName: name) } }
}
