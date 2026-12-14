import SwiftUI

struct PhonicsGame: View {
    private enum Page: Equatable { case home, settings, alphabet, letter, mine, summary, shop }
    private enum LetterStep { case listen, repeatSound, complete }
    private enum WordStep { case sounds, repeatWord, complete }

    private static let saveKey = "phonics-adventure-v1"
    @State private var data: PhonicsSave
    @State private var page: Page = .home
    @State private var shopBack: Page = .home
    @State private var today = true
    @State private var letter = PhonicsLetter.all[0]
    @State private var word = "cab"
    @State private var wordIndex = 0
    @State private var letterStep = LetterStep.listen
    @State private var wordStep = WordStep.sounds
    @State private var heardCount = 0
    @State private var focused: Int?
    @State private var motion: PhonicsMotion = .idle
    @State private var outfitReward: Outfit?
    @State private var chestOpen = false
    @State private var earnedGem = false
    @State private var isAnimating = false
    @State private var action: Task<Void, Never>?
    @State private var actionID: UUID?
    @State private var audio = PhonicsAudioPlayer()
    @State private var saveSubset = false
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    init() {
        let defaults = UserDefaults.standard
        if let saved = defaults.data(forKey: Self.saveKey),
           let restored = try? JSONDecoder().decode(PhonicsSave.self, from: saved) {
            _data = State(initialValue: restored)
        } else {
            var fresh = PhonicsSave()
            if let old = defaults.data(forKey: "letter-adventure-treasure-v1"),
               let bag = try? JSONDecoder().decode(TreasureBag.self, from: old) {
                fresh.bag = bag
            }
            _data = State(initialValue: fresh)
        }
    }

    private var busy: Bool { actionID != nil }
    private var guided: Bool { today ? wordIndex == 0 : word == "cab" }
    private var tint: PhonicsTint.Type { PhonicsTint.self }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 920
            let padding: CGFloat = geo.size.width >= 700 ? 30 : 16
            let stageHeight = wide ? min(560, max(330, geo.size.height - 135)) :
                min(445, max(250, geo.size.height * 0.44))
            ScrollView {
                VStack(spacing: 18) {
                    header
                    switch page {
                    case .home:
                        split(wide) {
                            PhonicsStage(mine: false, outfit: data.bag.equipped).frame(height: stageHeight)
                        } details: { homePanel }
                    case .letter:
                        split(wide) {
                            PhonicsStage(mine: false, outfit: data.bag.equipped, letter: letter,
                                         highlight: focused, motion: motion).frame(height: stageHeight)
                        } details: { letterPanel }
                    case .mine:
                        split(wide) {
                            PhonicsStage(mine: true, outfit: data.bag.equipped, word: word,
                                         highlight: focused,
                                         nextTile: guided && wordStep == .sounds && heardCount < word.count ? heardCount : nil,
                                         motion: motion,
                                         canTapTiles: !busy && wordStep != .complete, onTile: hearTile)
                                .frame(height: stageHeight)
                        } details: { minePanel }
                    case .alphabet: alphabetPanel
                    case .settings: settingsPanel
                    case .summary: summaryPanel
                    case .shop: shopPanel
                    }
                }
                .frame(maxWidth: 1240)
                .padding(.horizontal, padding)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(tint.paper.ignoresSafeArea())
        .foregroundStyle(tint.ink)
        .preferredColorScheme(.light)
    }

