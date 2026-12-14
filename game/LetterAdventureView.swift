import SwiftUI
import Foundation

struct LetterAdventureView: View {
    private enum Page { case home, play, shop }

    @AppStorage("letter-adventure-treasure-v1") private var savedBag = Data()
    @State private var bag = TreasureBag()
    @State private var page = Page.home
    @State private var shopReturn = Page.home
    @State private var run = AdventureRun()
    @State private var audio = AdventureAudio()
    @State private var previewTask: Task<Void, Never>?
    @State private var attemptTask: Task<Void, Never>?
    @State private var activeTarget: AdventureLetter?
    @State private var feedback: AdventureRun.Outcome?
    @State private var flight = false
    @State private var collectedFlight = false
    @State private var storeMessage = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let ink = blockColor(0x233932)
    private let muted = blockColor(0x4d6054)
    private let paper = blockColor(0xf7f4e9)
    private let green = blockColor(0x21684f)
    private let gold = blockColor(0xffdc80)
    private var isMine: Bool { run.stage == .mine }

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width >= 620
            let margin: CGFloat = wide ? 26 : 16
            let sceneHeight = min(450, max(190, proxy.size.height - (wide ? 94 : 385)))
            ScrollView {
                VStack(spacing: 14) {
                    header
                    switch page {
                    case .home:
                        paired(wide: wide) { cover(mine: false, height: sceneHeight) } side: { welcome }
                    case .play:
                        switch run.stage {
                        case .meadow, .mine:
                            paired(wide: wide) { scene(height: sceneHeight) } side: { roundPanel }
                        case .gate:
                            paired(wide: wide) { cover(mine: true, height: sceneHeight) } side: { gate }
                        case .summary:
                            paired(wide: wide) { cover(mine: true, height: sceneHeight) } side: { summary }
                        }
                    case .shop: shop
                    }
                }
                .frame(maxWidth: 1050)
                .padding(.horizontal, margin)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(paper.ignoresSafeArea())
        .foregroundStyle(ink)
        .preferredColorScheme(.light)
        .onAppear {
            if let restored = try? JSONDecoder().decode(TreasureBag.self, from: savedBag) { bag = restored }
        }
    }

    private func paired<Scene: View, Side: View>(
        wide: Bool, @ViewBuilder scene: () -> Scene, @ViewBuilder side: () -> Side
    ) -> some View {
        Group {
            if wide {
                HStack(alignment: .top, spacing: 16) {
                    scene().frame(maxWidth: .infinity)
                    side().frame(width: 248)
                }
            } else {
                VStack(spacing: 12) { scene(); side() }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "cube.fill")
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(green, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("字母矿洞").font(.system(size: 21, weight: .black))
                Text("LETTER CAVERN")
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(muted)
                    .accessibilityHidden(true)
            }
            Spacer(minLength: 4)
            if page != .shop {
                Button(action: openShop) { gemBadge }
                    .buttonStyle(.plain)
                    .accessibilityLabel("装扮商店，\(bag.gems) 颗宝石")
                    .disabled(activeTarget != nil)
            } else {
                gemBadge.accessibilityLabel("\(bag.gems) 颗宝石")
            }
        }
    }

    private var gemBadge: some View {
        Label(bag.gems.formatted(), systemImage: "diamond.fill")
            .font(.system(size: 16, weight: .black, design: .rounded))
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(gold, in: Capsule())
    }

