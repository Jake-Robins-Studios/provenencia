import Foundation
import Testing
@testable import Provenencia

@Suite
struct GraphCanvasCoordinatesTests {
    @Test func contentOffsetCentersAFocus() {
        let visible = CGSize(width: 1_000, height: 800)
        let content = CGSize(width: 4_000, height: 4_000)
        func offset(_ x: CGFloat, _ y: CGFloat, magnification: CGFloat = 1) -> CGPoint {
            GraphCanvasCoordinates.contentOffset(
                centering: CGPoint(x: x, y: y), visibleSize: visible, contentSize: content, magnification: magnification
            )
        }
        #expect(offset(3_000, 1_200) == CGPoint(x: 2_500, y: 800))
        // At 2x the visible rect is 500x400 of the document.
        #expect(offset(3_000, 1_200, magnification: 2) == CGPoint(x: 2_750, y: 1_000))
        #expect(offset(100, 100) == .zero)
        #expect(offset(3_950, 3_950) == CGPoint(x: 3_000, y: 3_200))
    }

    @Test func contentOffsetRevealingMovesTheLeastDistance() {
        struct Case {
            let name: String
            let rect: CGRect
            let origin: CGPoint
            let expected: CGPoint
        }
        let visible = CGSize(width: 1_000, height: 800)
        let document = CGSize(width: 4_000, height: 4_000)
        let cases = [
            Case(name: "below and right", rect: CGRect(x: 1_500, y: 1_200, width: 200, height: 100),
                 origin: .zero, expected: CGPoint(x: 724, y: 524)),
            Case(name: "above and left", rect: CGRect(x: 1_000, y: 1_000, width: 200, height: 100),
                 origin: CGPoint(x: 2_000, y: 2_000), expected: CGPoint(x: 976, y: 976)),
            Case(name: "already in view", rect: CGRect(x: 300, y: 300, width: 200, height: 100),
                 origin: CGPoint(x: 100, y: 100), expected: CGPoint(x: 100, y: 100)),
            Case(name: "larger than the view keeps its top-left", rect: CGRect(x: 500, y: 500, width: 2_000, height: 1_500),
                 origin: .zero, expected: CGPoint(x: 476, y: 476)),
            Case(name: "clamped at the far edge", rect: CGRect(x: 3_900, y: 3_900, width: 100, height: 100),
                 origin: .zero, expected: CGPoint(x: 3_000, y: 3_200)),
            Case(name: "clamped at the near edge", rect: CGRect(x: 0, y: 0, width: 100, height: 100),
                 origin: CGPoint(x: 500, y: 500), expected: .zero),
        ]
        for item in cases {
            let origin = GraphCanvasCoordinates.contentOffset(
                revealing: item.rect, margin: 24, currentOrigin: item.origin,
                visibleSize: visible, documentSize: document
            )
            #expect(origin == item.expected, Comment(rawValue: item.name))
        }
    }

    @Test func clampMagnificationRespectsBounds() {
        #expect(GraphCanvasCoordinates.clampMagnification(0.1) == GraphCanvasCamera.minMagnification)
        #expect(GraphCanvasCoordinates.clampMagnification(10) == GraphCanvasCamera.maxMagnification)
        #expect(GraphCanvasCoordinates.clampMagnification(1.5) == GraphCanvasCamera.maxMagnification)
        #expect(GraphCanvasCoordinates.clampMagnification(1.1) == 1.1)
        #expect(GraphCanvasCoordinates.clampMagnification(0.3, minimum: 0.5) == 0.5)
    }

