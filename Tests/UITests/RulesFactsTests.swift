import XCTest
@testable import UI
@testable import GameEngine
import GameWorld

/// What the Rules pages STATE, held against what the engines DO (D-152).
///
/// The pages take their numbers from `RulesFacts`, which reads the engines' own constants
/// wherever they are public. This file covers the rest: the numbers the game keeps private
/// (they are written in `RulesFacts` and PLAYED here), and the statements that are a word,
/// not a number — «il banco si ferma anche con un 17 morbido», «l'apertura si controlla allo
/// showdown». If a rule changes, a test here fails before the page goes on saying the old one.
final class RulesFactsTests: XCTestCase {

    private func c(_ rank: Rank, _ suit: Suit) -> Card { Card(rank, suit) }

    // MARK: - Texas Hold'em

    func testTheTexasPageMatchesTheTablesAndTheEngine() throws {
        // «Si gioca in 4», at every Texas table of the app.
        for rules in [TableRules.classic, .fast, .skypoolClassic, .skypoolFast] {
            XCTAssertEqual(rules.personalities.count + 1, RulesFacts.texasPlayers)
        }
        XCTAssertEqual(RulesFacts.texasPlayers, 4)
        // «Ai tavoli Rapido c'è la mano decisiva»: the Fast tables have it, the Classic do not.
        XCTAssertTrue(TableRules.fast.decisiveHandBoost && TableRules.skypoolFast.decisiveHandBoost)
        XCTAssertFalse(TableRules.classic.decisiveHandBoost || TableRules.skypoolClassic.decisiveHandBoost)
        let boost = DecisiveHandBoost()
        for _ in 0..<RulesFacts.texasDecisiveStreak { XCTAssertFalse(boost.isNextHandDecisive); boost.recordHand(anyFoldPreflop: false) }
        XCTAssertTrue(boost.isNextHandDecisive, "after that many hands with no fold before the flop")
        // «…con i bui raddoppiati»: the doubling is written in the table's model. A guard
        // on the source, as cheap as it is: it says the line is there, not that it works.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let model = try String(contentsOf: root.appendingPathComponent("UI/TableViewModel.swift"), encoding: .utf8)
        XCTAssertTrue(model.contains("overrideSmallBlind: rules.smallBlind * 2") && model.contains("overrideBigBlind: rules.bigBlind * 2"),
                      "the decisive hand no longer doubles the blinds: rules.texas.special.2 says it does")
    }

    func testAHandOfTexasGoesAsThePageSays() throws {
        var hand = HoldemHand(seats: (0..<4).map { Seat(id: $0, stack: 5000) }, buttonIndex: 0,
                              smallBlind: 20, bigBlind: 40, seed: 11)
        // The two players after the button post the blinds; the one after the big blind speaks first.
        XCTAssertEqual(hand.seats.map(\.streetBet), [0, 20, 40, 0])
        XCTAssertEqual(hand.actingSeatID, 3)
        // «La puntata minima è il big blind. Un rilancio deve alzare … almeno di quanto l'ha alzata il precedente.»
        XCTAssertEqual(hand.legalActions()?.minRaiseTo, 80)
        XCTAssertEqual(hand.legalActions()?.maxRaiseTo, 5000, "No Limit: up to all one's fiches")
        try hand.apply(.raise(140))                       // a raise of 100
        XCTAssertEqual(hand.legalActions()?.minRaiseTo, 240, "the next raise is at least 100 more")
        for _ in 0..<3 { try hand.apply(.call) }
        // After the flop the first player still in after the button speaks first.
        XCTAssertEqual(hand.board.count, 3)
        XCTAssertEqual(hand.actingSeatID, 1)
        XCTAssertEqual(hand.legalActions()?.minBetTo, 40)

        // «Quando si resta in due, lo small blind lo mette chi ha il button.»
        let headsUp = HoldemHand(seats: [Seat(id: 0, stack: 1000), Seat(id: 1, stack: 1000)], buttonIndex: 0,
                                 smallBlind: 20, bigBlind: 40, seed: 3)
        XCTAssertEqual(headsUp.seats.map(\.streetBet), [20, 40])
    }

    // MARK: - Pot Limit, Omaha

    /// The page's worked example of the cap, played at an Omaha table.
    func testThePotLimitExampleIsWhatTheEngineAllows() throws {
        let example = RulesFacts.potLimitExample
        var hand = OmahaHand(seats: (0..<3).map { OmahaSeat(id: $0, stack: 5000) }, buttonIndex: 0,
                             smallBlind: 10, bigBlind: 20, seed: 5)
        try hand.apply(.call); try hand.apply(.call); try hand.apply(.check)      // 60 in the pot, flop
        XCTAssertEqual(hand.board.count, 3)
        // «Chi punta per primo … può mettere al massimo quanto c'è nel piatto.»
        XCTAssertEqual(hand.legalActions()?.maxBetTo, example.pot)
        XCTAssertEqual(hand.legalActions()?.minBetTo, 20, "the minimum bet is the big blind")
        try hand.apply(.bet(example.bet))
        // «Chi parla dopo può rilanciare fino a…»
        XCTAssertEqual(hand.legalActions()?.maxRaiseTo, example.cap)
        XCTAssertEqual(hand.legalActions()?.callAmount, example.bet)
        XCTAssertEqual(example.cap, example.bet + example.potAfterCall, "the call, plus the pot after the call")
        XCTAssertEqual(example.potAfterCall, example.pot + 2 * example.bet)
    }

