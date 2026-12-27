import SwiftUI
import WordModel

struct SentenceText: NSViewRepresentable, Equatable {
    final class Coordinator {
        var shown: SentenceText?
    }

    let pieces: [SentencePiece]
    let language: String

    private var hasRuby: Bool { pieces.contains { $0.segments.contains { !$0.ruby.isEmpty } } }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSTextView {
        let view = NSTextView(usingTextLayoutManager: true)
        view.isEditable = false
        view.drawsBackground = false
        view.textContainer?.lineFragmentPadding = 0
        return view
    }

    func updateNSView(_ view: NSTextView, context: Context) {
        guard context.coordinator.shown != self else { return }
        context.coordinator.shown = self
        view.textStorage?.setAttributedString(text)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSTextView, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, let layout = nsView.textLayoutManager else { return nil }
        nsView.textContainer?.size = CGSize(width: width, height: 0)
        layout.ensureLayout(for: layout.documentRange)
        return CGSize(width: width, height: layout.usageBoundsForTextContainer.height.rounded(.up))
    }

    private var text: NSAttributedString {
        let text = NSMutableAttributedString()
        for piece in pieces {
            for segment in piece.segments {
                text.append(NSAttributedString(string: segment.base, attributes: attributes(of: segment, isWord: piece.isWord)))
            }
        }
        let paragraph = NSMutableParagraphStyle()
        if hasRuby {
            paragraph.minimumLineHeight = LAYOUT.LINE_HEIGHT_WITH_RUBY
        } else {
            paragraph.lineSpacing = LAYOUT.LINE_SPACING
        }
        text.addAttribute(.paragraphStyle, value: paragraph, range: NSRange(location: 0, length: text.length))
        return text
    }

    private func attributes(of segment: RubySegment, isWord: Bool) -> [NSAttributedString.Key: Any] {
        var attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.sentence(language, isWord: isWord),
            .foregroundColor: isWord ? COLORS.ACCENT_IN_APPKIT : .labelColor,
        ]
        if !segment.ruby.isEmpty { attributes[.ruby] = Self.annotation(segment.ruby) }
        return attributes
    }

    private static func annotation(_ ruby: String) -> CTRubyAnnotation {
        let size = [kCTRubyAnnotationSizeFactorAttributeName: LAYOUT.RUBY_SIZE_IN_BASE_SIZES] as CFDictionary
        return CTRubyAnnotationCreateWithAttributes(.center, .none, .before, ruby as CFString, size)
    }
}

extension NSAttributedString.Key {
    fileprivate static let ruby = NSAttributedString.Key(kCTRubyAnnotationAttributeName as String)
}