    @Test func magnificationFloorKeepsTheDocumentCoveringTheWindow() {
        let document = CGSize(width: 4_000, height: 4_000)
        #expect(
            GraphCanvasCoordinates.magnificationThatFills(
                documentSize: document,
                viewportSize: CGSize(width: 2_000, height: 1_200)
            ) == 0.5
        )
        #expect(
            GraphCanvasCoordinates.magnificationThatFills(
                documentSize: document,
                viewportSize: CGSize(width: 800, height: 600)
            ) == GraphCanvasCamera.minMagnification
        )
        #expect(
            GraphCanvasCoordinates.magnificationThatFills(
                documentSize: document,
                viewportSize: CGSize(width: 6_000, height: 5_000)
            ) == GraphCanvasCamera.maxMagnification
        )
    }

    @Test func cameraInitClampsMagnification() {
        let low = GraphCanvasCamera(magnification: 0.01, contentOffset: .zero)
        #expect(low.magnification == GraphCanvasCamera.minMagnification)
        let high = GraphCanvasCamera(magnification: 99, contentOffset: .zero)
        #expect(high.magnification == GraphCanvasCamera.maxMagnification)
    }

    @Test func topLeftPointFlipsAnUnflippedView() {
        let size = CGSize(width: 100, height: 200)
        #expect(GraphCanvasCoordinates.topLeftPoint(CGPoint(x: 10, y: 30), in: size, flipped: false) == CGPoint(x: 10, y: 170))
        #expect(GraphCanvasCoordinates.topLeftPoint(CGPoint(x: 10, y: 30), in: size, flipped: true) == CGPoint(x: 10, y: 30))
    }

    @Test func identityMagnificationMapsViewToContentWithOffset() {
        let camera = GraphCanvasCamera(magnification: 1, contentOffset: CGPoint(x: 100, y: 40))
        let content = GraphCanvasCoordinates.documentPoint(
            fromViewPoint: CGPoint(x: 20, y: 10),
            camera: camera
        )
        #expect(content == CGPoint(x: 120, y: 50))
    }

    @Test func magnifiedCameraScalesViewDeltaInContent() {
        let camera = GraphCanvasCamera(magnification: 1.25, contentOffset: CGPoint(x: 10, y: 20))
        let content = GraphCanvasCoordinates.documentPoint(
            fromViewPoint: CGPoint(x: 40, y: 60),
            camera: camera
        )
        #expect(content == CGPoint(x: 42, y: 68))
    }

    @Test func viewAndContentRoundTrip() {
        let camera = GraphCanvasCamera(magnification: 1.25, contentOffset: CGPoint(x: 80, y: 12))
        let original = CGPoint(x: 200, y: 90)
        let view = GraphCanvasCoordinates.viewPoint(fromDocumentPoint: original, camera: camera)
        let back = GraphCanvasCoordinates.documentPoint(fromViewPoint: view, camera: camera)
        #expect(abs(back.x - original.x) < 0.0001)
        #expect(abs(back.y - original.y) < 0.0001)
    }

    @Test func documentRectAndPointSubtractTheContentOrigin() {
        let origin = CGPoint(x: 100, y: 50)
        let grid = CGRect(x: 130, y: 70, width: 40, height: 30)
        #expect(GraphCanvasCoordinates.documentRect(grid, origin: origin) == CGRect(x: 30, y: 20, width: 40, height: 30))
        #expect(GraphCanvasCoordinates.documentPoint(CGPoint(x: 135, y: 75), origin: origin) == CGPoint(x: 35, y: 25))
        #expect(GraphCanvasCoordinates.documentRect(grid, origin: .zero) == grid)
    }

    @Test func gridPointRoundTripsWithDocumentPoint() {
        let origin = CGPoint(x: 100, y: 50)
        let grid = CGPoint(x: 135, y: 75)
        let document = GraphCanvasCoordinates.documentPoint(grid, origin: origin)
        #expect(GraphCanvasCoordinates.gridPoint(document, origin: origin) == grid)
        #expect(GraphCanvasCoordinates.gridPoint(CGPoint(x: 35, y: 25), origin: origin) == grid)
    }

    @Test func halfMagnificationDoublesViewDeltaInContent() {
        let camera = GraphCanvasCamera(magnification: 0.5, contentOffset: .zero)
        let content = GraphCanvasCoordinates.documentPoint(
            fromViewPoint: CGPoint(x: 50, y: 25),
            camera: camera
        )
        #expect(content == CGPoint(x: 100, y: 50))
    }

    @Test func clampedContentOriginStaysInsideDocument() {
        let clamped = GraphCanvasCoordinates.clampedContentOrigin(
            proposed: CGPoint(x: -40, y: 500),
            documentSize: CGSize(width: 400, height: 300),
            visibleSize: CGSize(width: 200, height: 100)
        )
        #expect(clamped == CGPoint(x: 0, y: 200))
    }

    @Test func clampedContentOriginZeroWhenDocumentFits() {
        let clamped = GraphCanvasCoordinates.clampedContentOrigin(
            proposed: CGPoint(x: 50, y: 50),
            documentSize: CGSize(width: 100, height: 80),
            visibleSize: CGSize(width: 200, height: 100)
        )
        #expect(clamped == .zero)
    }

    @Test func trackpadStyleScrollClassification() {
        #expect(
            GraphCanvasScrollInput.isTrackpadStyleScroll(
                hasPreciseScrollingDeltas: true,
                hasPhase: false,
                hasMomentumPhase: false
            )
        )
        #expect(
            GraphCanvasScrollInput.isTrackpadStyleScroll(
                hasPreciseScrollingDeltas: false,
                hasPhase: true,
                hasMomentumPhase: false
            )
        )
        #expect(
            GraphCanvasScrollInput.isTrackpadStyleScroll(
                hasPreciseScrollingDeltas: false,
                hasPhase: false,
                hasMomentumPhase: true
            )
        )
        #expect(
            !GraphCanvasScrollInput.isTrackpadStyleScroll(
                hasPreciseScrollingDeltas: false,
                hasPhase: false,
                hasMomentumPhase: false
            )
        )
    }

    @Test func screenPixelWidthTracksMagnification() {
        #expect(GraphCanvasCoordinates.screenPixelDocumentWidth(magnification: 1) == 1)
        #expect(GraphCanvasCoordinates.screenPixelDocumentWidth(magnification: 0.25) == 4)
        #expect(GraphCanvasCoordinates.screenPixelDocumentWidth(magnification: 0.5) == 2)
    }

    @Test func gridPatternFadesOnlyWhenACellIsAboutOnePixel() {
        let spacing = GraphCanvasGridMapping.defaultSpacing
        #expect(GraphCanvasCoordinates.gridPatternOpacity(spacing: spacing, magnification: 1) == 1)
        #expect(GraphCanvasCoordinates.gridPatternOpacity(spacing: spacing, magnification: 0.25) == 1)
        #expect(GraphCanvasCoordinates.gridPatternOpacity(spacing: 40, magnification: 1.5 / 40) == 0.5)
        #expect(GraphCanvasCoordinates.gridPatternOpacity(spacing: 40, magnification: 1 / 40) == 0)
        #expect(GraphCanvasCoordinates.gridPatternOpacity(spacing: 40, magnification: 0.01) == 0)
    }

    @Test func itemContentsScaleGrowsOnlyPastOneTimesZoom() {
        #expect(GraphCanvasCoordinates.itemContentsScale(backingScale: 2, magnification: 0.25) == 2)
        #expect(GraphCanvasCoordinates.itemContentsScale(backingScale: 2, magnification: 1) == 2)
        #expect(GraphCanvasCoordinates.itemContentsScale(backingScale: 2, magnification: 1.25) == 2.5)
        #expect(GraphCanvasCoordinates.itemContentsScale(backingScale: 1, magnification: 1.25) == 1.25)
        #expect(GraphCanvasCoordinates.itemContentsScale(backingScale: 2, magnification: 1.355) == 2.5)
    }
}
