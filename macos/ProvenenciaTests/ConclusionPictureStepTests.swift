import AppKit
import Foundation
import Testing
@testable import Provenencia

@Suite
struct ConclusionPictureStepTests {
    private typealias D = ReconciledValueDisplayTests

    private func tiles(_ ids: [String]) -> [ConclusionDetailPicture] {
        var detail = CatalogConclusionDetail(
            entity: CatalogCanonicalEntity(id: "e1", ref: "PER-7KD45", subjectTypeID: "t", label: ""),
            fields: [], memberCount: 1, summary: nil, derivedRows: []
        )
        detail.pictures = ids.map { D.picture($0, path: "objects/\($0)/x.png", title: "Source \($0)") }
        return ConclusionDetailGallery.tiles(
            from: detail,
            tileLabel: L10n.Conclusions.likenessLabel,
            leadTileLabel: L10n.Conclusions.likenessTileLabelLead,
            useAsLabel: L10n.Conclusions.useAsPortraitLabel,
            chosenBody: L10n.Conclusions.toastPortraitChosenBody
        )
    }

    private let seven = ["a", "b", "c", "d", "e", "f", "g"]

    @Test func stepsThroughTheGalleryWithoutWrapping() throws {
        let all = tiles(seven)
        let middle = try #require(ConclusionPictureStep(tiles: all, showing: "b"))
        #expect(middle.index == 1 && middle.count == 7)
        #expect(middle.previousID == "a" && middle.nextID == "c")
        #expect(middle.tile.id == "b")

        let first = try #require(ConclusionPictureStep(tiles: all, showing: "a"))
        #expect(first.previousID == nil && first.nextID == "b")
        let last = try #require(ConclusionPictureStep(tiles: all, showing: "g"))
        #expect(last.previousID == "f" && last.nextID == nil)

        let only = try #require(ConclusionPictureStep(tiles: tiles(["a"]), showing: "a"))
        #expect(only.previousID == nil && only.nextID == nil && only.count == 1)

        #expect(ConclusionPictureStep(tiles: all, showing: "zzz") == nil)
    }

    /// `tiles(ids)` with these ids' pictures cut from the whole photo at `path`, or from its page `page`
    /// when it is above 0 (a PDF).
    private func tiles(_ ids: [String], whole: [String: (path: String, page: Int)]) -> [ConclusionDetailPicture] {
        tiles(ids).map { tile in
            var tile = tile
            if let cut = whole[tile.id] {
                tile.whole = ConclusionWholePicture(
                    file: CatalogFileRef(
                        id: "f", relPath: cut.path, originalFilename: "",
                        mediaType: cut.page > 0 ? "application/pdf" : "image/jpeg", byteSize: 1
                    ),
                    outline: CGRect(x: 0.1, y: 0.1, width: 0.3, height: 0.4),
                    page: cut.page
                )
            }
            return tile
        }
    }

    private typealias HeldFile = ConclusionPictureImage.HeldFile