    func testTheOmahaTableIsWhatThePageSays() {
        let rules = OmahaTableRules.skypoolMarble
        XCTAssertEqual(RulesFacts.omahaPlayers, 4)
        // «Ogni 12 mani giocate aumentano del 50 per cento.»
        let before = rules.escalation.blinds(baseSmall: rules.smallBlind, baseBig: rules.bigBlind,
                                             afterPlayedHands: rules.escalation.interval - 1)
        let after = rules.escalation.blinds(baseSmall: rules.smallBlind, baseBig: rules.bigBlind,
                                            afterPlayedHands: rules.escalation.interval)
        XCTAssertEqual(before.big, rules.bigBlind)
        XCTAssertEqual(after.big * 100, rules.bigBlind * (100 + RulesFacts.growthPercent(rules.escalation)))
        XCTAssertEqual(rules.escalation.interval, 12)
        XCTAssertEqual(RulesFacts.growthPercent(rules.escalation), 50)
    }

    // MARK: - Five-Card Draw

    private func drawHand(seats: Int = 4, top: [Card] = []) -> FiveCardDrawHand {
        let rules = DrawTableRules.riverwoodWhiskey
        let stacks = (0..<seats).map { DrawSeat(id: $0, stack: 5000) }
        return top.isEmpty
            ? FiveCardDrawHand(seats: stacks, buttonIndex: 0, ante: rules.ante, smallBet: rules.smallBet, bigBet: rules.bigBet, seed: 9)
            : FiveCardDrawHand(seats: stacks, buttonIndex: 0, ante: rules.ante, smallBet: rules.smallBet, bigBet: rules.bigBet,
                               deck: Deck(arranged: top))
    }

    func testTheDrawExchangesAtMostFourCards() throws {
        var hand = drawHand()
        XCTAssertEqual(hand.actingSeatID, 1, "the player after the button speaks first")
        try hand.apply(.bet)
        for _ in 0..<3 { try hand.apply(.call) }
        XCTAssertEqual(hand.drawingSeatID, 1, "the exchange starts from the player after the button")
        let options = try XCTUnwrap(hand.drawOptions())
        XCTAssertEqual(options.maxDiscards, RulesFacts.drawMaxDiscards)
        XCTAssertThrowsError(try hand.discard(options.cards), "five cards cannot be changed")
        try hand.discard(Array(options.cards.prefix(RulesFacts.drawMaxDiscards)))
    }

    /// «Secondo giro: parla ancora per primo il giocatore dopo il button, non chi ha aperto.»
    func testAfterTheExchangeThePlayerAfterTheButtonSpeaksFirstNotTheOpener() throws {
        var hand = drawHand()
        try hand.apply(.check)                       // seat 1
        try hand.apply(.bet)                         // seat 2 opens
        try hand.apply(.call); try hand.apply(.call); try hand.apply(.call)
        while hand.drawingSeatID != nil { try hand.discard([]) }
        XCTAssertEqual(hand.phase, .secondBet)
        XCTAssertEqual(hand.actingSeatID, 1, "not seat 2, who opened")
        // «…nel secondo giro valgono la puntata grande, che è il doppio.»
        XCTAssertEqual(hand.legalActions()?.betUnit, 2 * DrawTableRules.riverwoodWhiskey.smallBet)
        XCTAssertEqual(DrawTableRules.riverwoodWhiskey.bigBet, 2 * DrawTableRules.riverwoodWhiskey.smallBet)
    }

    /// «Per aprire serve almeno una coppia di fanti … oppure una combinazione più alta.»
    func testOpeningTakesAPairOfJacksOrBetter() {
        let hand = drawHand()
        let kickers = [c(.nine, .clubs), c(.six, .diamonds), c(.three, .spades)]
        XCTAssertFalse(hand.qualifiesToOpen([c(.ten, .spades), c(.ten, .hearts)] + kickers), "two tens do not open")
        for rank in [Rank.jack, .queen, .king, .ace] {
            XCTAssertTrue(hand.qualifiesToOpen([c(rank, .spades), c(rank, .hearts)] + kickers), "two \(rank) open")
        }
        XCTAssertTrue(hand.qualifiesToOpen([c(.two, .spades), c(.two, .hearts), c(.four, .clubs), c(.four, .diamonds), c(.nine, .spades)]),
                      "a higher combination opens, whatever its ranks")
    }

    /// «Il tavolo non impedisce di aprire senza … chi arriva allo showdown è squalificato,
    /// qualunque mano abbia … Se invece tutti gli altri lasciano, vince il piatto.»
    func testAnOpeningWithoutJacksIsJudgedAtShowdownOnly() throws {
        // Two seats, button on seat 0: seat 1 is dealt first. Seat 1: ace high, no pair.
        // Seat 0: seven high — the worse hand of the two.
        let aceHigh = [c(.ace, .spades), c(.king, .hearts), c(.queen, .diamonds), c(.jack, .clubs), c(.nine, .spades)]
        let sevenHigh = [c(.seven, .hearts), c(.five, .clubs), c(.four, .diamonds), c(.three, .spades), c(.two, .hearts)]
        let top = zip(aceHigh, sevenHigh).flatMap { [$0, $1] }

        var shown = drawHand(seats: 2, top: top)
        XCTAssertEqual(shown.legalActions()?.hasOpeners, false)
        XCTAssertEqual(shown.legalActions()?.canBet, true, "nothing stops the bet")
        try shown.apply(.bet); try shown.apply(.call)
        try shown.discard([]); try shown.discard([])
        try shown.apply(.check); try shown.apply(.check)
        let result = try XCTUnwrap(shown.result)
        XCTAssertTrue(result.openerDisqualified)
        XCTAssertEqual(Array(result.payouts.keys), [0], "the better hand opened without jacks: the pot goes to the other")
        XCTAssertEqual(result.payouts[0], shown.pot, "and the opener's fiches stay in it")

        var stolen = drawHand(seats: 2, top: top)
        try stolen.apply(.bet); try stolen.apply(.fold)
        let taken = try XCTUnwrap(stolen.result)
        XCTAssertFalse(taken.openerDisqualified)
        XCTAssertEqual(Array(taken.payouts.keys), [1], "everybody folded: the opener wins and shows nothing")
    }

