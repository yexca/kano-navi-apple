import Foundation
import KanoNaviCore
import Testing

@testable import KanoNavi

/// Which translation an article shows for each content language.
struct LineBlogTranslationTests {
    typealias Fixtures = LineBlogFixtures

    @Test(arguments: [
        (ContentLocale.en, true, LineBlogReadingMode.both, LineBlogTranslationDisplay.both(.en)),
        (.en, true, .translation, .translation(.en)), (.en, true, .original, .original),
        (.en, false, .both, .original), (.en, false, .translation, .original),
        (.zhHans, true, .both, .both(.zhHans)), (.zhHans, true, .translation, .translation(.zhHans)),
        (.ja, true, .both, .original), (.ja, true, .translation, .original),
    ])
    func readingModeAppliesOnlyWhereATranslationIsOffered(
        content: ContentLocale, isOffered: Bool, mode: LineBlogReadingMode,
        expected: LineBlogTranslationDisplay
    ) {
        #expect(LineBlogTranslationDisplay(content: content, isOffered: isOffered, mode: mode) == expected)
    }

    @Test func translationIsOfferedForATranslatedParagraph() throws {
        let layout = try Fixtures.layout(
            Fixtures.paragraph(Fixtures.text("本文"), english: [[Fixtures.text("Body")]]))
        let title = LocalizedText(ja: "題名", zhCN: nil, en: nil)

        #expect(LineBlogTranslationDisplay.isOffered(content: .en, title: title, layout: layout))
        #expect(LineBlogTranslationDisplay.isOffered(content: .zhHans, title: title, layout: layout) == false)
    }

