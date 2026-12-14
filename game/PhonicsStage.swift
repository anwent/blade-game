import SwiftUI

enum PhonicsMotion: Equatable {
    case idle, ready, moving, impact, reward, stored
}

enum PhonicsTint {
    static let ink = blockColor(0x20372f)
    static let green = blockColor(0x22664f)
    static let muted = blockColor(0x53665b)
    static let paper = blockColor(0xf5f2e6)
    static let gold = blockColor(0xffd66f)
    static let mist = blockColor(0xe3eedf)
}

struct PhonicsStage: View {
    let mine: Bool
    let outfit: Outfit?
    var letter: PhonicsLetter?
    var word: String?
    var highlight: Int?
    var nextTile: Int?
    var motion: PhonicsMotion = .idle
    var canTapTiles = false
    var onTile: (Int) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var animation: Animation? { reduceMotion ? nil : .easeInOut(duration: 0.26) }
    private var hit: Bool { motion == .impact || motion == .reward }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let heroSize = min(w * 0.30, h * 0.44, 170)
            let hero = CGPoint(x: w * 0.24, y: h * 0.71)
            let target = CGPoint(x: w * 0.72, y: h * 0.63)
            let hand = CGPoint(x: hero.x + heroSize * 0.44, y: hero.y - heroSize * 0.03)
            let propSize = max(45, heroSize * 0.63)
            let boardSize = min(252, w * 0.44, h * 0.74)
            let tileSize = min(114, w * 0.233, h * 0.25)
            ZStack(alignment: .topLeading) {
                BlockLandscape(mine: mine)
                BlockExplorer(outfit: outfit).frame(width: heroSize).position(hero)
                PixelProp(object: mine ? .pickaxe : .bow(motion == .ready))
                    .frame(width: propSize)
                    .rotationEffect(.degrees(mine ? pickAngle : (motion == .ready ? -14 : 0)), anchor: .bottomLeading)
                    .position(x: mine && hit ? target.x - propSize * 0.34 : hand.x,
                              y: mine && hit ? target.y - propSize * 0.24 : hand.y)
                    .animation(animation, value: motion)
                if mine {
                    PixelProp(object: .ore(hit || motion == .stored))
                        .frame(width: min(150, heroSize * 0.95))
                        .scaleEffect(hit && !reduceMotion ? 0.93 : 1)
                        .opacity(motion == .stored ? 0.36 : 1)
                        .position(target)
                        .animation(animation, value: motion)
                } else {
                    targetBoard(size: boardSize).position(target)
                    if motion == .ready || motion == .moving || motion == .impact {
                        PixelProp(object: .arrow)
                            .frame(width: max(32, propSize * 0.72))
                            .position(motion == .ready ? hand : CGPoint(x: target.x, y: target.y + boardSize * 0.10))
                            .animation(reduceMotion ? nil : .linear(duration: 0.24), value: motion)
                    }
                }
                if hit {
                    ForEach(0..<7, id: \.self) { index in
                        Rectangle()
                            .fill(index.isMultiple(of: 2) ? PhonicsTint.gold : blockColor(0xacd8b5))
                            .frame(width: index.isMultiple(of: 2) ? 8 : 5, height: index.isMultiple(of: 2) ? 8 : 5)
                            .position(x: target.x + CGFloat(index - 3) * (motion == .reward ? 20 : 8),
                                      y: target.y - CGFloat(1 + (index * 3) % 4) * (motion == .reward ? 16 : 7))
                            .opacity(motion == .reward ? 0 : 1)
                            .animation(animation, value: motion)
                    }
                }
                if motion == .impact || motion == .reward || motion == .stored {
                    Image(systemName: mine ? "diamond.fill" : "rectangle.fill.on.rectangle.fill")
                        .font(.system(size: 37, weight: .heavy))
                        .foregroundStyle(PhonicsTint.gold)
                        .shadow(color: .black.opacity(0.3), radius: 4, y: 3)
                        .scaleEffect(motion == .stored ? 0.45 : 1)
                        .opacity(motion == .stored ? 0 : 1)
                        .position(motion == .impact ? CGPoint(x: target.x, y: target.y - 22) :
                            motion == .reward ? CGPoint(x: target.x + 15, y: target.y - 75) : CGPoint(x: w - 36, y: 33))
                        .animation(animation, value: motion)
                }
                if let word {
                    HStack(spacing: 10) {
                        ForEach(Array(word.enumerated()), id: \.offset) { index, character in
                            Button { onTile(index) } label: {
                                Text(String(character))
                                    .font(.system(size: tileSize * 0.79, weight: .black, design: .rounded))
                                    .foregroundStyle(PhonicsTint.ink)
                                    .frame(width: tileSize, height: tileSize)
                                    .background(highlight == index ? PhonicsTint.gold : blockColor(0xfff6dc),
                                                in: RoundedRectangle(cornerRadius: 12))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(nextTile == index ? PhonicsTint.gold : blockColor(0x8f7d5c),
                                                          lineWidth: nextTile == index ? 5 : 3)
                                    }
                            }
                            .buttonStyle(.plain)
                            .disabled(!canTapTiles || nextTile.map { index > $0 } == true)
                            .accessibilityLabel("第 \(index + 1) 个字母 \(String(character))")
                            .accessibilityIdentifier("phoneme-\(index)")
                        }
                    }
                    .position(x: w * 0.56, y: max(90, h * 0.29))
                }
                tag.padding(15)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var pickAngle: Double {
        switch motion {
        case .ready: -56
        case .moving, .impact: 41
        default: -12
        }
    }

    private func targetBoard(size: CGFloat) -> some View {
        PixelProp(object: .target)
            .frame(width: size)
            .overlay {
                HStack(spacing: size * 0.035) {
                    Text(letter?.capital ?? "A").foregroundStyle(highlight == 0 ? PhonicsTint.gold : .white)
                    Text(letter?.phonemeTile ?? "a").foregroundStyle(highlight == 1 ? PhonicsTint.gold : .white)
                }
                .font(.system(size: size * 0.38, weight: .black, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .padding(.horizontal, size * 0.025)
                .frame(width: size * 0.70, height: size * 0.44)
                .background(blockColor(0x422c22), in: RoundedRectangle(cornerRadius: size * 0.035))
                .offset(y: -size * 0.095)
            }
            .rotationEffect(.degrees(hit && !reduceMotion ? 5 : 0))
            .animation(animation, value: motion)
            .accessibilityHidden(true)
    }

    private var tag: some View {
        Label(mine ? "水晶矿洞" : "方块草地", systemImage: mine ? "diamond.fill" : "leaf.fill")
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(mine ? .white : PhonicsTint.ink)
            .padding(.horizontal, 11).padding(.vertical, 8)
            .background(mine ? blockColor(0x50506b) : PhonicsTint.mist, in: Capsule())
            .accessibilityHidden(true)
    }
}