    /// «Chi apre con due fanti e poi li scarta nello scambio resta in regola.»
    func testOpenersCountAsTheyWereAtTheOpening() throws {
        let jacks = [c(.jack, .spades), c(.jack, .hearts), c(.nine, .diamonds), c(.six, .clubs), c(.three, .spades)]
        let other = [c(.seven, .hearts), c(.five, .clubs), c(.four, .diamonds), c(.three, .hearts), c(.two, .hearts)]
        var hand = drawHand(seats: 2, top: zip(jacks, other).flatMap { [$0, $1] })
        try hand.apply(.bet); try hand.apply(.call)
        try hand.discard([c(.jack, .spades), c(.jack, .hearts)])      // the opener throws the jacks away
        try hand.discard([])
        try hand.apply(.check); try hand.apply(.check)
        XCTAssertEqual(hand.result?.openerDisqualified, false)
    }

    /// A table of four where everybody does the same thing, switchable while it plays.
    private final class DrawTable: DrawActionProvider {
        enum Mode { case passes, opensAndCalls, raisesAllItCan }
        var mode: Mode
        init(_ mode: Mode) { self.mode = mode }
        func provideAction(for context: DrawBotContext) async -> DrawAction {
            switch mode {
            case .passes: break
            case .opensAndCalls: if context.legal.canBet { return .bet }
            case .raisesAllItCan:
                if context.legal.canBet { return .bet }
                if context.legal.canRaise { return .raise }
            }
            if context.legal.canCall { return .call }
            return context.legal.canCheck ? .check : .fold
        }
        func provideDiscards(for context: DrawDrawContext) async -> [Card] { [] }
    }

    private func whiskey(_ table: DrawTable, seed: UInt64) -> DrawSessionDriver {
        let rules = DrawTableRules.riverwoodWhiskey
        return DrawSessionDriver(capacity: 4,
                                 seats: (0..<4).map { DrawSeatAssignment(position: $0, playerID: $0, chips: 1_000_000, provider: table) },
                                 buttonPosition: 0, ante: rules.ante, smallBet: rules.smallBet, bigBet: rules.bigBet, seed: seed,
                                 progressiveAnte: rules.progressiveAnte, decisiveHands: rules.decisiveHands)
    }

    /// The raises of the first betting round of the hand a driver plays next.
    private func raisesInTheFirstRound(of driver: DrawSessionDriver) async throws -> Int {
        let stream = await driver.events(as: .spectator)
        let listening = Task { () -> Int in
            var raises = 0
            for await event in stream {
                if case .handEnded = event.payload { break }
                if case let .playerActed(_, action, round) = event.payload, round == .first, case .raised = action { raises += 1 }
            }
            return raises
        }
        _ = try await driver.playHand()
        return await listening.value
    }

    /// The Whiskey table as the page tells it, played with the table's own stakes: the ante
    /// that grows after a void hand and comes back, the raises allowed at an ordinary hand,
    /// and the decisive hand forced by three void ones, with its doubled bets and its cap.
    func testTheDrawTablesPaceIsWhatThePageSays() async throws {
        let rules = DrawTableRules.riverwoodWhiskey
        XCTAssertTrue(rules.progressiveAnte && rules.decisiveHands, "the page describes both")
        XCTAssertEqual(RulesFacts.drawPlayers, 4)

        // An ordinary hand: after the opening bet, three raises and no more.
        let ordinary = DrawTable(.raisesAllItCan)
        let first = try await raisesInTheFirstRound(of: whiskey(ordinary, seed: 21))
        XCTAssertEqual(first, RulesFacts.drawRaiseCap)

        // Void hands: nobody opens, the antes stay, the button stays, the ante grows.
        let table = DrawTable(.passes)
        let driver = whiskey(table, seed: 22)
        var antes: [Int] = [], carried: [Int] = [], buttons: [Int] = []
        for _ in 0..<RulesFacts.drawDecisiveAfterVoidHands {
            let outcome = try await driver.playHand()
            XCTAssertFalse(outcome.wasPlayed); XCTAssertFalse(outcome.wasDecisive)
            antes.append(outcome.ante); carried.append(outcome.carriedPot); buttons.append(outcome.buttonPosition)
        }
        XCTAssertEqual(antes[0], rules.ante)
        XCTAssertEqual(antes[1], Int((Double(rules.ante) * Double(100 + RulesFacts.drawAnteGrowthPercent) / 100).rounded()),
                       "the ante of the hand after a void one")
        XCTAssertEqual(carried, [antes[0] * 4, (antes[0] + antes[1]) * 4, (antes[0] + antes[1] + antes[2]) * 4],
                       "the progressive pot: every ante so far")
        XCTAssertEqual(Set(buttons).count, 1, "the button stays where it is")

        // The hand after them is decisive: bets doubled, five raises.
        table.mode = .raisesAllItCan
        let stream = await driver.events(as: .spectator)
        let listening = Task { () -> (bets: [Int], cap: Int, raises: Int) in
            var bets: [Int] = [], cap = 0, raises = 0
            for await event in stream {
                if case .handEnded = event.payload { break }
                if case let .decisiveHandStarted(small, big, maxRaises) = event.payload { bets = [small, big]; cap = maxRaises }
                if case let .playerActed(_, action, round) = event.payload, round == .first, case .raised = action { raises += 1 }
            }
            return (bets, cap, raises)
        }
        let decisive = try await driver.playHand()
        let heard = await listening.value
        XCTAssertTrue(decisive.wasDecisive && decisive.wasPlayed)
        XCTAssertEqual(heard.bets, [2 * rules.smallBet, 2 * rules.bigBet], "le puntate fisse raddoppiano")
        XCTAssertEqual(heard.cap, RulesFacts.drawDecisiveRaiseCap)
        XCTAssertEqual(heard.raises, RulesFacts.drawDecisiveRaiseCap)
        XCTAssertEqual(decisive.result.pots.reduce(0) { $0 + $1.amount } >= carried[2], true, "the progressive pot is in what was won")
        XCTAssertEqual(driver.currentAnte, rules.ante, "a played hand brings the ante back")
    }

