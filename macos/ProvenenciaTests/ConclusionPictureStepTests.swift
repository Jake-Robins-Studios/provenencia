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

    /// `tiles(ids)` with these ids' pictures cut from the whole photo at `path`.
    private func tiles(_ ids: [String], whole: [String: String]) -> [ConclusionDetailPicture] {
        tiles(ids).map { tile in
            var tile = tile
            if let path = whole[tile.id] {
                tile.whole = ConclusionWholePicture(
                    file: CatalogFileRef(id: "f", relPath: path, originalFilename: "", mediaType: "image/jpeg", byteSize: 1),
                    outline: CGRect(x: 0.1, y: 0.1, width: 0.3, height: 0.4)
                )
            }
            return tile
        }
    }

    @Test func holdsTheShownTileAndItsNeighbours() throws {
        let all = tiles(seven)
        #expect(try #require(ConclusionPictureStep(tiles: all, showing: "d")).heldFiles
            == ["objects/c/x.png", "objects/d/x.png", "objects/e/x.png"])
        #expect(try #require(ConclusionPictureStep(tiles: all, showing: "a")).heldFiles == ["objects/a/x.png", "objects/b/x.png"])
        #expect(try #require(ConclusionPictureStep(tiles: all, showing: "g")).heldFiles == ["objects/f/x.png", "objects/g/x.png"])
        #expect(try #require(ConclusionPictureStep(tiles: tiles(["a"]), showing: "a")).heldFiles == ["objects/a/x.png"])

        // Two of three tiles cut from one photo hold one path for it.
        let grouped = tiles(["a", "b", "c"], whole: ["a": "objects/p/photo.jpg", "b": "objects/p/photo.jpg"])
        #expect(try #require(ConclusionPictureStep(tiles: grouped, showing: "b")).heldFiles
            == ["objects/p/photo.jpg", "objects/a/x.png", "objects/b/x.png", "objects/c/x.png"])

        // An empty crop path is left out.
        var bare = tiles(["a", "b"])
        bare[1].imageRelPath = ""
        #expect(try #require(ConclusionPictureStep(tiles: bare, showing: "a")).heldFiles == ["objects/a/x.png"])
    }

    private func cutFromPhoto(crop: String = "objects/a/x.png") -> ConclusionDetailPicture {
        var tile = tiles(["a"], whole: ["a": "objects/p/photo.jpg"])[0]
        tile.imageRelPath = crop
        return tile
    }

    @Test func tilesCarryTheWholeView() {
        let region = #"{"version":1,"selectors":[{"type":"region","unit":"normalized","points":[{"x":0.1,"y":0.1},{"x":0.4,"y":0.1},{"x":0.4,"y":0.5}]}]}"#
        let file = CatalogFileRef(id: "f", relPath: "objects/p/photo.jpg", originalFilename: "", mediaType: "image/jpeg", byteSize: 1)
        func whole(region: String = region, file: CatalogFileRef? = file) -> ConclusionWholePicture? {
            var picture = D.picture("a", path: "objects/a/x.png", title: "Census")
            picture.record.recorded = .depiction(CatalogDepictionValue(regionJSON: region, imageRelPath: "objects/a/x.png"))
            picture.wholeFile = file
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
        func result(_ tile: ConclusionDetailPicture, _ held: [String: Held]) -> String {
            switch ConclusionPictureImage.next(for: tile, held: held) {
            case .show(let shown, _, let outline):
                (shown === image ? "show " : "other ") + (outline == nil ? "crop" : "whole")
            case .decodeWhole(let file): "decodeWhole \(file.relPath)"
            case .decodeCrop(let path): "decodeCrop \(path)"
            case .refused: "refused"
            }
        }
        let withWhole = cutFromPhoto()
        let cropOnly = tiles(["a"])[0]
        #expect(result(withWhole, [whole: .image(image, pixels), crop: .image(image, pixels)]) == "show whole")
        #expect(result(withWhole, [whole: .image(image, pixels)]) == "show whole")
        #expect(result(withWhole, [crop: .image(image, pixels)]) == "decodeWhole \(whole)")
        #expect(result(withWhole, [:]) == "decodeWhole \(whole)")
        #expect(result(withWhole, [whole: .refused, crop: .image(image, pixels)]) == "show crop")
        #expect(result(withWhole, [whole: .refused]) == "decodeCrop \(crop)")
        #expect(result(withWhole, [whole: .refused, crop: .refused]) == "refused")
        #expect(result(cropOnly, [crop: .refused]) == "refused")
        #expect(result(cropOnly, [crop: .image(image, pixels)]) == "show crop")
        #expect(result(cropOnly, [:]) == "decodeCrop \(crop)")
        #expect(result(cutFromPhoto(crop: ""), [whole: .refused]) == "refused")
        var noCrop = cropOnly
        noCrop.imageRelPath = ""
        #expect(result(noCrop, [:]) == "refused")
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
}