    @ViewBuilder
    private func split<Scene: View, Details: View>(_ wide: Bool,
        @ViewBuilder scene: () -> Scene, @ViewBuilder details: () -> Details
    ) -> some View {
        if wide {
            HStack(alignment: .top, spacing: 18) {
                scene().frame(maxWidth: .infinity)
                details().frame(width: 322)
            }
        } else {
            VStack(spacing: 14) { scene(); details() }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            if page != .home {
                Button { goBack() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 19, weight: .heavy))
                        .frame(width: 48, height: 48)
                        .background(tint.mist, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain)
                .disabled(isAnimating)
                .accessibilityLabel("返回")
                .accessibilityIdentifier("back")
            } else {
                Image(systemName: "cube.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(tint.green, in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("字母矿洞").font(.system(.title2, design: .rounded, weight: .black))
                Text("LETTER CAVERN")
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .tracking(2).foregroundStyle(tint.muted)
                    .accessibilityHidden(true)
            }
            .layoutPriority(1)
            Spacer(minLength: 2)
            if page == .home {
                Button { changePage(.settings) } label: {
                    Label("家长设置", systemImage: "gearshape.fill")
                        .labelStyle(.iconOnly)
                        .font(.system(size: 19, weight: .bold))
                        .frame(width: 48, height: 48)
                        .background(tint.mist, in: RoundedRectangle(cornerRadius: 13))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("parent-settings")
            }
            Button {
                shopBack = page
                outfitReward = nil
                chestOpen = false
                changePage(.shop)
            } label: {
                Label(data.bag.gems.formatted(), systemImage: "diamond.fill")
                    .font(.system(.body, design: .rounded, weight: .black))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .background(tint.gold, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(page == .shop || isAnimating)
            .accessibilityLabel("装扮宝箱，\(data.bag.gems) 颗宝石")
            .accessibilityIdentifier("outfit-shop")
        }
    }

    private var homePanel: some View {
        panel {
            caption("方块英语冒险", "sparkles")
            Text("听一听，\n跟着读！").font(.system(size: 39, weight: .black, design: .rounded))
                .accessibilityAddTraits(.isHeader)
            Text("和探险家学字母音，再把声音连成一个单词。")
                .font(.body).foregroundStyle(tint.muted)
            divider
            caption("\(data.plan.letters.count) 张字母卡 · \(data.plan.words.count) 个拼读词", "list.bullet.rectangle.fill")
            button("今日练习", icon: "play.fill", id: "today") { continueToday() }
            button("A–Z 字母册", icon: "book.fill", id: "alphabet", secondary: true) { openAlphabet() }
        }
    }

    private var letterPanel: some View {
        panel {
            caption(today ? "\(min(data.completedLetters + (letterStep == .complete ? 0 : 1), data.plan.letters.count)) / \(data.plan.letters.count) 张字母卡" :
                        "A–Z 字母册", "rectangle.fill.on.rectangle.fill")
            HStack(spacing: 12) {
                Text(letter.capital)
                    .foregroundStyle(focused == 0 ? tint.gold : .white)
                Text(letter.phonemeTile)
                    .foregroundStyle(focused == 1 ? tint.gold : .white)
            }
            .font(.system(size: 114, weight: .black, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 138)
            .background(tint.ink, in: RoundedRectangle(cornerRadius: 16))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("字母 \(letter.capital)")
            Text(letterStep == .listen ? "听我读" : letterStep == .complete ? "字母卡到手！" : "轮到你啦")
                .font(.system(.title2, design: .rounded, weight: .black))
                .accessibilityIdentifier("letter-step")
            Label(letter.example, systemImage: letter.icon)
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(tint.muted)
            if letterStep == .complete {
                button(today ? "继续探险" : "回字母册", icon: today ? "arrow.right" : "book.fill",
                       id: "letter-next") { if today { continueToday() } else { openAlphabet() } }
            } else {
                HStack(spacing: 8) {
                    button("再听一遍", icon: "speaker.wave.2.fill", id: "letter-repeat",
                           secondary: true, perform: demoLetter)
                    button("只听音", icon: "ear", id: "letter-sound", secondary: true, perform: hearLetter)
                }
                .disabled(busy)
                button("我读好了", icon: "checkmark", id: "letter-done", perform: finishLetter)
                    .disabled(busy || letterStep != .repeatSound)
            }
        }
    }

    private var minePanel: some View {
        panel {
            caption(today ? "拼读词 \(wordIndex + 1) / \(data.plan.words.count)" : "拼读示范", "diamond.fill")
            if wordStep == .complete {
                if let icon = PhonicsWords.icon(for: word) {
                    Image(systemName: icon)
                        .font(.system(size: 43, weight: .bold))
                        .foregroundStyle(tint.green)
                        .accessibilityHidden(true)
                }
                Text(word)
                    .font(.system(size: 84, weight: .black, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(earnedGem ? "读完啦，宝石 +1！" : "读完啦，这颗宝石已收集")
                    .font(.headline).accessibilityIdentifier("gem-result")
                button(today ? "继续探险" : "回字母册", icon: "arrow.right", id: "word-next") {
                    if today { continueToday() } else { openAlphabet() }
                }
            } else {
                Text(wordStep == .repeatWord ? "轮到你读整个词" : guided ? "从左往右听声音" : "先试着自己读")
                    .font(.system(.title, design: .rounded, weight: .black))
                Text(wordStep == .repeatWord ? "准备好后，挥镐挖宝。" :
                     guided ? "去点岩壁上的字母石，听一个，跟读一个。" : "忘了声音，就点一块字母石。")
                    .foregroundStyle(tint.muted)
                button(wordStep == .repeatWord ? "再听整词" : "连起来", icon: "point.topleft.down.to.point.bottomright.curvepath",
                       id: "blend-word", secondary: wordStep == .repeatWord, perform: blendWord)
                    .disabled(busy || (wordStep == .sounds && guided && heardCount < word.count))
                if wordStep == .repeatWord {
                    button("挖宝", icon: "hammer.fill", id: "mine-gem", perform: finishWord)
                        .disabled(busy)
                }
            }
        }
    }

    private var alphabetPanel: some View {
        panel {
            caption("跟读过 \(data.collected.count) / 26 张", "book.fill")
            Text("A–Z 字母册").font(.largeTitle.bold())
            if PhonicsLetter.all.indices.contains(data.alphabetIndex) {
                let next = PhonicsLetter.all[data.alphabetIndex]
                button("继续跟读 \(next.capital)", icon: "play.fill", id: "alphabet-resume") {
                    today = false
                    openLetter(next.id)
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: 10)], spacing: 10) {
                ForEach(PhonicsLetter.all) { item in
                    Button {
                        today = false
                        openLetter(item.id)
                    } label: {
                        Text("\(item.capital) \(item.id)")
                            .font(.system(size: 41, weight: .black, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .padding(.horizontal, 8)
                            .frame(maxWidth: .infinity, minHeight: 88)
                            .background(tint.mist, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(alignment: .topTrailing) {
                                if data.collected.contains(item.id) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundStyle(tint.green)
                                        .padding(6)
                                        .accessibilityHidden(true)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("alphabet-\(item.id)")
                }
            }
            if data.collected.isSuperset(of: ["a", "b", "c"]) {
                button("下矿洞拼 cab", icon: "diamond.fill", id: "intro-cab", secondary: true) {
                    today = false
                    openWord("cab", index: 0)
                }
            }
            if data.collected.isSuperset(of: ["a", "d"]) {
                button("下矿洞拼 dad", icon: "diamond.fill", id: "intro-dad", secondary: true) {
                    today = false
                    openWord("dad", index: 0)
                }
            }
        }
    }

    private var summaryPanel: some View {
        panel {
            caption("今日练习", "checkmark.seal.fill")
            Text("今天的探险完成啦！").font(.largeTitle.bold())
            Text("跟读了 \(data.completedLetters) 张字母卡，拼读了 \(data.completedWords) 个词。")
                .font(.title3).foregroundStyle(tint.muted)
            button("回到首页", icon: "house.fill", id: "summary-home") { changePage(.home) }
            button("再练一次", icon: "arrow.clockwise", id: "replay-today", secondary: true) {
                data.restart()
                persist()
                continueToday()
            }
        }
    }

    private var settingsPanel: some View {
        let draft = LessonDraft(letters: data.draftLetters, words: data.draftWords)
        return panel {
            caption("仅修改今日练习，字母册不变", "list.bullet.rectangle.fill")
            Text("家长设置").font(.largeTitle.bold())
            Text("用空格、逗号或换行分隔，按输入顺序练习。").foregroundStyle(tint.muted)
            field("今日字母", prompt: "A B C D", id: "lesson-letters", value: $data.draftLetters)
            field("今日单词（可留空）", prompt: "dad cab bad", id: "lesson-words", value: $data.draftWords)
            divider
            Text("课表预览：\(draft.plan.letters.count) 张字母卡 · \(draft.plan.words.count) 个拼读词")
                .font(.headline)
                .accessibilityIdentifier("lesson-preview")
            Text(draft.plan.letters.map { $0.uppercased() }.joined(separator: " · "))
                .font(.system(.title3, design: .monospaced, weight: .bold))
            if !draft.plan.words.isEmpty {
                Text(draft.plan.words.joined(separator: " · "))
                    .font(.system(.title3, design: .monospaced, weight: .bold))
            }
            ForEach(draft.issues, id: \.self) { Text($0).foregroundStyle(blockColor(0x983c24)) }
            if !draft.missing.isEmpty {
                button("补上 \(draft.missing.joined(separator: " ").uppercased())", icon: "plus.circle.fill",
                       id: "add-missing", secondary: true) {
                    data.draftLetters += " " + draft.missing.joined(separator: " ").uppercased()
                    persist()
                }
            }
            if let first = draft.plan.words.first {
                button("试听 \(first)", icon: "speaker.wave.2.fill", id: "preview-word", secondary: true) {
                    perform { try await audio.word(first) }
                }
                .disabled(busy)
            }
            button("保存并开始", icon: "checkmark", id: "save-lesson") {
                if draft.issues.isEmpty { saveLesson(draft.plan) } else { saveSubset = true }
            }
            .disabled(draft.plan.letters.isEmpty)
        }
        .confirmationDialog("有内容暂不能加入课表", isPresented: $saveSubset, titleVisibility: .visible) {
            Button("仅保存可用项") { saveLesson(draft.plan) }
            Button("返回修改", role: .cancel) {}
        } message: {
            Text("暂不能使用的内容仍保留在设置草稿里。")
        }
        .onChange(of: data.draftLetters) { _, _ in persist() }
        .onChange(of: data.draftWords) { _, _ in persist() }
    }

    private func field(_ title: String, prompt: String, id: String, value: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                if !value.wrappedValue.isEmpty {
                    Button("清空") { value.wrappedValue = "" }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(tint.green)
                        .frame(minHeight: 44)
                        .accessibilityLabel("清空\(title)")
                        .accessibilityIdentifier("clear-\(id)")
                }
            }
            TextField(title, text: value, prompt: Text(prompt), axis: .vertical)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .lineLimit(1...4)
                .font(.system(.title3, design: .monospaced))
                .padding(12)
                .frame(minHeight: 52)
                .background(tint.mist, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityIdentifier(id)
        }
    }

    private var shopPanel: some View {
        panel {
            caption("\(data.bag.gems) 颗宝石", "diamond.fill")
            Text("装扮宝箱").font(.largeTitle.bold())
            ZStack {
                PixelProp(object: .chest(chestOpen)).frame(width: 105)
                if let item = outfitReward {
                    Image(systemName: item.symbol)
                        .font(.system(size: 32, weight: .heavy))
                        .foregroundStyle(tint.green)
                        .offset(y: chestOpen ? -52 : -4)
                        .opacity(chestOpen ? 1 : 0)
                        .animation(reducedMotion ? nil : .spring(response: 0.32), value: chestOpen)
                        .accessibilityHidden(true)
                }
            }
            .frame(height: 125)
            ForEach(Outfit.allCases) { item in
                let owned = data.bag.owned.contains(item)
                let equipped = data.bag.equipped == item
                let missing = max(0, item.cost - data.bag.gems)
                HStack(spacing: 12) {
                    Image(systemName: item.symbol)
                        .font(.system(size: 22, weight: .bold))
                        .frame(width: 52, height: 52)
                        .background(tint.gold, in: RoundedRectangle(cornerRadius: 11))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title).font(.headline)
                        Text(owned ? "已经拥有" : missing > 0 ? "还差 \(missing) 颗宝石" : "\(item.cost) 颗宝石")
                            .font(.subheadline).foregroundStyle(tint.muted)
                    }
                    Spacer()
                    button(equipped ? "已装备" : owned ? "穿戴" : "兑换", icon: "checkmark",
                           id: "outfit-\(item.rawValue)", secondary: equipped) { redeem(item) }
                        .frame(width: 110)
                        .disabled(equipped || (!owned && missing > 0) || isAnimating)
                }
            }
        }
    }

    private func panel<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(21)
            .background(.white, in: RoundedRectangle(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(blockColor(0xe3e5d8)) }
    }

    private var divider: some View { Rectangle().fill(tint.mist).frame(height: 1).accessibilityHidden(true) }

    private func caption(_ text: String, _ icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(tint.green)
    }

    private func button(_ title: String, icon: String, id: String, secondary: Bool = false,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: icon)
                .font(.system(.body, design: .rounded, weight: .heavy))
                .lineLimit(1).minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity, minHeight: 54)
                .padding(.horizontal, 5)
        }
        .buttonStyle(PhonicsButtonStyle(secondary: secondary))
        .accessibilityIdentifier(id)
    }

    private func saveLesson(_ plan: LessonPlan) {
        data.save(plan)
        persist()
        continueToday()
    }

    private func persist() {
        if let payload = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(payload, forKey: Self.saveKey)
        }
    }

    private func goBack() {
        switch page {
        case .letter, .mine: changePage(today ? .home : .alphabet)
        case .shop: changePage(shopBack)
        default: changePage(.home)
        }
    }

    private func changePage(_ newPage: Page) {
        action?.cancel()
        audio.stop()
        actionID = nil
        focused = nil
        page = newPage
    }

    private func openAlphabet() { changePage(.alphabet) }

    private func continueToday() {
        today = true
        if let next = data.todayLetter { openLetter(next) }
        else if let next = data.todayWord { openWord(next, index: data.completedWords) }
        else { changePage(.summary) }
    }

    private func openLetter(_ id: String) {
        guard let selected = PhonicsLetter.byID[id] else { return }
        changePage(.letter)
        letter = selected
        letterStep = .listen
        motion = .idle
        demoLetter()
    }

    private func demoLetter() {
        let id = letter.id
        perform {
            focused = 0
            try await audio.clip("phonic-demo-\(id)")
            focused = 1
            try await audio.clip("phonic-sound-\(id)")
            focused = nil
            letterStep = .repeatSound
        }
    }

    private func hearLetter() {
        let id = letter.id
        perform {
            focused = 1
            try await audio.clip("phonic-sound-\(id)")
            focused = nil
        }
    }

    private func finishLetter() {
        guard letterStep == .repeatSound else { return }
        let id = letter.id
        perform(animate: true) {
            try await playMotion(mine: false)
            data.finishLetter(id, today: today)
            persist()
            letterStep = .complete
        }
    }

    private func openWord(_ value: String, index: Int) {
        changePage(.mine)
        word = value
        wordIndex = index
        wordStep = .sounds
        motion = .idle
        heardCount = 0
        earnedGem = false
    }

    private func hearTile(_ index: Int) {
        let tiles = word.map(String.init)
        guard wordStep != .complete, tiles.indices.contains(index), !guided || index <= heardCount else { return }
        perform {
            focused = index
            try await audio.clip("phonic-sound-\(tiles[index])")
            if index == heardCount { heardCount += 1 }
        }
    }

    private func blendWord() {
        guard !guided || heardCount >= word.count else { return }
        let value = word
        perform {
            if PhonicsWords.recorded.contains(value) {
                let duration = max(0.3, audio.start("phonic-slow-\(value)"))
                for index in 0..<value.count {
                    focused = index
                    try await Task.sleep(for: .seconds(duration / Double(value.count)))
                }
                try await Task.sleep(for: .milliseconds(230))
            }
            focused = nil
            try await audio.word(value)
            wordStep = .repeatWord
        }
    }

    private func finishWord() {
        guard wordStep == .repeatWord else { return }
        perform(animate: true) {
            focused = nil
            try await playMotion(mine: true)
            let previous = data.bag.gems
            data.finishWord(word, today: today, index: wordIndex)
            earnedGem = data.bag.gems > previous
            persist()
            wordStep = .complete
        }
    }

    private func playMotion(mine: Bool) async throws {
        motion = .ready
        try await Task.sleep(for: .milliseconds(reducedMotion ? 80 : 270))
        motion = .moving
        if !mine { audio.start("phonic-fx-release") }
        try await Task.sleep(for: .milliseconds(reducedMotion ? 80 : 260))
        motion = .impact
        audio.start(mine ? "phonic-fx-strike" : "phonic-fx-hit")
        try await Task.sleep(for: .milliseconds(reducedMotion ? 140 : 220))
        motion = .reward
        try await Task.sleep(for: .milliseconds(reducedMotion ? 120 : 240))
        audio.start("phonic-fx-reward")
        motion = .stored
        try await Task.sleep(for: .milliseconds(reducedMotion ? 80 : 260))
    }

    private func redeem(_ item: Outfit) {
        let alreadyOwned = data.bag.owned.contains(item)
        guard data.bag.select(item) else { return }
        persist()
        if !alreadyOwned {
            chestOpen = false
            outfitReward = item
            perform(animate: true) {
                try await Task.sleep(for: .milliseconds(135))
                chestOpen = true
                try await audio.clip("phonic-fx-reward")
            }
        }
    }

    private func perform(animate: Bool = false, _ body: @escaping @MainActor () async throws -> Void) {
        guard actionID == nil else { return }
        let id = UUID()
        actionID = id
        isAnimating = animate
        action = Task { @MainActor in
            defer {
                if actionID == id {
                    actionID = nil
                    isAnimating = false
                }
            }
            try? await body()
        }
    }
}

private struct PhonicsButtonStyle: ButtonStyle {
    let secondary: Bool
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(secondary || !enabled ? PhonicsTint.green : .white)
            .background(secondary || !enabled ? PhonicsTint.mist : PhonicsTint.green,
                        in: RoundedRectangle(cornerRadius: 13))
            .opacity(enabled ? (configuration.isPressed ? 0.78 : 1) : 0.50)
    }
}