    /// «Dopo un numero di mani giocate che cambia ogni volta, da 5 a 8.»
    func testADecisiveHandComesEveryFiveToEightPlayedHands() async throws {
        var gaps: Set<Int> = []
        for seed in [31, 32, 33] as [UInt64] {
            let driver = whiskey(DrawTable(.opensAndCalls), seed: seed)
            let outcomes = try await driver.run(maxHands: 40)
            XCTAssertTrue(outcomes.allSatisfy(\.wasPlayed))
            let decisive = outcomes.indices.filter { outcomes[$0].wasDecisive }
            XCTAssertGreaterThanOrEqual(decisive.count, 3)
            // Ordinary hands played before each decisive one.
            gaps.insert(decisive[0])
            for (earlier, later) in zip(decisive, decisive.dropFirst()) { gaps.insert(later - earlier - 1) }
        }
        XCTAssertTrue(gaps.allSatisfy(RulesFacts.drawDecisiveEvery.contains), "\(gaps.sorted()) outside \(RulesFacts.drawDecisiveEvery)")
        XCTAssertGreaterThan(gaps.count, 1, "it changes from one time to the next")
    }

    // MARK: - Seven-Card Stud

    func testAHandOfStudOpensAsThePageSays() throws {
        let rules = StudTableRules.clockTower
        XCTAssertEqual(RulesFacts.studPlayers, 3)
        XCTAssertLessThanOrEqual(rules.bringIn, rules.bet)
        // «Il più basso è fiori, poi quadri, cuori e picche.»
        XCTAssertEqual([Suit.clubs, .diamonds, .hearts, .spades].map(StudShowing.bringInSuitOrder), [0, 1, 2, 3])
        XCTAssertEqual(StudStreet.allCases.count, 5, "five streets, third to seventh")
        XCTAssertEqual(StudStreet.allCases.map(\.dealsUpCard), [true, true, true, true, false], "the last card is face down")

        for seed in 1...12 as ClosedRange<UInt64> {
            let hand = StudHand(seats: (0..<3).map { StudSeat(id: $0, stack: rules.buyIn) },
                                ante: rules.ante, bringIn: rules.bringIn, bet: rules.bet, seed: seed)
            XCTAssertTrue(hand.seats.allSatisfy { $0.holeCards.count == 2 && $0.upCards.count == 1 }, "two down and one up")
            // The lowest up card posts the bring-in; the ace is high, the suit breaks a tie.
            func height(_ card: Card) -> Int { card.rank.rawValue * 4 + StudShowing.bringInSuitOrder(card.suit) }
            let lowest = try XCTUnwrap(hand.seats.min { height($0.upCards[0]) < height($1.upCards[0]) })
            XCTAssertEqual(hand.seats.filter { $0.streetBet > 0 }.map(\.id), [lowest.id], "seed \(seed)")
            XCTAssertEqual(lowest.streetBet, rules.bringIn, "the bring-in is the table's amount, not the player's choice")
            // The next player speaks: calling the bring-in is enough, a raise completes to the minimum bet.
            let legal = try XCTUnwrap(hand.legalActions())
            XCTAssertEqual(legal.seatID, (lowest.id + 1) % 3)
            XCTAssertEqual(legal.callAmount, rules.bringIn)
            XCTAssertEqual(legal.minRaiseTo, rules.bet, "completing")
            // «Nel piatto contano anche gli ante»: the cap is the call plus the pot after it.
            let pot = 3 * rules.ante + rules.bringIn
            XCTAssertEqual(legal.maxRaiseTo, rules.bringIn + pot + rules.bringIn)
        }
    }

    /// «Parla per primo chi mostra la combinazione più alta nelle carte scoperte: contano
    /// carta alta, coppia, doppia coppia, tris e poker.» Four cards of a suit, or in a row,
    /// show nothing.
    func testWhatCountsAmongTheUpCards() {
        let pair = StudShowing.showingKey([c(.four, .spades), c(.four, .hearts), c(.nine, .clubs)])
        let aceHigh = StudShowing.showingKey([c(.ace, .spades), c(.king, .hearts), c(.nine, .clubs)])
        XCTAssertTrue(StudShowing.isGreater(pair, than: aceHigh))
        let fourToAFlush = StudShowing.showingKey([c(.ace, .hearts), c(.king, .hearts), c(.queen, .hearts), c(.jack, .hearts)])
        XCTAssertEqual(fourToAFlush.first, 0, "a flush or a straight in the making is a high card here")
        let categories = [[c(.two, .spades), c(.two, .hearts), c(.three, .clubs), c(.three, .spades)],     // two pair
                          [c(.two, .spades), c(.two, .hearts), c(.two, .clubs), c(.three, .spades)],       // three of a kind
                          [c(.two, .spades), c(.two, .hearts), c(.two, .clubs), c(.two, .diamonds)]]       // four of a kind
        XCTAssertEqual(categories.map { StudShowing.showingKey($0).first }, [2, 3, 4])
    }

