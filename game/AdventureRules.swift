import Foundation

enum AdventureLetter: String, CaseIterable, Identifiable {
    case m, s, t

    var id: Self { self }
    var upper: String { rawValue.uppercased() }
    var word: String {
        switch self {
        case .m: "moon"
        case .s: "sun"
        case .t: "top"
        }
    }
    var symbol: String {
        switch self {
        case .m: "moon.stars.fill"
        case .s: "sun.max.fill"
        case .t: "rotate.right.fill"
        }
    }
}

enum Outfit: String, CaseIterable, Identifiable, Codable {
    case hat, backpack, lantern

    var id: Self { self }
    var cost: Int {
        switch self {
        case .hat: 2
        case .backpack: 4
        case .lantern: 6
        }
    }
    var title: String {
        switch self {
        case .hat: "方块小帽"
        case .backpack: "彩色背包"
        case .lantern: "方块矿灯"
        }
    }
    var symbol: String {
        switch self {
        case .hat: "graduationcap.fill"
        case .backpack: "backpack.fill"
        case .lantern: "flashlight.on.fill"
        }
    }
}

struct TreasureBag: Codable {
    private(set) var gems = 0
    private(set) var owned: Set<Outfit> = []
    private(set) var equipped: Outfit?

    mutating func collect() { gems += 1 }

    @discardableResult
    mutating func select(_ item: Outfit) -> Bool {
        if !owned.contains(item) {
            guard gems >= item.cost else { return false }
            gems -= item.cost
            owned.insert(item)
        }
        equipped = item
        return true
    }
}

struct AdventureRun {
    enum Stage: Equatable { case meadow, gate, mine, summary }
    enum Outcome: Equatable { case wrong, correct }

    private static let meadowLessons: [AdventureLetter] = [.m, .s, .t, .s, .m]
    private static let mineLessons: [AdventureLetter] = [.t, .m, .s]
    static let meadowGoal = meadowLessons.count
    static let mineGoal = mineLessons.count

    private(set) var stage: Stage = .meadow
    private(set) var score = 0
    private(set) var mined = 0
    private(set) var misses = 0
    private(set) var awaitingAdvance = false
    private(set) var choices: [AdventureLetter] = [.s, .m]

    var letter: AdventureLetter {
        if stage == .mine || stage == .summary {
            return Self.mineLessons[min(mined - (awaitingAdvance ? 1 : 0), Self.mineGoal - 1)]
        }
        return Self.meadowLessons[min(score - (awaitingAdvance ? 1 : 0), Self.meadowGoal - 1)]
    }

    mutating func choose(_ candidate: AdventureLetter) -> Outcome? {
        guard stage == .meadow || stage == .mine,
              !awaitingAdvance, choices.contains(candidate) else { return nil }
        guard candidate == letter else {
            misses += 1
            return .wrong
        }
        if stage == .mine { mined += 1 } else { score += 1 }
        awaitingAdvance = true
        return .correct
    }

    mutating func advance() {
        guard awaitingAdvance else { return }
        awaitingAdvance = false
        misses = 0
        switch stage {
        case .meadow where score == Self.meadowGoal: stage = .gate
        case .mine where mined == Self.mineGoal: stage = .summary
        default: shuffleChoices()
        }
    }

    mutating func enterMine() {
        guard stage == .gate else { return }
        stage = .mine
        shuffleChoices()
    }

    private mutating func shuffleChoices() {
        var others = AdventureLetter.allCases.filter { $0 != letter }.shuffled()
        if stage == .meadow && score < 2 { others.removeLast() }
        choices = (others + [letter]).shuffled()
    }
}
