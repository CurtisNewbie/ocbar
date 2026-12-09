import AppKit

class StatusBubble {
    private struct PanelKey: Hashable {
        let screen: ObjectIdentifier
        let position: BubblePosition?
        let compact: Bool
    }

    private var panels: [PanelKey: NSPanel] = [:]
    private var bubbles: [PanelKey: BubbleView] = [:]
    private var icons: [PanelKey: NSImageView] = [:]
    private var titles: [PanelKey: NSTextField] = [:]
    private var bodies: [PanelKey: NSTextField] = [:]
    private var closeButtons: [PanelKey: CloseButton] = [:]
    private var dismissWork: DispatchWorkItem?

    /// When the showing bubble's `dismissWork` is due, so a cut request can be compared against it:
    /// a shorter request re-arms the same shot, and anything that would land later is ignored.
    private var dismissDeadline = Date.distantPast
    private let bounceClearance: CGFloat = 6
    private let titleFont = NSFont.systemFont(ofSize: 14, weight: .semibold)
    private let cardPadding: CGFloat = 10
    private(set) var currentTitle: String?
    private var onClick: (@MainActor () -> Void)?

    func show(anchor: NSView?, layout: BubbleLayout, color: NSColor, symbol: String, background: NSColor, positions: [BubblePosition], seconds: TimeInterval, onClick: (@MainActor () -> Void)? = nil) {
        dismissWork?.cancel()
        currentTitle = layout.title
        self.onClick = onClick

        let screens = NSScreen.screens
        guard !screens.isEmpty else { return }

        let anchorScreen = anchor?.window?.screen
        let anchorFrame: NSRect? = {
            guard let anchor, let anchorWindow = anchor.window else { return nil }
            return anchorWindow.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        }()

        var activeKeys: Set<PanelKey> = []

        let placedPositions = bubblePositions(positions, islandEnabled: anchor == nil)

        let titleWidth = ceil((layout.title as NSString).size(withAttributes: [.font: titleFont]).width)
        let targetSize = NSSize(width: bubbleCardWidth(compact: layout.compact, titleWidth: titleWidth) + cardPadding * 2,
                                height: layout.height + cardPadding * 2)

        for screen in screens {
            let screenId = ObjectIdentifier(screen)
            let isAnchorScreen = screen == anchorScreen && anchorFrame != nil

            let keys: [PanelKey] = isAnchorScreen
                ? [PanelKey(screen: screenId, position: nil, compact: layout.compact)]
                : placedPositions.map { PanelKey(screen: screenId, position: $0, compact: layout.compact) }

            for key in keys {
                activeKeys.insert(key)
                let panel = panels[key] ?? makePanel(for: key, size: targetSize)
                guard let icon = icons[key], let titleLabel = titles[key], let bodyLabel = bodies[key], let bubble = bubbles[key] else { continue }
                if panel.contentView?.frame.size != targetSize {
                    panel.setContentSize(targetSize)
                }
                icon.image = iconImage(symbol: symbol, color: color)
                let (primary, secondary) = textColors(for: background)
                titleLabel.stringValue = layout.title
                titleLabel.textColor = primary
                bodyLabel.stringValue = layout.body ?? ""
                bodyLabel.textColor = secondary
                if let closeButton = closeButtons[key] {
                    closeButton.tintColor = secondary
                    closeButton.hoverTintColor = primary
                }
                if bubble.background != background {
                    bubble.background = background
                    bubble.needsDisplay = true
                }

                let panelSize = panel.frame.size
                var x: CGFloat
                let y: CGFloat
                if key.position == nil, let anchorFrame {
                    x = anchorFrame.midX - panelSize.width / 2
                    y = anchorFrame.minY - panelSize.height - bounceClearance
                } else {
                    let position = key.position ?? .topCenter
                    switch position {
                    case .topCenter:
                        x = screen.visibleFrame.midX - panelSize.width / 2
                        y = screen.visibleFrame.maxY - panelSize.height - bounceClearance
                    case .topLeft:
                        x = screen.visibleFrame.minX + 8
                        y = screen.visibleFrame.maxY - panelSize.height - bounceClearance
                    case .topRight:
                        x = screen.visibleFrame.maxX - panelSize.width - 8
                        y = screen.visibleFrame.maxY - panelSize.height - bounceClearance
                    case .bottomLeft:
                        x = screen.visibleFrame.minX + 8
                        y = screen.visibleFrame.minY + 8
                    case .bottomRight:
                        x = screen.visibleFrame.maxX - panelSize.width - 8
                        y = screen.visibleFrame.minY + 8
                    }
                }
                x = min(max(x, screen.visibleFrame.minX + 8), screen.visibleFrame.maxX - panelSize.width - 8)
                panel.setFrameOrigin(NSPoint(x: x, y: y))

                panel.alphaValue = 0
                panel.orderFrontRegardless()

                guard let contentView = panel.contentView else { continue }
                contentView.wantsLayer = true

                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.15
                    panel.animator().alphaValue = 1
                }

                let pop = CAKeyframeAnimation(keyPath: "transform.scale")
                pop.values = [0.7, 1.08, 0.96, 1.0]
                pop.keyTimes = [0, 0.6, 0.8, 1]
                pop.duration = 0.35
                pop.timingFunction = CAMediaTimingFunction(name: .easeOut)
                contentView.layer?.add(pop, forKey: "bubblePop")

                let bounce = CABasicAnimation(keyPath: "transform.translation.y")
                bounce.fromValue = 0
                bounce.toValue = 6
                bounce.duration = 0.6
                bounce.autoreverses = true
                bounce.repeatCount = .infinity
                bounce.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                bounce.beginTime = CACurrentMediaTime() + 0.35
                contentView.layer?.add(bounce, forKey: "bubblePulse")
            }
        }