    func testTheStudTableIsWhatThePageSays() {
        let rules = StudTableRules.clockTower
        XCTAssertEqual(rules.escalation.interval, 10)
        XCTAssertEqual(RulesFacts.growthPercent(rules.escalation), 50)
        // The House Prize: for whoever busts every opponent, and for nobody else (D-079).
        XCTAssertEqual(RulesFacts.studHousePrize, 1500)
        XCTAssertEqual(HousePrize.cashOut(heroChips: 9000, opponentChips: [0, 0], prize: rules.housePrize), 9000 + rules.housePrize)
        XCTAssertEqual(HousePrize.cashOut(heroChips: 8000, opponentChips: [0, 1000], prize: rules.housePrize), 8000,
                       "ahead, but with an opponent still in: no prize")
    }

    // MARK: - Leaving a poker table early

    /// The points the page quotes are the function's own (D-099).
    func testLeavingEarlyKeepsWhatThePageSays() {
        XCTAssertEqual(RulesFacts.leaveKeptPercent(hero: 2000, opponents: 1000), 100, "twice their fiches: all of it")
        XCTAssertLessThan(RulesFacts.leaveKeptPercent(hero: 1900, opponents: 1000), 100)
        XCTAssertEqual(RulesFacts.leaveKeptAhead, 90, "30 percent more")
        XCTAssertEqual(RulesFacts.leaveKeptLevel, 50)
        XCTAssertEqual(RulesFacts.leaveKeptBehind, 25, "half")
        XCTAssertEqual(RulesFacts.leaveKeptPercent(hero: 100, opponents: 1000), 25, "or less")
        XCTAssertEqual(RulesFacts.leaveKeptAfterAKnockout, 50)
        // «Fra un punto e l'altro la quota cambia in modo graduale.»
        let between = RulesFacts.leaveKeptPercent(hero: 1150, opponents: 1000)
        XCTAssertTrue(between > RulesFacts.leaveKeptLevel && between < RulesFacts.leaveKeptAhead)
    }

    // MARK: - Blackjack

    /// A round on the Riverwood's minimum wager, with the shoe dealing these cards first:
    /// player, dealer's up card, player, dealer's hole card, then the rest.
    private func round(_ cards: [Card]) -> BlackjackRound {
        let bet = RulesFacts.blackjackExampleBet
        return BlackjackRound(bet: bet, bankroll: 1000, shoe: Shoe(arranged: cards))
    }

    func testTheBlackjackPageStatesTheHouseRules() {
        let rules = BlackjackRules.standard
        XCTAssertEqual(BlackjackTableRules.riverwood.rules, rules)
        XCTAssertEqual(BlackjackTableRules.skypool.rules, rules, "the same rules at both tables: the page tells one set")
        XCTAssertTrue(rules.dealerStandsOnSoft17, "rules.blackjack.dealer.2")
        XCTAssertTrue(rules.dealerPeeks, "rules.blackjack.natural.4")
        XCTAssertTrue(rules.doubleAfterSplit, "rules.blackjack.moves.5")
        XCTAssertTrue(rules.oneCardToSplitAces && !rules.resplitAces, "rules.blackjack.moves.6")
        XCTAssertTrue(rules.surrenderAllowed, "rules.blackjack.moves.7")
        XCTAssertEqual([rules.deckCount, RulesFacts.blackjackReshufflePercent], [6, 75])
        XCTAssertEqual([rules.naturalPayoutNumerator, rules.naturalPayoutDenominator], [3, 2])
        XCTAssertEqual([rules.maxSplits, RulesFacts.blackjackMaxHands], [3, 4])
        // «Le puntate sono multipli della minima», and the minimum is even: three to two and
        // half back come out in whole fiches.
        for table in [BlackjackTableRules.riverwood, .skypool] { XCTAssertEqual(table.minimumBet % 2, 0) }
    }

    func testCardValuesAreWhatThePageSays() {
        XCTAssertEqual([Rank.two, .nine, .ten, .jack, .queen, .king].map(BlackjackValue.points), [2, 9, 10, 10, 10, 10])
        let soft = BlackjackValue.total([c(.ace, .spades), c(.six, .hearts)])
        XCTAssertTrue(soft.total == 17 && soft.isSoft, "the ace is worth 11 while the total stays within 21")
        let hard = BlackjackValue.total([c(.ace, .spades), c(.six, .hearts), c(.nine, .clubs)])
        XCTAssertTrue(hard.total == 16 && !hard.isSoft, "otherwise 1")
        XCTAssertTrue(BlackjackValue.canSplit([c(.king, .spades), c(.ten, .hearts)]), "a king and a ten: the same value")
        XCTAssertFalse(BlackjackValue.canSplit([c(.nine, .spades), c(.ten, .hearts)]))
    }

    func testANaturalPaysThreeToTwoAndTiesADealersNatural() {
        let bet = RulesFacts.blackjackExampleBet
        let natural = round([c(.ace, .spades), c(.nine, .hearts), c(.king, .spades), c(.seven, .hearts)])
        XCTAssertTrue(natural.isComplete, "nothing to press")
        XCTAssertEqual(natural.result?.hands.first?.outcome, .natural)
        XCTAssertEqual(natural.result?.net, RulesFacts.blackjackExampleNaturalWin)
        XCTAssertEqual(RulesFacts.blackjackExampleNaturalWin * 2, bet * 3, "exactly three to two")

        let both = round([c(.ace, .spades), c(.ace, .hearts), c(.king, .spades), c(.king, .hearts)])
        XCTAssertEqual(both.result?.hands.first?.outcome, .push)
        XCTAssertEqual(both.result?.net, 0)

        // The dealer shows a ten and has the ace under it: the round ends before the player moves.
        let peeked = round([c(.ten, .spades), c(.king, .hearts), c(.six, .spades), c(.ace, .hearts)])
        XCTAssertTrue(peeked.isComplete)
        XCTAssertEqual(peeked.result?.net, -bet)
    }

