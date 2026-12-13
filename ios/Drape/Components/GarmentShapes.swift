// Generated from the design canvas (gen/stickers.py): paper-doll garment shapes used as
// placeholder stickers until an item has a real cut-out photo. Coordinates are in the garment's own box.

import CoreGraphics

extension GarmentKind {
    var shape: GarmentShape {
        switch self {
        case .sweater:
            GarmentShape(width: 100, height: 100, pair: false, stitch: false,
                         outline: "M36 10 Q50 18 64 10 L82 15 Q91 18 93 28 L98 79 L85 81 L80 42 L80 93 L20 93 L20 42 L15 81 L2 79 L7 28 Q9 18 18 15 Z",
                         details: "M36 10 Q50 23 64 10 M20 86 L80 86 M3 73 L16 74.5 M84 74.5 L97 73 M27 30 L28 42 M73 30 L72 42",
                         sole: nil, dots: [], tabs: [.init(x: -8, y: 34, angle: -18), .init(x: 96, y: 34, angle: 18)])
        case .hoodie:
            GarmentShape(width: 100, height: 100, pair: false, stitch: false,
                         outline: "M30 14 Q34 0 50 0 Q66 0 70 14 L82 17 Q91 20 93 30 L98 79 L85 81 L80 44 L80 93 L20 93 L20 44 L15 81 L2 79 L7 30 Q9 20 18 17 Z",
                         details: "M34 14 Q50 30 66 14 M44 22 L42 40 M56 22 L58 40 M30 62 L70 62 L74 84 L26 84 Z M20 87 L80 87 M3 73 L16 74.5 M84 74.5 L97 73",
                         sole: nil, dots: [], tabs: [.init(x: -8, y: 36, angle: -18), .init(x: 96, y: 36, angle: 18)])
        case .tee:
            GarmentShape(width: 100, height: 100, pair: false, stitch: false,
                         outline: "M34 12 Q50 20 66 12 L86 19 L97 40 L82 46 L78 37 L78 93 L22 93 L22 37 L18 46 L3 40 L14 19 Z",
                         details: "M34 12 Q50 25 66 12 M22 87 L78 87 M5 36 L18 41 M82 41 L95 36",
                         sole: nil, dots: [], tabs: [.init(x: -8, y: 26, angle: -22), .init(x: 96, y: 26, angle: 22)])
        case .shirt:
            GarmentShape(width: 100, height: 100, pair: false, stitch: false,
                         outline: "M36 10 L64 10 L82 15 Q91 18 93 28 L98 79 L85 81 L80 42 L80 93 L20 93 L20 42 L15 81 L2 79 L7 28 Q9 18 18 15 Z",
                         details: "M36 10 L50 26 L64 10 M36 10 L42 4 L50 14 L58 4 L64 10 M50 26 L50 93 M3 73 L16 74.5 M84 74.5 L97 73 M26 36 L40 36 L40 46 L26 46 Z",
                         sole: nil, dots: [CGPoint(x: 50, y: 36), CGPoint(x: 50, y: 50), CGPoint(x: 50, y: 64), CGPoint(x: 50, y: 78)], tabs: [.init(x: -8, y: 34, angle: -18), .init(x: 96, y: 34, angle: 18)])
        case .jeans:
            GarmentShape(width: 70, height: 100, pair: false, stitch: true,
                         outline: "M8 3 L62 3 L66 97 L41 97 L35 30 L29 97 L4 97 Z",
                         details: "M8 10 L62 10 M35 10 L35 30 M12 14 Q18 24 26 14 M58 14 Q52 24 44 14 M7 90 L29 90 M41 90 L65 90",
                         sole: nil, dots: [], tabs: [.init(x: -9, y: 6, angle: -15), .init(x: 63, y: 6, angle: 15)])
        case .wide:
            GarmentShape(width: 80, height: 100, pair: false, stitch: false,
                         outline: "M14 3 L66 3 L78 97 L44 97 L40 30 L36 97 L2 97 Z",
                         details: "M14 10 L66 10 M40 10 L40 30 M26 12 L20 96 M54 12 L60 96",
                         sole: nil, dots: [], tabs: [.init(x: 4, y: 6, angle: -15), .init(x: 68, y: 6, angle: 15)])
        case .barrel:
            GarmentShape(width: 80, height: 100, pair: false, stitch: true,
                         outline: "M14 3 L66 3 Q80 46 70 95 L44 97 L40 30 L36 97 L10 95 Q0 46 14 3 Z",
                         details: "M14 10 L66 10 M40 10 L40 30 M18 14 Q24 24 30 14 M62 14 Q56 24 50 14 M22 30 Q16 60 22 92 M58 30 Q64 60 58 92",
                         sole: nil, dots: [], tabs: [.init(x: 4, y: 6, angle: -15), .init(x: 68, y: 6, angle: 15)])
        case .joggers:
            GarmentShape(width: 70, height: 100, pair: false, stitch: false,
                         outline: "M8 3 L62 3 Q68 50 62 88 L64 97 L42 97 L41 88 L35 30 L29 88 L28 97 L6 97 L8 88 Q2 50 8 3 Z",
                         details: "M8 11 L62 11 M30 11 L28 22 M40 11 L42 22 M7 88 L29 88 M41 88 L63 88 M14 40 Q20 46 26 40",
                         sole: nil, dots: [], tabs: [.init(x: -9, y: 6, angle: -15), .init(x: 63, y: 6, angle: 15)])
        case .skirt:
            GarmentShape(width: 80, height: 90, pair: false, stitch: false,
                         outline: "M20 3 L60 3 L76 86 L4 86 Z",
                         details: "M20 11 L60 11 M32 11 L26 86 M48 11 L54 86 M40 11 L40 86",
                         sole: nil, dots: [], tabs: [.init(x: 10, y: 6, angle: -18), .init(x: 62, y: 6, angle: 18)])
        case .sneakers:
            GarmentShape(width: 110, height: 64, pair: true, stitch: false,
                         outline: "M6 30 Q7 16 20 15 L38 13 Q50 26 66 28 Q88 31 94 41 L94 50 L6 50 Z",
                         details: "M34 20 L46 30 M40 17 L52 28 M46 15 L58 26 M20 15 Q28 32 26 50",
                         sole: "M5 46 L95 46 L95 52 Q95 57 89 57 L11 57 Q5 57 5 52 Z", dots: [], tabs: [.init(x: -6, y: 24, angle: -20), .init(x: 100, y: 30, angle: 20)])
        case .boots:
            GarmentShape(width: 110, height: 70, pair: true, stitch: false,
                         outline: "M24 2 L50 2 L52 38 Q76 42 90 50 Q95 54 92 58 L24 58 Q18 58 18 52 Z",
                         details: "M44 6 L46 36 M24 10 L50 10",
                         sole: "M18 54 L93 54 Q95 60 90 62 L60 62 L56 70 L46 70 L44 62 L24 62 Q18 62 18 58 Z", dots: [], tabs: [.init(x: 10, y: 8, angle: -20), .init(x: 52, y: 8, angle: 20)])
        case .loafers:
            GarmentShape(width: 110, height: 56, pair: true, stitch: false,
                         outline: "M8 26 Q10 14 24 14 Q40 20 62 22 Q86 24 94 36 L94 44 L8 44 Z",
                         details: "M44 21 Q56 30 70 23 M50 25 L64 25",
                         sole: "M7 40 L95 40 L95 46 Q95 50 90 50 L12 50 Q7 50 7 46 Z", dots: [], tabs: [.init(x: -6, y: 20, angle: -20), .init(x: 100, y: 24, angle: 20)])
        case .heels:
            // A pump: low-cut upper, pointed toe, thin heel under the back.
            GarmentShape(width: 110, height: 70, pair: true, stitch: false,
                         outline: "M8 14 Q12 8 20 10 Q30 26 52 30 Q80 34 98 46 Q100 50 94 50 L60 50 Q42 42 27 44 L24 68 L17 68 L14 40 Q6 30 8 14 Z",
                         details: "M20 10 Q30 30 52 34",
                         sole: nil, dots: [], tabs: [.init(x: -6, y: 8, angle: -20), .init(x: 100, y: 38, angle: 20)])
        }
    }
}
