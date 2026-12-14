import Foundation

struct PhonicsLetter: Identifiable {
    let id: String
    let example: String
    let icon: String

    var capital: String { id.uppercased() }
    var phonemeTile: String { id == "q" ? "qu" : id }

    static let all: [Self] = [
        .init(id: "a", example: "apple", icon: "apple.logo"),
        .init(id: "b", example: "ball", icon: "basketball.fill"),
        .init(id: "c", example: "cat", icon: "cat.fill"),
        .init(id: "d", example: "dog", icon: "dog.fill"),
        .init(id: "e", example: "egg", icon: "oval.fill"),
        .init(id: "f", example: "fish", icon: "fish.fill"),
        .init(id: "g", example: "goat", icon: "pawprint.fill"),
        .init(id: "h", example: "hat", icon: "graduationcap.fill"),
        .init(id: "i", example: "igloo", icon: "snowflake"),
        .init(id: "j", example: "jam", icon: "jar.fill"),
        .init(id: "k", example: "kite", icon: "diamond"),
        .init(id: "l", example: "leaf", icon: "leaf.fill"),
        .init(id: "m", example: "moon", icon: "moon.stars.fill"),
        .init(id: "n", example: "nest", icon: "bird.fill"),
        .init(id: "o", example: "octopus", icon: "water.waves"),
        .init(id: "p", example: "pig", icon: "pawprint.fill"),
        .init(id: "q", example: "queen", icon: "crown.fill"),
        .init(id: "r", example: "rabbit", icon: "hare.fill"),
        .init(id: "s", example: "sun", icon: "sun.max.fill"),
        .init(id: "t", example: "top", icon: "arrow.clockwise"),
        .init(id: "u", example: "umbrella", icon: "umbrella.fill"),
        .init(id: "v", example: "van", icon: "car.side.fill"),
        .init(id: "w", example: "web", icon: "point.3.connected.trianglepath.dotted"),
        .init(id: "x", example: "box", icon: "shippingbox.fill"),
        .init(id: "y", example: "yes", icon: "hand.thumbsup.fill"),
        .init(id: "z", example: "zebra", icon: "line.3.horizontal")
    ]

    static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
}

enum PhonicsWords {
    // Each spelling here uses the exact sounds taught on its three letter cards.
    static let supported = Set("""
        bad bag bat bed beg bet big bin bit bog bud bug bun bus cab can cap cat cob cod cog cop cot cub cup cut
        dab dad dam den dig dim dip dog dot dug fan fat fed fib fin fit fog fun gap gas get got gum gut had ham
        hat hem hen hid him hip hit hog hop hot hug hum hut jab jam jet jig job jog jot jug lap led leg let lid
        lip lit lob log lot mad man map mat men met mob mop mud mug nab nag nap net nib nip nod not nut
        pad pan pat peg pen pet pig pin pip pit pod pop pot pug pun pup rag ram ran rap rat red rib rid rig rip
        rob rod rot rub rug run rut sad sag sap sat set sip sit sob sod sub sum sun tab tag tan tap ten tin tip
        top tub tug van vat vet wag web wed wet wig win wit yam yap yes yet zip
        """.split(whereSeparator: \.isWhitespace).map(String.init))

    static func accepts(_ word: String) -> Bool { supported.contains(word) }
    static let recorded: Set<String> = ["cab", "dad", "bad", "fat"]

    static func icon(for word: String) -> String? {
        switch word {
        case "cab": "car.side.fill"
        case "dad": "person.crop.circle.fill"
        default: nil
        }
    }
}

struct LessonPlan: Codable, Equatable {
    let letters: [String]
    let words: [String]

    static let starter = Self(letters: ["a", "b", "c", "d"], words: ["cab", "dad"])
}

struct LessonDraft {
    let plan: LessonPlan
    let issues: [String]
    let missing: [String]

    private static func entries(_ input: String) -> [String] {
        var seen = Set<String>()
        return input.split { $0.isWhitespace || $0 == "," || $0 == "，" || $0 == "、" }
            .map { $0.lowercased() }
            .filter { seen.insert($0).inserted }
    }

    init(letters inputLetters: String, words inputWords: String) {
        var issues: [String] = []
        var missing: [String] = []
        var words: [String] = []
        let letters = Self.entries(inputLetters).filter { token in
            guard PhonicsLetter.byID[token] != nil else {
                issues.append("「\(token)」不是单个 A–Z 字母。")
                return false
            }
            return true
        }
        let selected = Set(letters)
        for word in Self.entries(inputWords) {
            guard PhonicsWords.accepts(word) else {
                issues.append("「\(word)」暂不支持逐音拼读。")
                continue
            }
            let absent = word.map(String.init).filter { !selected.contains($0) }
                .reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
            if absent.isEmpty {
                words.append(word)
            } else {
                issues.append("「\(word)」需要字母 \(absent.joined(separator: "、").uppercased())。")
                for id in absent where !missing.contains(id) { missing.append(id) }
            }
        }
        plan = LessonPlan(letters: letters, words: words)
        self.issues = issues
        self.missing = missing
    }
}

struct PhonicsSave: Codable {
    private(set) var plan = LessonPlan.starter
    private(set) var completedLetters = 0
    private(set) var completedWords = 0
    private(set) var alphabetIndex = 0
    private(set) var collected: Set<String> = []
    private(set) var introductoryWords: Set<String> = []
    var draftLetters = "A B C D"
    var draftWords = "cab dad"
    var bag = TreasureBag()

    var todayLetter: String? { plan.letters.indices.contains(completedLetters) ? plan.letters[completedLetters] : nil }
    var todayWord: String? { plan.words.indices.contains(completedWords) ? plan.words[completedWords] : nil }

    mutating func save(_ lesson: LessonPlan) {
        guard plan != lesson else { return }
        plan = lesson
        restart()
    }

    mutating func restart() {
        completedLetters = 0
        completedWords = 0
    }

    mutating func finishLetter(_ id: String, today: Bool) {
        if today {
            guard todayLetter == id else { return }
            completedLetters += 1
        } else {
            let ids = PhonicsLetter.all.map(\.id)
            guard let index = ids.firstIndex(of: id) else { return }
            if index == alphabetIndex { alphabetIndex += 1 }
        }
        collected.insert(id)
    }

    mutating func finishWord(_ word: String, today: Bool, index: Int) {
        if today {
            guard index == completedWords, todayWord == word else { return }
            completedWords += 1
        } else {
            guard (word == "cab" && collected.isSuperset(of: ["a", "b", "c"]))
                || (word == "dad" && collected.isSuperset(of: ["a", "d"])),
                  introductoryWords.insert(word).inserted else { return }
        }
        bag.collect()
    }
}
