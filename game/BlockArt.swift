import SwiftUI

func blockColor(_ rgb: UInt32) -> Color {
    Color(red: Double((rgb >> 16) & 255) / 255,
          green: Double((rgb >> 8) & 255) / 255,
          blue: Double(rgb & 255) / 255)
}

private struct BlockPainter {
    let context: GraphicsContext
    let size: CGSize
    let columns: CGFloat
    let rows: CGFloat

    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: UInt32) {
        let dx = size.width / columns, dy = size.height / rows
        let left = (x * dx).rounded(.down), top = (y * dy).rounded(.down)
        context.fill(Path(CGRect(x: left, y: top,
                                 width: ((x + w) * dx).rounded(.down) - left,
                                 height: ((y + h) * dy).rounded(.down) - top)),
                     with: .color(blockColor(color)))
    }
}

struct BlockLandscape: View {
    let mine: Bool

    var body: some View {
        Canvas { context, size in
            let p = BlockPainter(context: context, size: size, columns: 80, rows: 44)
            if mine {
                p.rect(0, 0, 80, 44, 0x272739)
                p.rect(0, 13, 80, 31, 0x34384e)
                for row in 0..<11 {
                    for col in 0..<14 {
                        let x = CGFloat(col * 7 - (row % 2) * 3)
                        let y = CGFloat(row * 4)
                        let tones: [UInt32] = [0x3b4057, 0x31354b, 0x292d43, 0x454661]
                        p.rect(x, y, 6.5, 3.6, tones[(row * 5 + col * 7 + row * col) % tones.count])
                    }
                }
                p.rect(0, 33, 80, 11, 0x33354a)
                p.rect(0, 33, 80, 1, 0x555471)
                for (x, y) in [(5, 5), (24, 10), (67, 6), (74, 25), (46, 29), (14, 24)] {
                    p.rect(CGFloat(x), CGFloat(y), 2, 2, 0x5baab6)
                    p.rect(CGFloat(x) + 2, CGFloat(y) - 1, 1, 1, 0x9ce2d9)
                }
                for x: CGFloat in [5, 74] {
                    p.rect(x, 16, 1.4, 5, 0x96644e)
                    p.rect(x - 0.6, 14, 2.6, 2.8, 0xe5854b)
                    p.rect(x, 14, 1.4, 1.5, 0xffdb84)
                }
            } else {
                p.rect(0, 0, 80, 44, 0x8edbdc)
                p.rect(0, 10, 80, 25, 0xabe5df)
                p.rect(65, 4, 7, 7, 0xffe596)
                p.rect(66, 5, 5, 5, 0xfff1b6)
                for (x, y) in [(5, 6), (30, 11), (49, 4)] {
                    p.rect(CGFloat(x), CGFloat(y), 11, 2, 0xe6f7e7)
                    p.rect(CGFloat(x) + 3, CGFloat(y) - 1, 5, 3, 0xf2fbef)
                }
                for (x, y, w) in [(0, 20, 11), (10, 17, 10), (19, 21, 18), (34, 18, 9), (42, 23, 18), (57, 19, 14), (69, 15, 12)] {
                    p.rect(CGFloat(x), CGFloat(y), CGFloat(w), 34 - CGFloat(y), 0x7cc5a2)
                }
                for (x, y) in [(7, 19), (21, 23), (59, 22), (72, 18)] {
                    let x = CGFloat(x), y = CGFloat(y)
                    p.rect(x + 2, y + 5, 1.8, 12, 0x855b43)
                    p.rect(x, y, 6, 7, 0x308466)
                    p.rect(x + 1, y - 1, 4, 6, 0x52a96d)
                    p.rect(x + 1, y, 2, 2, 0x74bc74)
                }
                p.rect(0, 32, 80, 12, 0x7d553c)
                p.rect(0, 31, 80, 4, 0x478145)
                p.rect(0, 31, 80, 1.7, 0x85bf55)
                for i in 0..<37 {
                    let x = CGFloat((i * 17) % 80), y = CGFloat(36 + (i * 7) % 8)
                    p.rect(x, y, 1.8, 0.65, i % 2 == 0 ? 0xa27751 : 0x654631)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct BlockExplorer: View {
    let outfit: Outfit?

    var body: some View {
        Canvas { context, size in
            let p = BlockPainter(context: context, size: size, columns: 20, rows: 24)
            p.rect(1, 22, 18, 1, 0x29443c)
            p.rect(5, 15, 10, 6, 0x434e8a)
            p.rect(5, 20, 4, 2, 0x293448)
            p.rect(11, 20, 4, 2, 0x293448)
            p.rect(4, 10, 12, 6, 0x20887d)
            p.rect(5, 10, 8, 5, 0x3dbbaa)
            p.rect(2, 11, 3, 5, 0xd3935d)
            p.rect(15, 10, 5, 3, 0xe8a76f)
            p.rect(5, 2, 10, 9, 0x59372f)
            p.rect(6, 4, 10, 6, 0xf2bb81)
            p.rect(14, 4, 2, 6, 0xcc895b)
            p.rect(5, 3, 8, 2, 0x754b37)
            p.rect(7, 6, 2, 1, 0xfff6d8)
            p.rect(12, 6, 2, 1, 0xfff6d8)
            p.rect(8, 6, 1, 1, 0x292b38)
            p.rect(13, 6, 1, 1, 0x292b38)
            p.rect(10, 8, 2, 1, 0xb87051)
            if outfit == .hat {
                p.rect(5, 0, 10, 3, 0xf1944f)
                p.rect(3, 2, 14, 2, 0xffba60)
            } else if outfit == .backpack {
                p.rect(0, 10, 4, 7, 0xb375d8)
                p.rect(1, 11, 2, 2, 0xe7a7f2)
            } else if outfit == .lantern {
                p.rect(8, 1, 5, 3, 0x43465d)
                p.rect(9, 1, 3, 2, 0xffdf7a)
            }
        }
        .aspectRatio(20.0 / 24, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct BlockTarget: View {
    let mine: Bool
    let index: Int

    var body: some View {
        Canvas { context, size in
            let p = BlockPainter(context: context, size: size, columns: 20, rows: 16)
            let colors: [(UInt32, UInt32, UInt32)] = [
                (0x4da879, 0x9ae488, 0x34785b),
                (0xc678b8, 0xf5a5d5, 0x8e4f90),
                (0x58a9d5, 0xa1e6ee, 0x376e9f)
            ]
            let (middle, light, dark) = colors[index % colors.count]
            if mine {
                p.rect(1, 9, 18, 7, 0x29293f)
                p.rect(3, 7, 15, 8, 0x50546d)
                p.rect(7, 1, 6, 13, dark)
                p.rect(5, 3, 10, 7, middle)
                p.rect(7, 2, 6, 10, middle)
                p.rect(7, 3, 4, 3, light)
                p.rect(11, 6, 2, 4, dark)
                p.rect(3, 3, 1, 2, light)
                p.rect(16, 5, 2, 1, light)
            } else {
                p.rect(2, 14, 16, 1, 0x3e674c)
                p.rect(4, 12, 4, 2, dark)
                p.rect(12, 12, 4, 2, dark)
                p.rect(2, 5, 16, 8, dark)
                p.rect(3, 4, 13, 8, middle)
                p.rect(5, 2, 10, 3, light)
                p.rect(6, 6, 2, 3, 0x263b39)
                p.rect(12, 6, 2, 3, 0x263b39)
                p.rect(9, 10, 2, 1, 0x263b39)
                p.rect(4, 9, 2, 1, light)
                p.rect(14, 9, 2, 1, light)
            }
        }
        .aspectRatio(20.0 / 16, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

enum PixelObject {
    case bow(Bool), arrow, pickaxe, target, ore(Bool), chest(Bool)
}

struct PixelProp: View {
    let object: PixelObject

    var body: some View {
        Canvas { context, size in
            let p = BlockPainter(context: context, size: size, columns: 24, rows: 24)
            switch object {
            case .bow(let drawn):
                for (x, y) in [(7, 2), (10, 4), (12, 6), (13, 9), (13, 12), (12, 15), (10, 18), (7, 20)] {
                    p.rect(CGFloat(x), CGFloat(y), 3, 3, 0x75472f)
                    p.rect(CGFloat(x + 1), CGFloat(y), 2, 2, 0xde9d51)
                }
                var string = Path()
                string.move(to: CGPoint(x: size.width * 0.34, y: size.height * 0.12))
                string.addLine(to: CGPoint(x: size.width * (drawn ? 0.04 : 0.34), y: size.height * 0.53))
                string.addLine(to: CGPoint(x: size.width * 0.34, y: size.height * 0.90))
                context.stroke(string, with: .color(blockColor(0xfff1c6)), lineWidth: 2)
            case .arrow:
                p.rect(3, 11, 17, 2, 0xc48050)
                p.rect(2, 9, 4, 2, 0xffe7bd)
                p.rect(2, 13, 4, 2, 0xffe7bd)
                p.rect(18, 9, 2, 6, 0xd2e2e2)
                p.rect(20, 10, 2, 4, 0xfffcda)
                p.rect(22, 11, 2, 2, 0xfffcda)
            case .pickaxe:
                for i in 0..<12 {
                    p.rect(CGFloat(3 + i), CGFloat(20 - i), 3, 3, 0x75472f)
                    p.rect(CGFloat(4 + i), CGFloat(20 - i), 1, 2, 0xda9a65)
                }
                for (x, y) in [(5, 2), (8, 2), (11, 3), (14, 5), (16, 7), (18, 10), (20, 12)] {
                    p.rect(CGFloat(x), CGFloat(y), 3, 3, 0x2c8990)
                    p.rect(CGFloat(x), CGFloat(y), 2, 1, 0x99f4d6)
                }
            case .target:
                p.rect(10, 14, 4, 10, 0x85573c)
                p.rect(2, 2, 20, 16, 0x6e472d)
                p.rect(3, 3, 17, 13, 0xc0854c)
                for y: CGFloat in [5, 8, 11, 14] { p.rect(3, y, 17, 1, 0xac713f) }
                p.rect(4, 4, 2, 2, 0xeab679)
                p.rect(17, 13, 2, 2, 0xeab679)
            case .ore(let cracked):
                p.rect(2, 5, 20, 18, 0x282938)
                p.rect(3, 3, 17, 17, 0x555a71)
                p.rect(4, 4, 14, 3, 0x787d8d)
                p.rect(5, 14, 5, 2, 0x3e4359)
                for (x, y) in [(6, 7), (13, 10), (15, 15), (8, 17)] {
                    p.rect(CGFloat(x), CGFloat(y), 3, 3, 0x55b8ad)
                    p.rect(CGFloat(x), CGFloat(y), 2, 1, 0xa7f7d5)
                }
                if cracked {
                    for (x, y) in [(13, 4), (12, 6), (11, 8), (10, 10), (12, 12), (14, 13), (16, 12), (9, 12), (8, 14), (7, 16)] {
                        p.rect(CGFloat(x), CGFloat(y), 2, 2, 0x252539)
                    }
                }
            case .chest(let open):
                p.rect(1, 10, 22, 11, 0x563827)
                p.rect(2, 11, 20, 8, 0xa8643e)
                p.rect(3, 12, 18, 2, 0xc5884c)
                p.rect(3, 16, 18, 1, 0xc5884c)
                p.rect(2, open ? 3 : 7, 20, open ? 4 : 4, 0xd39a54)
                p.rect(1, open ? 6 : 10, 22, 2, 0x704830)
                p.rect(10, 10, 4, 5, 0xffcf69)
                p.rect(11, 12, 2, 2, 0x805636)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