        for (key, panel) in panels where !activeKeys.contains(key) {
            panel.orderOut(nil)
        }

        let work = DispatchWorkItem { [weak self] in
            self?.dismissAll()
        }
        dismissWork = work
        dismissDeadline = Date().addingTimeInterval(seconds)
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    /// Cut the showing announcement's hold to `seconds` from now, because the user is already
    /// looking at the terminal the reminder is about. `shortenedHold` owns the rule, and it is the
    /// same rule the island's alert uses: a request that is not strictly earlier than what remains
    /// is ignored, so repeated activations cannot keep a bubble alive.
    ///
    /// A no-op with nothing showing — the bubble is not armed here, so a cut cannot re-pop it.
    func shorten(to seconds: TimeInterval) {
        guard currentTitle != nil,
              let target = shortenedHold(armed: dismissDeadline, now: Date(),
                                         requested: seconds, minimum: 0)
        else { return }
        dismissWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.dismissAll()
        }
        dismissWork = work
        dismissDeadline = target
        DispatchQueue.main.asyncAfter(deadline: .now() + max(target.timeIntervalSinceNow, 0), execute: work)
    }

    func stopPulsing() {
        for panel in panels.values {
            panel.contentView?.layer?.removeAnimation(forKey: "bubblePulse")
        }
    }

    func dismiss(ifShowing title: String) {
        guard currentTitle == title else { return }
        currentTitle = nil
        dismissNow()
    }

    private func dismissAll() {
        // Nothing is showing any more, so the "nothing showing" guards see the truth even before
        // the deadline is consulted.
        currentTitle = nil
        for panel in panels.values {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.4
                panel.animator().alphaValue = 0
            }, completionHandler: {
                panel.orderOut(nil)
            })
        }
    }

    private func dismissNow() {
        dismissWork?.cancel()
        dismissDeadline = .distantPast
        dismissAll()
    }

    private func interact() {
        stopPulsing()
        dismissNow()
    }

    private func textColors(for background: NSColor) -> (primary: NSColor, secondary: NSColor) {
        if isDarkCard(background) {
            return (.white, NSColor.white.withAlphaComponent(0.7))
        }
        return (NSColor.black.withAlphaComponent(0.85), NSColor.black.withAlphaComponent(0.55))
    }

    private func iconImage(symbol: String, color: NSColor) -> NSImage {
        let size = NSSize(width: 34, height: 34)
        return NSImage(size: size, flipped: false) { rect in
            let tile = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
            color.withAlphaComponent(0.15).setFill()
            tile.fill()

            let cfg = NSImage.SymbolConfiguration(pointSize: 19, weight: .semibold)
            if let base = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) {
                let glyph = self.tint(base.withSymbolConfiguration(cfg) ?? base, color: color)
                let origin = NSPoint(x: rect.midX - glyph.size.width / 2,
                                     y: rect.midY - glyph.size.height / 2)
                glyph.draw(in: NSRect(origin: origin, size: glyph.size))
            }
            return true
        }
    }

    private func tint(_ image: NSImage, color: NSColor) -> NSImage {
        NSImage(size: image.size, flipped: false) { rect in
            image.draw(in: rect)
            NSGraphicsContext.current?.compositingOperation = .sourceAtop
            color.setFill()
            NSBezierPath(rect: rect).fill()
            return true
        }
    }

    private func makePanel(for key: PanelKey, size: NSSize) -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: size.width, height: size.height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovable = false
        panel.hidesOnDeactivate = false

        panels[key] = panel
        guard let contentView = panel.contentView else { return panel }

        let bubble = BubbleView(frame: contentView.bounds.insetBy(dx: cardPadding, dy: cardPadding))
        bubble.autoresizingMask = [.minXMargin, .maxXMargin, .minYMargin, .maxYMargin]
        bubble.onInteract = { [weak self] in
            self?.onClick?()
            self?.interact()
        }
        bubbles[key] = bubble
        contentView.addSubview(bubble)

        let icon = NSImageView()
        icon.imageScaling = .scaleProportionallyDown
        icon.translatesAutoresizingMaskIntoConstraints = false
        icons[key] = icon

        let titleLabel = NSTextField(labelWithString: "")
        titleLabel.font = titleFont
        titleLabel.textColor = .labelColor
        titleLabel.alignment = .left
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titles[key] = titleLabel

        let bodyLabel = NSTextField(labelWithString: "")
        bodyLabel.font = NSFont.systemFont(ofSize: 13)
        bodyLabel.textColor = .secondaryLabelColor
        bodyLabel.alignment = .left
        bodyLabel.lineBreakMode = .byTruncatingTail
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false
        bodies[key] = bodyLabel

        bubble.addSubview(icon)
        bubble.addSubview(titleLabel)
        bubble.addSubview(bodyLabel)

        let closeButton = CloseButton()
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.onClose = { [weak self] in
            self?.interact()
        }
        closeButtons[key] = closeButton
        bubble.closeButton = closeButton
        bubble.addSubview(closeButton)

        bodyLabel.isHidden = key.compact
        let textConstraints: [NSLayoutConstraint]
        if key.compact {
            textConstraints = [
                titleLabel.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 12),
                titleLabel.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -34),
                titleLabel.centerYAnchor.constraint(equalTo: bubble.centerYAnchor)
            ]
        } else {
            textConstraints = [
                titleLabel.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 12),
                titleLabel.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -34),
                titleLabel.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 13),
                bodyLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
                bodyLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
                bodyLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2)
            ]
        }

        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: bubble.leadingAnchor, constant: 14),
            icon.centerYAnchor.constraint(equalTo: bubble.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 34),
            icon.heightAnchor.constraint(equalToConstant: 34),

            closeButton.trailingAnchor.constraint(equalTo: bubble.trailingAnchor, constant: -8),
            closeButton.topAnchor.constraint(equalTo: bubble.topAnchor, constant: 8),
            closeButton.widthAnchor.constraint(equalToConstant: 18),
            closeButton.heightAnchor.constraint(equalToConstant: 18)
        ] + textConstraints)
        return panel
    }
}