    @Test func holdsTheShownTileAndItsNeighbours() throws {
        let all = tiles(seven)
        func crops(_ ids: [String]) -> Set<HeldFile> { Set(ids.map { HeldFile(relPath: "objects/\($0)/x.png", page: 0) }) }
        #expect(try #require(ConclusionPictureStep(tiles: all, showing: "d")).heldFiles == crops(["c", "d", "e"]))
        #expect(try #require(ConclusionPictureStep(tiles: all, showing: "a")).heldFiles == crops(["a", "b"]))
        #expect(try #require(ConclusionPictureStep(tiles: all, showing: "g")).heldFiles == crops(["f", "g"]))
        #expect(try #require(ConclusionPictureStep(tiles: tiles(["a"]), showing: "a")).heldFiles == crops(["a"]))

        // Two of three tiles cut from one photo hold one path for it.
        let photo = HeldFile(relPath: "objects/p/photo.jpg", page: 0)
        let grouped = tiles(["a", "b", "c"], whole: ["a": ("objects/p/photo.jpg", 0), "b": ("objects/p/photo.jpg", 0)])
        #expect(try #require(ConclusionPictureStep(tiles: grouped, showing: "b")).heldFiles == crops(["a", "b", "c"]).union([photo]))

        // Two of three tiles cut from page 3 of one PDF hold one decode for it; the third, on page 14, its own.
        let pdf = "objects/p/register.pdf"
        let paged = tiles(["a", "b", "c"], whole: ["a": (pdf, 3), "b": (pdf, 3), "c": (pdf, 14)])
        #expect(try #require(ConclusionPictureStep(tiles: paged, showing: "b")).heldFiles
            == crops(["a", "b", "c"]).union([HeldFile(relPath: pdf, page: 3), HeldFile(relPath: pdf, page: 14)]))
        #expect(try #require(ConclusionPictureStep(tiles: paged, showing: "a")).heldFiles
            == crops(["a", "b"]).union([HeldFile(relPath: pdf, page: 3)]))

        // An empty crop path is left out.
        var bare = tiles(["a", "b"])
        bare[1].imageRelPath = ""
        #expect(try #require(ConclusionPictureStep(tiles: bare, showing: "a")).heldFiles == crops(["a"]))
    }

    private func cutFromPhoto(crop: String = "objects/a/x.png") -> ConclusionDetailPicture {
        var tile = tiles(["a"], whole: ["a": ("objects/p/photo.jpg", 0)])[0]
        tile.imageRelPath = crop
        return tile
    }

    @Test func tilesCarryTheWholeView() {
        let region = #"{"version":1,"selectors":[{"type":"region","unit":"normalized","points":[{"x":0.1,"y":0.1},{"x":0.4,"y":0.1},{"x":0.4,"y":0.5}]}]}"#
        let file = CatalogFileRef(id: "f", relPath: "objects/p/photo.jpg", originalFilename: "", mediaType: "image/jpeg", byteSize: 1)
        func whole(region: String = region, file: CatalogFileRef? = file, page: Int = 0) -> ConclusionWholePicture? {
            var picture = D.picture("a", path: "objects/a/x.png", title: "Census")
            picture.record.recorded = .depiction(CatalogDepictionValue(regionJSON: region, imageRelPath: "objects/a/x.png"))
            picture.wholeFile = file
            picture.wholePage = page
            var detail = CatalogConclusionDetail(
                entity: CatalogCanonicalEntity(id: "e1", ref: "PER-7KD45", subjectTypeID: "t", label: ""),
                fields: [], memberCount: 1, summary: nil, derivedRows: []
            )
            detail.pictures = [picture]
            return ConclusionDetailGallery.tiles(
                from: detail,
                tileLabel: L10n.Conclusions.likenessLabel,
                leadTileLabel: L10n.Conclusions.likenessTileLabelLead,
                useAsLabel: L10n.Conclusions.useAsPortraitLabel,
                chosenBody: L10n.Conclusions.toastPortraitChosenBody
            )[0].whole
        }
        let tile = whole()
        #expect(tile?.file == file)
        #expect(tile.map { abs($0.outline.minX - 0.1) < 1e-9 && abs($0.outline.minY - 0.1) < 1e-9 } == true)
        #expect(tile.map { abs($0.outline.width - 0.3) < 1e-9 && abs($0.outline.height - 0.4) < 1e-9 } == true)
        #expect(tile?.page == 0)
        #expect(tile.map { L10n.string($0.spokenValue) } == L10n.string(L10n.Conclusions.likenessViewerWholePhoto))
        let paged = whole(page: 12)
        #expect(paged?.page == 12)
        #expect(paged.map { L10n.string($0.spokenValue) } == L10n.string(L10n.Conclusions.likenessViewerWholePage))
        #expect(whole(file: nil) == nil)
        #expect(whole(region: "{}") == nil)
        let flat = #"{"version":1,"selectors":[{"type":"region","unit":"normalized","points":[{"x":0.1,"y":0.2},{"x":0.4,"y":0.2},{"x":0.7,"y":0.2}]}]}"#
        #expect(whole(region: flat) == nil)
        var noPath = file
        noPath.relPath = ""
        #expect(whole(file: noPath) == nil)
    }

    @Test func picksWhatTheTileShows() {
        let image = NSImage(size: NSSize(width: 4, height: 4))
        let pixels = CGSize(width: 4, height: 4)
        let whole = "objects/p/photo.jpg"
        let crop = "objects/a/x.png"
        typealias Held = ConclusionPictureImage.Held
        typealias Key = ConclusionPictureImage.HeldFile
        func result(_ tile: ConclusionDetailPicture, _ held: [Key: Held]) -> String {
            switch ConclusionPictureImage.next(for: tile, held: held) {
            case .show(let shown, _, let outline):
                (shown === image ? "show " : "other ") + (outline == nil ? "crop" : "whole")
            case .decodeWhole(let whole): "decodeWhole \(whole.file.relPath) page \(whole.page)"
            case .decodeCrop(let path): "decodeCrop \(path)"
            case .refused: "refused"
            }
        }
        let withWhole = cutFromPhoto()
        let cropOnly = tiles(["a"])[0]
        let wholeKey = Key(relPath: whole, page: 0)
        let cropKey = Key(relPath: crop, page: 0)
        #expect(result(withWhole, [wholeKey: .image(image, pixels), cropKey: .image(image, pixels)]) == "show whole")
        #expect(result(withWhole, [wholeKey: .image(image, pixels)]) == "show whole")
        #expect(result(withWhole, [cropKey: .image(image, pixels)]) == "decodeWhole \(whole) page 0")
        #expect(result(withWhole, [:]) == "decodeWhole \(whole) page 0")
        #expect(result(withWhole, [wholeKey: .refused, cropKey: .image(image, pixels)]) == "show crop")
        #expect(result(withWhole, [wholeKey: .refused]) == "decodeCrop \(crop)")
        #expect(result(withWhole, [wholeKey: .refused, cropKey: .refused]) == "refused")
        #expect(result(cropOnly, [cropKey: .refused]) == "refused")
        #expect(result(cropOnly, [cropKey: .image(image, pixels)]) == "show crop")
        #expect(result(cropOnly, [:]) == "decodeCrop \(crop)")
        #expect(result(cutFromPhoto(crop: ""), [wholeKey: .refused]) == "refused")
        var noCrop = cropOnly
        noCrop.imageRelPath = ""
        #expect(result(noCrop, [:]) == "refused")

        // A tile on page 3 of a PDF: held page 3 shows; only page 14 held decodes page 3; a refused
        // page falls back to its crop, which carries no outline.
        let pdf = "objects/p/register.pdf"
        var onPage = tiles(["a"], whole: ["a": (pdf, 3)])[0]
        onPage.imageRelPath = crop
        #expect(result(onPage, [Key(relPath: pdf, page: 3): .image(image, pixels)]) == "show whole")
        #expect(result(onPage, [Key(relPath: pdf, page: 14): .image(image, pixels)]) == "decodeWhole \(pdf) page 3")
        #expect(result(onPage, [Key(relPath: pdf, page: 3): .refused, cropKey: .image(image, pixels)]) == "show crop")
    }

    @Test func outlinesOnlyWhilePointerIsOverThePhoto() {
        let photo = CGSize(width: 100, height: 50)
        let area = CGSize(width: 300, height: 200)
        #expect(ConclusionPictureImage.isPointer(CGPoint(x: 150, y: 100), over: photo, centredIn: area))
        #expect(!ConclusionPictureImage.isPointer(CGPoint(x: 20, y: 100), over: photo, centredIn: area))
        #expect(!ConclusionPictureImage.isPointer(CGPoint(x: 150, y: 10), over: photo, centredIn: area))
        #expect(!ConclusionPictureImage.isPointer(nil, over: photo, centredIn: area))
    }

    @Test func followsTheGalleryWhenTheShownLikenessLeaves() {
        let all = tiles(seven)
        let withoutE = tiles(seven.filter { $0 != "e" })
        let withoutG = tiles(seven.filter { $0 != "g" })

        let onE = ConclusionPictureViewerItem(shownID: "e")
        #expect(onE.resolved(from: all, in: withoutE)?.shownID == "f")
        #expect(ConclusionPictureViewerItem(shownID: "g").resolved(from: all, in: withoutG)?.shownID == "f")
        #expect(ConclusionPictureViewerItem(shownID: "a").resolved(from: tiles(["a"]), in: []) == nil)

        let unchanged = onE.resolved(from: all, in: all)
        #expect(unchanged == onE)
        #expect(unchanged?.id == onE.id)
        #expect(onE.resolved(from: all, in: withoutE)?.id == onE.id)
    }

    @Test func framesCapAtHalfThePixelsAndFitTheBand() {
        func frame(_ width: CGFloat, _ height: CGFloat, _ widthClass: PVWidthClass, band: CGFloat) -> CGSize {
            ConclusionPictureImage.frame(pixelWidth: width, pixelHeight: height, widthClass: widthClass, bandHeight: band)
        }
        for widthClass in [PVWidthClass.regular, .wide] {
            #expect(frame(300, 380, widthClass, band: 440) == CGSize(width: 150, height: 190))
        }

        let regular = frame(1400, 2048, .regular, band: 440)
        #expect(regular.height == 400 && abs(regular.width - 400 * 1400 / 2048) < 0.01)
        let wide = frame(1400, 2048, .wide, band: 950)
        #expect(wide.height == 910 && abs(wide.width - 910 * 1400 / 2048) < 0.01)

        #expect(frame(4000, 1000, .regular, band: 440) == CGSize(width: 728, height: 182))
        #expect(frame(4000, 1000, .wide, band: 950) == CGSize(width: 1128, height: 282))

        #expect(ConclusionPictureImage.bandHeight(widthClass: .wide, paneHeight: 1000) == 680)
        #expect(ConclusionPictureImage.bandHeight(widthClass: .wide, paneHeight: 1440) == 950)
        #expect(ConclusionPictureImage.bandHeight(widthClass: .wide, paneHeight: 500) == 320)
        #expect(ConclusionPictureImage.bandHeight(widthClass: .regular, paneHeight: 1440) == 440)
    }

    @Test func rendersTheWholePage() throws {
        let projectDir = ArtifactFileFixtures.uniqueProjectDir()
        try ArtifactFileFixtures.writeMarkedPDF(projectDir: projectDir, relPath: "objects/m.pdf", rotation: 0)
        try ArtifactFileFixtures.writePNG(projectDir: projectDir, relPath: "objects/p.pdf")
        func source(_ relPath: String) -> ArtifactViewerSource {
            ArtifactViewerSource(projectDir: projectDir, relPath: relPath, mediaType: "application/pdf")
        }
        func refusal(_ result: Result<BoundedImageDecode.Decoded, BoundedImageDecode.Refusal>) -> BoundedImageDecode.Refusal? {
            if case .failure(let refusal) = result { refusal } else { nil }
        }
        let page = try ConclusionPictureImage.pageDecode(source("objects/m.pdf"), page: 1).get()
        #expect(page.pixelSize.width == 400 && page.pixelSize.height == 800)
        #expect(refusal(ConclusionPictureImage.pageDecode(source("objects/m.pdf"), page: 2)) == .unreadable)
        #expect(refusal(ConclusionPictureImage.pageDecode(source("objects/missing.pdf"), page: 1)) == .unreadable)
        #expect(refusal(ConclusionPictureImage.pageDecode(source("objects/p.pdf"), page: 1)) == .unreadable)
    }
}