    func testTheDealerDrawsToSixteenAndStandsOnEverySeventeen() throws {
        func dealer(_ up: Card, _ hole: Card, then next: Card) throws -> BlackjackRoundResult {
            var played = round([c(.ten, .spades), up, c(.nine, .spades), hole, next])
            try played.apply(.stand)
            return try XCTUnwrap(played.result)
        }
        XCTAssertEqual(try dealer(c(.ten, .hearts), c(.seven, .hearts), then: c(.two, .clubs)).dealerCards.count, 2, "hard 17 stands")
        XCTAssertEqual(try dealer(c(.ace, .hearts), c(.six, .hearts), then: c(.two, .clubs)).dealerCards.count, 2, "soft 17 stands")
        let sixteen = try dealer(c(.ten, .hearts), c(.six, .hearts), then: c(.five, .clubs))
        XCTAssertEqual(sixteen.dealerCards.count, 3, "16 draws")
        XCTAssertEqual(sixteen.dealerTotal, 21)
        let bust = try dealer(c(.ten, .hearts), c(.six, .hearts), then: c(.king, .clubs))
        XCTAssertTrue(bust.dealerBusted)
        XCTAssertEqual(bust.hands.first?.outcome, .win, "the dealer busts: the hand still in play wins")
        XCTAssertEqual(bust.net, RulesFacts.blackjackExampleBet, "even money")
    }

    func testTheMovesAreWhatThePageSays() throws {
        let bet = RulesFacts.blackjackExampleBet
        // 21 stops the hand by itself; a bust loses at once and the dealer does not draw.
        var twentyOne = round([c(.five, .spades), c(.nine, .hearts), c(.six, .spades), c(.eight, .hearts), c(.ten, .clubs)])
        try twentyOne.apply(.hit)
        XCTAssertTrue(twentyOne.isComplete)
        var bust = round([c(.ten, .spades), c(.nine, .hearts), c(.six, .spades), c(.seven, .hearts), c(.king, .clubs)])
        try bust.apply(.hit)
        XCTAssertEqual(bust.result?.hands.first?.outcome, .bust)
        XCTAssertEqual(bust.result?.dealerPlayed, false)

        // Surrender: only as the first move, half the bet back.
        var surrendered = round([c(.ten, .spades), c(.nine, .hearts), c(.six, .spades), c(.seven, .hearts)])
        XCTAssertEqual(surrendered.legalActions()?.canSurrender, true)
        try surrendered.apply(.surrender)
        XCTAssertEqual(surrendered.result?.net, -bet / 2)
        var late = round([c(.five, .spades), c(.nine, .hearts), c(.six, .spades), c(.seven, .hearts), c(.two, .clubs)])
        try late.apply(.hit)
        XCTAssertEqual(late.legalActions()?.canSurrender, false, "not after a card")
        XCTAssertEqual(late.legalActions()?.canDouble, false, "Double is for the first two cards")

        // Double: any total, one card, the hand is over.
        var doubled = round([c(.ten, .spades), c(.nine, .hearts), c(.eight, .spades), c(.seven, .hearts), c(.two, .clubs), c(.five, .clubs)])
        XCTAssertEqual(doubled.legalActions()?.canDouble, true, "on eighteen too")
        try doubled.apply(.double)
        XCTAssertTrue(doubled.isComplete)
        XCTAssertEqual(doubled.result?.hands.first?.bet, 2 * bet)

        // Split aces: one card each, done; a 21 made that way is not a blackjack.
        var aces = round([c(.ace, .spades), c(.nine, .hearts), c(.ace, .diamonds), c(.eight, .hearts), c(.king, .clubs), c(.queen, .clubs)])
        try aces.apply(.split)
        XCTAssertTrue(aces.isComplete, "nothing more can be asked on split aces")
        XCTAssertEqual(aces.result?.hands.map(\.outcome), [.win, .win], "two 21s that pay even money")
        XCTAssertEqual(aces.result?.net, 2 * bet)

        // After a Split, Double is allowed; and a hand can be split again.
        var eights = round([c(.eight, .spades), c(.nine, .hearts), c(.eight, .diamonds), c(.seven, .hearts), c(.eight, .clubs), c(.three, .clubs)])
        try eights.apply(.split)
        XCTAssertEqual(eights.legalActions()?.canSplit, true, "eight and eight again")
        XCTAssertEqual(eights.legalActions()?.canDouble, true)
    }

    // MARK: - Roulette

    func testEveryBetTheFeltOffersIsOnThePageWithItsOwnOdds() throws {
        UIStrings.override = try RulesStrings.table("it")
        defer { UIStrings.override = nil }
        let families = RulesCatalog.rouletteFamilies
        let described = families.flatMap(\.kinds)
        XCTAssertEqual(Set(described).count, described.count, "a kind of bet is described twice")
        XCTAssertEqual(Set(described), Set(RouletteBoard.allBets.map(\.kind)), "the felt and the page do not offer the same bets")
        for family in families {
            // One line for the family: every bet in it covers as many numbers and pays the same.
            let bets = RouletteBoard.allBets.filter { family.kinds.contains($0.kind) }
            XCTAssertEqual(Set(bets.map(\.oddsToOne)).count, 1, family.key)
            XCTAssertEqual(Set(bets.map(\.covered.count)).count, 1, family.key)
            let line = RulesText.rendering(of: .payout(key: family.key, kinds: family.kinds)).body
            XCTAssertTrue(line.hasSuffix("Paga \(bets[0].oddsToOne) a 1."), line)
            XCTAssertTrue(line.contains("\(bets[0].covered.count) "), line)
        }
        // The page lists them as the felt does: the bets placed most often first.
        let ranks = families.compactMap { RulesFacts.rouletteBet($0.kinds[0])?.frequencyRank }
        XCTAssertEqual(ranks, ranks.sorted())
        // The odds themselves, once, so that a change of the table is noticed here too.
        XCTAssertEqual(families.compactMap { RulesFacts.rouletteBet($0.kinds[0])?.oddsToOne }, [1, 1, 1, 2, 2, 17, 11, 8, 5, 35])
        XCTAssertEqual([RulesFacts.roulettePockets, RulesFacts.rouletteReds, RulesFacts.rouletteBlacks], [37, 18, 18])
    }