private class BubbleView: NSView {
    var onInteract: (@MainActor () -> Void)?
    var background: NSColor = .windowBackgroundColor
    var closeButton: NSView?

    override func mouseDown(with event: NSEvent) {
        onInteract?()
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        guard bounds.contains(local) else { return nil }
        if let closeButton, closeButton.frame.contains(local) {
            return closeButton.hitTest(local)
        }
        return self
    }

    override func draw(_ dirtyRect: NSRect) {
        let radius: CGFloat = 16
        let path = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        background.withAlphaComponent(0.95).setFill()
        path.fill()
    }
}

private class CloseButton: NSView {
    var onClose: (@MainActor () -> Void)?
    var tintColor: NSColor = .secondaryLabelColor {
        didSet { needsDisplay = true }
    }
    var hoverTintColor: NSColor = .labelColor {
        didSet { needsDisplay = true }
    }
    private var hovering = false {
        didSet { needsDisplay = true }
    }
    private var tracking: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: bounds,
                                  options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                  owner: self, userInfo: nil)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }

    override func mouseDown(with event: NSEvent) {}

    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) {
            onClose?()
        }
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func draw(_ dirtyRect: NSRect) {
        if hovering {
            let circle = NSBezierPath(ovalIn: bounds.insetBy(dx: 1, dy: 1))
            tintColor.withAlphaComponent(0.15).setFill()
            circle.fill()
        }
        let r = bounds.insetBy(dx: 5, dy: 5)
        let x = NSBezierPath()
        x.lineWidth = 1.5
        x.lineCapStyle = .round
        x.move(to: NSPoint(x: r.minX, y: r.minY))
        x.line(to: NSPoint(x: r.maxX, y: r.maxY))
        x.move(to: NSPoint(x: r.minX, y: r.maxY))
        x.line(to: NSPoint(x: r.maxX, y: r.minY))
        (hovering ? hoverTintColor : tintColor).setStroke()
        x.stroke()
    }
}