    private func cover(mine: Bool, height: CGFloat) -> some View {
        ZStack {
            BlockLandscape(mine: mine)
            VStack {
                Spacer(minLength: 0)
                HStack(alignment: .bottom, spacing: 15) {
                    BlockExplorer(outfit: bag.equipped).frame(width: min(132, height * 0.38))
                    VStack(spacing: 4) {
                        BlockTarget(mine: mine, index: 1).frame(width: min(104, height * 0.32))
                        letterTile(mine ? "s" : "m", color: gold, size: 40)
                    }
                }
                Spacer().frame(height: height * 0.15)
            }
            .accessibilityHidden(true)
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(alignment: .topLeading) { sceneTag(mine ? "水晶矿洞" : "方块草地", mine: mine) }
    }

    private var welcome: some View {
        panel {
            Text("找到字母，挖出宝石！").font(.title2.bold())
            Text("和方块探险家一起找大小写字母，听一听，再到矿洞收集宝石。")
                .font(.subheadline).foregroundStyle(muted)
            action("开始探险", icon: "play.fill", id: "start") { startRun() }
        }
    }

    private var gate: some View {
        panel {
            Text("矿洞开门啦！").font(.title2.bold())
            Text("你找对了 \(AdventureRun.meadowGoal) 个字母。拿上字母铲，进去找宝石吧！")
                .font(.subheadline).foregroundStyle(muted)
            action("进入矿洞", icon: "arrow.turn.down.right", id: "enter-mine") {
                clearPreview()
                run.enterMine()
            }
        }
    }

    private var summary: some View {
        panel {
            Text("宝石到手啦！").font(.title2.bold())
            Label("这次挖到 \(run.mined) 颗", systemImage: "diamond.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(muted)
            HStack(spacing: 6) {
                ForEach(AdventureLetter.allCases) { letter in
                    Button {
                        preview(["name-\(letter.rawValue)", "sound-\(letter.rawValue)"])
                    } label: {
                        Text("\(letter.upper) \(letter.rawValue)")
                            .font(.system(.body, design: .rounded, weight: .heavy))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(blockColor(0xe4f0df), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("复听 \(letter.upper) 的字母名和字母音")
                }
            }
            action("去换装扮", icon: "bag.fill", id: "summary-shop") { openShop() }
            action("再玩一次", icon: "arrow.clockwise", id: "replay", secondary: true) { startRun() }
        }
    }

    private func scene(height: CGFloat) -> some View {
        GeometryReader { proxy in
            let size = proxy.size
            let targetSize = min(size.width * 0.22, height * 0.36, 115)
            let targetY = height * 0.48
            let heroWidth = min(size.width * 0.31, height * 0.30, 130)
            let heroPoint = CGPoint(x: size.width * 0.24, y: height * 0.77)
            let toolPoint = CGPoint(x: heroPoint.x + heroWidth * 0.55, y: heroPoint.y - heroWidth * 0.10)
            ZStack(alignment: .topLeading) {
                BlockLandscape(mine: isMine)
                BlockExplorer(outfit: bag.equipped).frame(width: heroWidth).position(heroPoint)
                tool.position(toolPoint)
                if let target = activeTarget, let index = run.choices.firstIndex(of: target), feedback == nil {
                    let point = CGPoint(x: targetX(index, width: size.width), y: targetY)
                    Image(systemName: isMine ? "sparkle" : "circle.hexagongrid.fill")
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundStyle(gold)
                        .shadow(color: gold, radius: 8)
                        .position(flight ? point : toolPoint)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                ForEach(Array(run.choices.enumerated()), id: \.element) { index, letter in
                    targetButton(letter, index: index, width: targetSize)
                        .position(x: targetX(index, width: size.width), y: targetY)
                }
                if let target = activeTarget, let index = run.choices.firstIndex(of: target),
                   let feedback, feedback == .wrong || isMine {
                    let x = targetX(index, width: size.width)
                    let destination = CGPoint(x: size.width - 38, y: 26)
                    Image(systemName: feedback == .correct ? "diamond.fill" : (isMine ? "smoke.fill" : "sparkle"))
                        .font(.system(size: 25, weight: .heavy))
                        .foregroundStyle(feedback == .correct ? gold : .white.opacity(0.88))
                        .shadow(radius: 3)
                        .scaleEffect(collectedFlight ? 0.45 : 1)
                        .opacity(collectedFlight ? 0 : 1)
                        .position(collectedFlight && feedback == .correct ? destination :
                                    CGPoint(x: x, y: targetY - targetSize * 0.36))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                sceneTag(isMine ? "02  水晶矿洞" : "01  方块草地", mine: isMine)
                if feedback == .correct {
                    HStack {
                        Spacer(minLength: 0)
                        Label(isMine ? "+1 宝石" : "+1 分", systemImage: isMine ? "diamond.fill" : "star.fill")
                            .font(.subheadline.bold())
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(gold, in: Capsule())
                    }
                    .padding(12)
                    .allowsHitTesting(false)
                }
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private func targetX(_ index: Int, width: CGFloat) -> CGFloat {
        width * (0.51 + (CGFloat(index) - CGFloat(run.choices.count - 1) / 2) * 0.27)
    }

    private var tool: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2)
                .fill(blockColor(0x845837)).frame(width: isMine ? 16 : 9, height: 9)
            letterTile(run.letter.upper, color: gold, size: 36)
            if !isMine {
                RoundedRectangle(cornerRadius: 2)
                    .fill(blockColor(0x406c5d)).frame(width: 9, height: 14)
            }
        }
        .rotationEffect(.degrees(isMine && activeTarget != nil && !reduceMotion ? -25 : 0))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: activeTarget)
        .fixedSize()
        .accessibilityHidden(true)
    }

    private func targetButton(_ letter: AdventureLetter, index: Int, width: CGFloat) -> some View {
        let matched = activeTarget == letter && feedback == .correct
        let hinted = run.misses >= 2 && letter == run.letter && !run.awaitingAdvance
        let tileColor = matched || hinted ? gold : blockColor(0xfff7df)
        return Button { select(letter) } label: {
            VStack(spacing: -3) {
                Group {
                    if matched && isMine {
                        Image(systemName: "diamond.fill")
                            .font(.system(size: width * 0.42, weight: .heavy))
                            .foregroundStyle(gold)
                            .frame(width: width, height: width * 0.8)
                    } else {
                        BlockTarget(mine: isMine, index: index)
                            .frame(width: width, height: width * 0.8)
                    }
                }
                letterTile(letter.rawValue, color: tileColor, size: max(40, min(width * 0.69, 58)))
            }
            .frame(width: width)
            .contentShape(Rectangle())
            .shadow(color: hinted || matched ? gold.opacity(0.9) : .clear, radius: 10)
            .scaleEffect(matched && !reduceMotion ? (isMine ? 0.95 : 1.10) : 1)
            .offset(y: matched && !isMine && !reduceMotion ? -7 : 0)
            .animation(reduceMotion ? nil : .spring(response: 0.25), value: matched)
        }
        .buttonStyle(.plain)
        .disabled(activeTarget != nil)
        .accessibilityLabel("小写 \(letter.rawValue)")
        .accessibilityIdentifier("target-\(letter.rawValue)")
    }

    private var roundPanel: some View {
        let status = isMine ? "宝石" : "配对"
        let progress = isMine ? run.mined : run.score
        let goal = isMine ? AdventureRun.mineGoal : AdventureRun.meadowGoal
        return panel {
            HStack {
                Text(isMine ? "用字母铲挖宝" : "点一点字母怪").font(.headline)
                Spacer(minLength: 4)
                Text("\(status) \(progress)/\(goal)")
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(muted)
            }
            HStack(spacing: 6) {
                ForEach(0..<goal, id: \.self) { index in
                    Capsule().fill(index < progress ? green : blockColor(0xe5e9de)).frame(height: 6)
                }
            }
            .accessibilityHidden(true)
            HStack(spacing: 10) {
                letterTile(run.letter.upper, color: gold, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(instruction).font(.system(.title3, design: .rounded, weight: .heavy))
                        .accessibilityIdentifier("round-instruction")
                    Text(feedback == .correct ? "听一听它的字母音" : "找配对的小写字母")
                        .font(.caption).foregroundStyle(muted)
                }
            }
            HStack(spacing: 8) {
                listenButton("听名字", icon: "speaker.wave.2.fill", id: "listen-name") {
                    preview(["name-\(run.letter.rawValue)"])
                }
                listenButton("听字母音", icon: run.letter.symbol, id: "listen-sound") {
                    preview(["sound-\(run.letter.rawValue)", "word-\(run.letter.rawValue)"])
                }
            }
            .disabled(activeTarget != nil)
        }
    }

    private var instruction: String {
        switch feedback {
        case .correct: "\(run.letter.upper) → \(run.letter.rawValue)，找对啦！"
        case .wrong: "没关系，再找找"
        case nil: "手上的字母是 \(run.letter.upper)"
        }
    }

    private var shop: some View {
        panel {
            Text("矿洞装扮铺").font(.title2.bold())
            if !storeMessage.isEmpty {
                Text(storeMessage).font(.subheadline.bold()).foregroundStyle(green)
            }
            ForEach(Outfit.allCases) { item in
                let owned = bag.owned.contains(item)
                let equipped = bag.equipped == item
                let remaining = max(0, item.cost - bag.gems)
                HStack(spacing: 10) {
                    Image(systemName: item.symbol)
                        .font(.system(size: 19, weight: .bold))
                        .frame(width: 44, height: 44)
                        .background(gold, in: RoundedRectangle(cornerRadius: 10))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title).font(.subheadline.bold())
                        Text(owned ? "已经拥有" : (remaining > 0 ? "还差 \(remaining) 颗宝石" : "\(item.cost) 颗宝石"))
                            .font(.caption).foregroundStyle(muted)
                    }
                    Spacer(minLength: 4)
                    Button {
                        guard bag.select(item) else { return }
                        saveBag()
                        storeMessage = "已装备：\(item.title)"
                    } label: {
                        Text(equipped ? "已装备" : (owned ? "穿戴" : "兑换"))
                            .font(.subheadline.bold())
                            .foregroundStyle(equipped || (!owned && remaining > 0) ? muted : .white)
                            .frame(minWidth: 68, minHeight: 44)
                            .background(equipped || (!owned && remaining > 0) ? blockColor(0xe5e9de) : green,
                                        in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .disabled(equipped || (!owned && remaining > 0))
                    .accessibilityLabel("\(equipped ? "已装备" : (owned ? "穿戴" : "兑换"))\(item.title)")
                    .accessibilityIdentifier("outfit-\(item.rawValue)")
                }
            }
            action("返回", icon: "arrow.left", id: "shop-back", secondary: true) { page = shopReturn }
        }
        .frame(maxWidth: 500)
        .frame(maxWidth: .infinity)
    }

    private func panel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10, content: content)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(.white, in: RoundedRectangle(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(blockColor(0xe4e5da)) }
    }

    private func action(_ title: String, icon: String, id: String, secondary: Bool = false,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: icon)
                .font(.system(.body, design: .rounded, weight: .heavy))
                .foregroundStyle(secondary ? green : .white)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(secondary ? blockColor(0xe4f0df) : green, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func listenButton(_ title: String, icon: String, id: String,
                              perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: icon)
                .font(.system(size: 14, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(green)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(blockColor(0xe4f0df), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(id)
    }

    private func sceneTag(_ name: String, mine: Bool) -> some View {
        Text(name)
            .font(.system(size: 12, weight: .heavy, design: .monospaced))
            .foregroundStyle(mine ? .white : ink)
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(mine ? blockColor(0x4d4965) : blockColor(0xe2f3dc), in: RoundedRectangle(cornerRadius: 8))
            .padding(12)
    }

    private func letterTile(_ value: String, color: Color, size: CGFloat) -> some View {
        Text(value)
            .font(.system(size: size * 0.72, weight: .black, design: .rounded))
            .frame(width: size, height: size)
            .background(color, in: RoundedRectangle(cornerRadius: 7))
            .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(ink.opacity(0.29), lineWidth: 2) }
    }

    private func openShop() {
        clearPreview()
        shopReturn = page
        storeMessage = ""
        page = .shop
    }

    private func startRun() {
        attemptTask?.cancel()
        activeTarget = nil
        feedback = nil
        run = AdventureRun()
        page = .play
        preview(["intro"])
    }

    private func saveBag() {
        if let encoded = try? JSONEncoder().encode(bag) { savedBag = encoded }
    }

    private func clearPreview() {
        previewTask?.cancel()
        audio.stop()
    }

    private func preview(_ clips: [String]) {
        clearPreview()
        previewTask = Task { @MainActor in
            for clip in clips {
                guard !Task.isCancelled else { return }
                let duration = audio.play(clip)
                try? await Task.sleep(for: .seconds(duration + 0.16))
            }
        }
    }

    private func select(_ target: AdventureLetter) {
        guard activeTarget == nil, let outcome = run.choose(target) else { return }
        clearPreview()
        let letter = run.letter.rawValue
        if outcome == .correct && isMine {
            bag.collect()
            saveBag()
        }
        activeTarget = target
        feedback = nil
        flight = false
        collectedFlight = false
        let nameDuration = audio.play("name-\(letter)")
        attemptTask = Task { @MainActor in
            do {
                try await Task.sleep(for: .milliseconds(30))
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.20)) { flight = true }
                try await Task.sleep(for: .milliseconds(210))
                feedback = outcome
                if (isMine || outcome == .wrong) && !reduceMotion {
                    try await Task.sleep(for: .milliseconds(45))
                    withAnimation(.easeOut(duration: 0.42)) { collectedFlight = true }
                }
                try await Task.sleep(for: .seconds(max(0, nameDuration - 0.24) + 0.16))
                let replyDuration = audio.play(outcome == .correct ? "sound-\(letter)" : "retry")
                try await Task.sleep(for: .seconds(max(replyDuration + 0.20, outcome == .correct ? 0.65 : 0.40)))
                if outcome == .correct { run.advance() }
                activeTarget = nil
                feedback = nil
            } catch {
                return
            }
        }
    }
}