    /// «Quando esce lo zero, le puntate su rosso, nero, pari, dispari, manque e passe … tornano
    /// indietro per intero. Dozzine e colonne invece perdono.» And the only bets on the zero
    /// are the straight-up and the three splits.
    func testTheZeroDoesWhatThePageSays() {
        let slip = Dictionary(uniqueKeysWithValues: RouletteBoard.allBets.map { ($0, 10) })
        let zero = RouletteResolver.resolve(bets: slip, pocket: 0)
        for result in zero.results {
            switch result.bet.kind {
            case .red, .black, .even, .odd, .low, .high:
                XCTAssertEqual(result.outcome, .refundedOnZero)
                XCTAssertEqual(result.returned, 10, "in full")
            case .dozen, .column, .street, .corner, .sixLine:
                XCTAssertEqual(result.outcome, .lost, "\(result.bet.kind) \(result.bet.covered)")
            case .straight, .split:
                XCTAssertEqual(result.didWin, result.bet.covered.contains(0))
            }
        }
        XCTAssertEqual(zero.winningResults.map(\.bet.covered).sorted { $0.lexicographicallyPrecedes($1) },
                       [[0], [0, 1], [0, 2], [0, 3]], "the straight-up and the splits with 1, 2 and 3")
        // «Lo zero … non sta in nessuna metà, dozzina o colonna.»
        XCTAssertTrue(RouletteBoard.allBets.filter { $0.kind != .straight && $0.kind != .split }.allSatisfy { !$0.covered.contains(0) })
    }

    func testABetIsAMultipleOfTheMinimumUpToTheMaximum() {
        let rules = RouletteTableRules.riverwood
        var slip = RouletteBetSlip(minimumBet: rules.minimumBet, maximumBet: rules.maximumBet)
        slip.place(.red)
        XCTAssertEqual(slip.amount(on: .red), rules.minimumBet)
        for _ in 0..<200 { slip.increase(.red) }
        XCTAssertEqual(slip.amount(on: .red), rules.maximumBet, "the maximum holds for each single bet")
        slip.setAmount(rules.minimumBet * 3 + 1, on: .black)
        XCTAssertEqual(slip.amount(on: .black), rules.minimumBet * 3)
        let example = RulesFacts.rouletteExample
        XCTAssertEqual(RouletteResolver.resolve(bets: [.dozen(1): example.stake], pocket: 5).totalReturned,
                       example.stake + example.wins, "«Paga 2 a 1»: the winnings, and the bet back")
    }

    /// «Una puntata che farebbe superare quel totale non viene messa sul tappeto, e il tavolo
    /// lo dice subito.» Proved on the TABLE, where the rule lives (D-163): the felt of a table
    /// with a hundred chips, and bets added until one would not fit.
    @MainActor
    func testABetBeyondThePlayersFichesIsNotPlacedOnTheFelt() {
        let name = "RulesFactsTests.\(UUID().uuidString)"
        let store = UserDefaults(suiteName: name)!
        store.removePersistentDomain(forName: name)
        let table = RouletteTableViewModel(seed: 4, mode: AppVoiceOverMode(store: store),
                                           rules: RouletteTableRules(minimumBet: 10, maximumBet: 500, buyIn: 100),
                                           returnLabel: "back")
        for _ in 0..<9 { table.increase(.red) }                  // 90 on red
        table.placeMinimum(.straight(7))                          // 100: all the player has
        XCTAssertEqual(table.slip.totalStaked, 100)
        table.placeMinimum(.black); table.increase(.red); table.tapCell(.straight(7))
        XCTAssertEqual(table.slip.totalStaked, 100, "nothing more goes on the felt")
        XCTAssertFalse(table.slip.contains(.black), "the bet that would not fit is not placed at all")
        XCTAssertEqual(table.slip.amount(on: .red), 90)
    }

    // MARK: - Machiavelli

    func testTheMachiavelliPageStatesTheEnginesNumbers() {
        XCTAssertEqual([MachiavelliConstants.deckCount, MachiavelliConstants.totalCards], [2, 104])
        XCTAssertEqual(RulesFacts.machiavelliHandSize, 13)
        XCTAssertEqual(MachiavelliConstants.minMeldSize, 3)
        XCTAssertEqual([RulesFacts.machiavelliAcePoints, RulesFacts.machiavelliFacePoints, RulesFacts.machiavelliPipPoints,
                        MachiavelliScoring.outBonus], [10, 5, 1, 20])
        // A face card is a jack, a queen or a king; every other card but the ace is worth one.
        XCTAssertEqual(Set([Rank.jack, .queen, .king].map { MachiavelliScoring.cardValue(c($0, .hearts)) }), [5])
        XCTAssertEqual(Set((2...10).compactMap(Rank.init(rawValue:)).map { MachiavelliScoring.cardValue(c($0, .hearts)) }), [1])
        // The score: what was laid down, minus what is left in hand, plus the bonus for going out.
        let laid = [c(.ace, .spades), c(.king, .spades), c(.queen, .spades)], left = [c(.seven, .hearts), c(.jack, .clubs)]
        XCTAssertEqual(MachiavelliScoring.score(.init(playerID: 0, placed: laid, remaining: left, wentOut: false)), 20 - 6)
        XCTAssertEqual(MachiavelliScoring.score(.init(playerID: 0, placed: laid, remaining: [], wentOut: true)), 20 + 20)
    }