    @Test func translationIsOfferedForATranslatedTitleAlone() throws {
        let layout = try Fixtures.layout(Fixtures.paragraph(Fixtures.text("署名")))
        let title = LocalizedText(ja: "題名", zhCN: nil, en: "Title")

        #expect(LineBlogTranslationDisplay.isOffered(content: .en, title: title, layout: layout))
        #expect(
            LineBlogTranslationDisplay.isOffered(content: .zhHans, title: title, layout: layout) == false,
            "nothing in Chinese: no switch and no note")
    }

    @Test func translationIsNotOfferedWhenTheTitleOnlyRepeatsTheOriginal() throws {
        let layout = try Fixtures.layout(Fixtures.paragraph(Fixtures.text("署名")))
        let title = LocalizedText(ja: "🎈🎈", zhCN: nil, en: "🎈🎈")

        #expect(LineBlogTranslationDisplay.isOffered(content: .en, title: title, layout: layout) == false)
    }

    @Test func japaneseIsNeverOfferedATranslation() throws {
        let layout = try Fixtures.layout(
            Fixtures.paragraph(Fixtures.text("本文"), english: [[Fixtures.text("Body")]]))
        let title = LocalizedText(ja: "題名", zhCN: "标题", en: "Title")

        #expect(LineBlogTranslationDisplay.isOffered(content: .ja, title: title, layout: layout) == false)
    }

    @Test func paragraphShowsTheTranslationOfTheChosenLanguageOnly() throws {
        let article = try Fixtures.article(
            Fixtures.paragraph(
                Fixtures.text("こんにちは"), chinese: [[Fixtures.text("你好")]], english: [[Fixtures.text("Hello")]])
        )
        let layout = LineBlogArticleLayout(article: article)
        guard case .paragraph(let paragraph)? = layout.blocks.first?.content else {
            Issue.record("expected a paragraph")
            return
        }

        #expect(paragraph.translation(in: .en).map(\.plainText) == ["Hello"])
        #expect(paragraph.translation(in: .zhHans).map(\.plainText) == ["你好"])
        #expect(paragraph.translation(in: .ja).isEmpty, "Japanese is the original")
        #expect(paragraph.translation(in: nil).isEmpty)
    }

    @Test func paragraphWithoutATranslationInTheLanguageShowsNone() throws {
        let article = try Fixtures.article(
            Fixtures.paragraph(Fixtures.text("署名"), english: [[Fixtures.text("Signature")]]),
            ["type": "paragraph", "content": [Fixtures.text("本文")], "translations": NSNull()])
        let paragraphs = LineBlogArticleLayout(article: article).blocks.compactMap { block in
            if case .paragraph(let paragraph) = block.content { paragraph } else { nil }
        }

        #expect(paragraphs.map { $0.translation(in: .zhHans).count } == [0, 0])
        #expect(paragraphs.map { $0.translation(in: .en).count } == [1, 0])
    }

    // MARK: Paragraphs

    @Test func bothLanguagesPutTheTranslationAfterTheWholeParagraph() throws {
        let paragraph = try paragraph(
            Fixtures.paragraph(
                Fixtures.text("前"), Fixtures.image("photo.jpg"), Fixtures.text("後"),
                english: [[Fixtures.text("Before and after")]]))

        #expect(kinds(paragraph.pieces(for: .both(.en))) == ["前", "figures", "後", "under: Before and after"])
        #expect(kinds(paragraph.pieces(for: .original)) == ["前", "figures", "後"])
    }

    @Test func translationAloneTakesTheFirstTextsPlaceAndKeepsThePictures() throws {
        let paragraph = try paragraph(
            Fixtures.paragraph(
                Fixtures.image("photo.jpg"), Fixtures.text("一"), Fixtures.image("photo2.jpg"),
                Fixtures.text("二"), english: [[Fixtures.text("One and two")]]))

        #expect(
            kinds(paragraph.pieces(for: .translation(.en))) == ["figures", "alone: One and two", "figures"])
    }

    @Test func paragraphWithoutATranslationStaysInJapanese() throws {
        let paragraph = try paragraph(
            Fixtures.paragraph(Fixtures.text("鹿乃"), english: [[Fixtures.text("Kano")]]))

        #expect(kinds(paragraph.pieces(for: .translation(.zhHans))) == ["鹿乃"])
    }

    @Test func translationThatLostALinkShowsBothLanguages() throws {
        let link = Fixtures.link("https://example.com/page", Fixtures.text("こちら"))
        let lost = try paragraph(Fixtures.paragraph(link, english: [[Fixtures.text("Here")]]))
        let kept = try paragraph(
            Fixtures.paragraph(
                link, english: [[Fixtures.link("https://example.com/page", Fixtures.text("Here"))]]))

        #expect(kinds(lost.pieces(for: .translation(.en))) == ["こちら", "under: Here"])
        #expect(kinds(kept.pieces(for: .translation(.en))) == ["alone: Here"])
    }

    // MARK: Titles

    @Test func readerTitleFollowsTheLanguagesShown() {
        let title = LocalizedText(ja: "合成の題名", zhCN: "合成标题", en: "Synthetic Title")

        let both = LineBlogTitle(title, display: .both(.en))
        #expect(both.original == "合成の題名")
        #expect(both.translated == "Synthetic Title")
        let alone = LineBlogTitle(title, display: .translation(.zhHans))
        #expect(alone.original == nil)
        #expect(alone.translated == "合成标题")
        let original = LineBlogTitle(title, display: .original)
        #expect(original.original == "合成の題名")
        #expect(original.translated == nil)
    }

    @Test(arguments: [LineBlogTranslationDisplay.both(.en), .translation(.en)])
    func titleWithoutATranslationOfItsOwnStaysAsWritten(display: LineBlogTranslationDisplay) {
        for title in [
            LocalizedText(ja: "🎈🎈", zhCN: nil, en: "🎈🎈"), LocalizedText(ja: "🎈🎈", zhCN: nil, en: ""),
        ] {
            #expect(LineBlogTitle(title, display: display).original == "🎈🎈")
            #expect(LineBlogTitle(title, display: display).translated == nil)
        }
    }

    @Test func readerTitleFallsBackWhenTheArchiveHasNoJapaneseTitle() {
        #expect(
            LineBlogTitle(LocalizedText(ja: nil, zhCN: "标题", en: "Title"), display: .original).original
                == "Title")
        #expect(LineBlogTitle(LocalizedText(), display: .both(.en)).original == nil)
    }

    @Test(arguments: [
        (ContentLocale.ja, "合成の題名"), (.en, "Synthetic Title"), (.zhHans, "合成の題名"),
    ])
    func listTitleIsInTheContentLanguageOrElseTheJapaneseOriginal(locale: ContentLocale, expected: String) {
        let title = LocalizedText(ja: "合成の題名", zhCN: nil, en: "Synthetic Title")

        #expect(LineBlogTitle.listTitle(title, locale: locale) == expected)
    }

    // MARK: Helpers

    private func paragraph(_ block: Fixtures.JSON) throws -> LineBlogReaderParagraph {
        let content = try #require(try Fixtures.layout(block).blocks.first?.content)
        guard case .paragraph(let paragraph) = content else {
            throw NotAParagraph()
        }
        return paragraph
    }

    private struct NotAParagraph: Error {}

    /// Each piece as its text, with where a translation stands.
    private func kinds(_ pieces: [LineBlogParagraphPiece]) -> [String] {
        pieces.map { piece in
            switch piece {
            case .original(let text): text.plainText
            case .translation(let text): "under: " + text.plainText
            case .translationAlone(let text): "alone: " + text.plainText
            case .figures: "figures"
            }
        }
    }
}