    func testTheCombinationsAreTheEnginesOwn() {
        // «Tris o poker: tre o quattro carte dello stesso valore, tutte di semi diversi.»
        XCTAssertEqual(MachiavelliRules.classify([c(.seven, .spades), c(.seven, .hearts), c(.seven, .diamonds)]), .group)
        XCTAssertNil(MachiavelliRules.classify([c(.seven, .spades), c(.seven, .spades), c(.seven, .hearts)]), "two identical cards")
        XCTAssertNil(MachiavelliRules.classify([c(.seven, .spades), c(.seven, .hearts)]), "two cards are no combination")
        // «Scala: tre o più carte in fila dello stesso seme, lunga quanto si vuole.»
        let long = (2...14).compactMap(Rank.init(rawValue:)).map { c($0, .hearts) }
        XCTAssertEqual(MachiavelliRules.classify(long), .run)
        XCTAssertNil(MachiavelliRules.classify([c(.five, .hearts), c(.six, .hearts), c(.seven, .spades)]), "of one suit")
        // «L'asso sta dopo il re oppure prima del due. Non fa da ponte.»
        XCTAssertEqual(MachiavelliRules.classify([c(.queen, .spades), c(.king, .spades), c(.ace, .spades)]), .run)
        XCTAssertEqual(MachiavelliRules.classify([c(.ace, .spades), c(.two, .spades), c(.three, .spades)]), .run)
        XCTAssertNil(MachiavelliRules.classify([c(.king, .spades), c(.ace, .spades), c(.two, .spades)]))
    }

    func testATurnClosesAsThePageSays() throws {
        let onTheTable = try XCTUnwrap(Meld([c(.five, .hearts), c(.six, .hearts), c(.seven, .hearts)]))
        let hand = [c(.eight, .hearts), c(.nine, .clubs), c(.four, .spades)]
        var turn = MachiavelliTurnContext(playerID: 0, hand: hand, table: [onTheTable])
        // Nothing laid down yet: the turn closes with a draw, not with a pass.
        XCTAssertTrue(turn.mustDraw); XCTAssertFalse(turn.canPass)
        // «Le carte del tavolo restano sul tavolo … non si prendono in mano.»
        XCTAssertEqual(turn.evaluate([[c(.six, .hearts), c(.seven, .hearts), c(.eight, .hearts)]]).rejection, .removedTableCard)
        // «Attaccare»: a card from the hand joins a combination that is already there.
        try turn.apply([onTheTable.cards + [c(.eight, .hearts)]])
        XCTAssertTrue(turn.canPass); XCTAssertFalse(turn.mustDraw, "after laying a card down, no draw")
        // «Una carta appena calata si può riprendere»: the turn is judged from where it began.
        try turn.apply([onTheTable.cards])
        XCTAssertEqual(turn.hand.count, hand.count)
        XCTAssertTrue(turn.mustDraw)
    }

    func testTheBuyInComesBackAsThePageSays() {
        let buyIn = MachiavelliTableRules.clockTower.buyIn
        XCTAssertEqual(MachiavelliRefund.cashOut(won: true, score: -40, buyIn: buyIn), buyIn, "the winner: all of it")
        XCTAssertEqual([MachiavelliRefund.scoreFloor, MachiavelliRefund.scoreCeiling, RulesFacts.machiavelliRefundPercent], [20, 90, 20])
        XCTAssertEqual(MachiavelliRefund.refund(score: MachiavelliRefund.scoreFloor, buyIn: buyIn), 0, "nothing up to the floor")
        XCTAssertEqual(MachiavelliRefund.refund(score: MachiavelliRefund.scoreCeiling, buyIn: buyIn) * 100,
                       buyIn * RulesFacts.machiavelliRefundPercent)
        XCTAssertEqual(MachiavelliRefund.refund(score: 500, buyIn: buyIn) * 100, buyIn * RulesFacts.machiavelliRefundPercent, "and no more")
        let middle = MachiavelliRefund.refund(score: 55, buyIn: buyIn)
        XCTAssertTrue(middle > 0 && middle * 100 < buyIn * RulesFacts.machiavelliRefundPercent, "more and more in between")
    }

    /// «Il primo turno è sempre del giocatore … Se il tallone è finito e per un giro intero
    /// nessuno cala niente, la partita finisce lo stesso. Vince chi ha meno carte; a parità,
    /// chi viene prima nell'ordine di gioco.» Two players who only ever draw.
    func testAGameNobodyClosesEndsWhenTheStockIsGone() async throws {
        struct OnlyDraws: MachiavelliTurnProvider {
            func provideTurn(for context: MachiavelliBotContext) async -> MachiavelliTurnPlan { .drawing(keeping: context.table) }
        }
        let driver = MachiavelliSessionDriver(capacity: 2,
                                              seats: (0..<2).map { MachiavelliSeatAssignment(position: $0, playerID: $0, provider: OnlyDraws()) },
                                              seed: 6)
        let stream = await driver.events(as: .spectator)
        let listening = Task { () -> Int? in
            for await event in stream {
                if case let .handBegan(_, _, first, _) = event.payload { return first }
            }
            return nil
        }
        let outcome = try await driver.playMatch()
        await driver.endSession()
        let first = await listening.value
        XCTAssertEqual(first, 0, "the seat the app gives the player: position 0")
        XCTAssertEqual(driver.stockCount, 0)
        XCTAssertEqual(driver.handCount(of: 0), driver.handCount(of: 1), "they drew the same number of cards")
        XCTAssertEqual(outcome.winnerID, 0, "level: the first in the order of play")
    }
}
