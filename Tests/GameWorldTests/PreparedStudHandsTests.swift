// PreparedStudHandsTests.swift
// =====================================================================
// The two prepared hands of the Seven-Card Stud tutorial, played through their driver
// (D-142) — the Stud half of `PreparedHandsTests`.
//
// The custode is recorded: he says "three kings" and "the ceiling is three hundred"
// whatever the table does. So each hand is played here with its prepared deck, its scripted
// opponents and the moves the script asks of the player, and held to what the fact sheet
// declares (docs/reports/2026-12-skypool-clocktower/stud-fatti.md): the cards, who pays the
// bring-in, who speaks first on every street and for how much, what the player may do at
// each of their turns, the pot, the outcome, the fiches. If a rule of the engine changes,
// this fails before anyone hears the custode say something false.

import XCTest
@testable import GameWorld
@testable import GameEngine

/// The player, played by the script: Sendable, as the human provider is. It also keeps what
/// it was offered at every turn — the figures the buttons and the raise box will show.
private actor ScriptedStudHero: StudActionProvider {

    /// What the engine offered the player at one turn.
    struct Offer: Equatable, Sendable {
        let street: StudStreet
        let pot: Int
        let toCall: Int
        let canCheck: Bool
        /// The window of the raise box: a bet when nobody has bet, a raise otherwise.
        let opens: Bool
        let minTo: Int
        let maxTo: Int
        let stack: Int
    }

    private var actions: [StudAction]
    private(set) var offers: [Offer] = []
    private(set) var askedBeyondTheScript = 0

    init(_ actions: [StudAction]) { self.actions = actions }

    func provideAction(for context: StudBotContext) async -> StudAction {
        let legal = context.legal
        offers.append(Offer(street: context.street, pot: context.potSize, toCall: context.toCall,
                            canCheck: legal.canCheck, opens: legal.canBet,
                            minTo: legal.canBet ? legal.minBetTo : legal.minRaiseTo,
                            maxTo: legal.canBet ? legal.maxBetTo : legal.maxRaiseTo,
                            stack: context.heroStack))
        guard !actions.isEmpty else { askedBeyondTheScript += 1; return .fold }
        return actions.removeFirst()
    }

    var isSpent: Bool { actions.isEmpty }
}

final class PreparedStudHandsTests: XCTestCase {

    private typealias Offer = ScriptedStudHero.Offer

    private func cards(_ text: String) -> [Card] { RiverwoodTutorialHands.cards(text) }

    private func seats(_ stacks: [Int] = [3000, 3000, 3000]) -> [StudSeat] {
        stacks.enumerated().map { StudSeat(id: $0.offset, stack: $0.element) }
    }

    // MARK: - The engine takes a deck

    func testASeededStudHandIsStillTheSameHand() throws {
        // The seeded initializer now goes through the one that takes a deck: same seed, same
        // hand — dealt alike, and played alike to the last card.
        for seed: UInt64 in [1, 77, 2026, 9_000_000_001] {
            var a = StudHand(seats: seats(), ante: 25, bringIn: 25, bet: 50, seed: seed)
            var deck = Deck(); deck.shuffle(seed: seed)
            var b = StudHand(seats: seats(), ante: 25, bringIn: 25, bet: 50, deck: deck)
            XCTAssertEqual(a.seats, b.seats, "seed \(seed): third street")
            XCTAssertEqual(a.actingSeatID, b.actingSeatID, "seed \(seed): the bring-in and who speaks after it")
            while let legal = a.legalActions() {
                let move: StudAction = legal.canCheck ? .check : .call
                try a.apply(move)
                try b.apply(move)
                XCTAssertEqual(a.seats, b.seats, "seed \(seed): \(a.street)")
            }
            XCTAssertTrue(b.isComplete)
            XCTAssertEqual(a.result?.shownHands, b.result?.shownHands, "seed \(seed): the seven cards of each")
            XCTAssertEqual(a.result?.finalStacks, b.result?.finalStacks, "seed \(seed): the fiches")
        }
    }

    func testAPreparedStudDeckIsDealtFromTheFirstSeatDownDownUp() {
        // Third street as the engine deals it: the cards nobody is shown are checked here.
        let table = ClockTowerTutorialHands.stud

        let first = StudHand(seats: seats(), ante: table.ante, bringIn: table.bringIn, bet: table.bet,
                             deck: table.deck(forHand: 0))
        XCTAssertEqual(first.seats.map(\.holeCards), [cards("K♣ K♥"), cards("Q♦ J♠"), cards("Q♠ 10♦")])
        XCTAssertEqual(first.seats.map(\.upCards), [cards("9♦"), cards("5♣"), cards("A♥")])
        XCTAssertEqual(first.seats.map(\.streetBet), [0, 25, 0], "The lowest card, the Studente's five, pays the bring-in.")
        XCTAssertEqual(first.actingSeatID, 2, "The seat after the bring-in speaks first: the Professore.")

        let second = StudHand(seats: seats(), ante: table.ante, bringIn: table.bringIn, bet: table.bet,
                              deck: table.deck(forHand: 1))
        XCTAssertEqual(second.seats.map(\.holeCards), [cards("6♣ 6♦"), cards("10♣ 10♥"), cards("K♥ 9♣")])
        XCTAssertEqual(second.seats.map(\.upCards), [cards("J♠"), cards("4♦"), cards("A♠")])
        XCTAssertEqual(second.seats.map(\.streetBet), [0, 25, 0], "The lowest card, the Studente's four, pays the bring-in.")
        XCTAssertEqual(second.actingSeatID, 2)
    }

    func testTheTutorialPlaysAtTheStakesOfTheRealTable() {
        // The lesson names the figures of the table the player will sit at afterwards.
        let table = ClockTowerTutorialHands.stud
        let real = StudTableRules.clockTower
        XCTAssertEqual([table.ante, table.bringIn, table.bet, table.chips],
                       [real.ante, real.bringIn, real.bet, real.buyIn])
        XCTAssertEqual(table.hands.count, 2)
    }

    func testAScriptedStudOpponentChecksIfItCanAndFoldsOtherwiseWhenItsListIsOver() async throws {
        let silent = ScriptedStudActionProvider([])
        var hand = StudHand(seats: seats(), ante: 25, bringIn: 25, bet: 50,
                            deck: ClockTowerTutorialHands.stud.deck(forHand: 0))
        // Facing the bring-in there is nothing to check.
        var context = try XCTUnwrap(StudBotContext(actingIn: hand))
        XCTAssertFalse(context.legal.canCheck)
        var answer = await silent.provideAction(for: context)
        XCTAssertEqual(answer, .fold)
        // The seat that paid the bring-in, once everyone has called it, may check.
        try hand.apply(.call)
        try hand.apply(.call)
        context = try XCTUnwrap(StudBotContext(actingIn: hand))
        XCTAssertEqual(context.heroSeatID, 1)
        XCTAssertTrue(context.legal.canCheck)
        answer = await silent.provideAction(for: context)
        XCTAssertEqual(answer, .check)
    }

    // MARK: - The two hands

    func testTheStudHandsPlayAsTheScriptSays() async throws {
        let table = ClockTowerTutorialHands.stud
        let hero = ScriptedStudHero(table.hands.flatMap(\.hero))
        let driver = table.makeDriver(hero: hero)
        let stream = await driver.events(as: .player(0))
        let listening = Task { () -> [StudEventPayload] in
            var seen: [StudEventPayload] = []
            for await event in stream { seen.append(event.payload) }
            return seen
        }

        // Hand 1: call 25, check, raise to 120, check, check — three kings against two pair.
        let first = try await driver.playHand(deck: table.deck(forHand: 0))
        XCTAssertEqual([first.ante, first.bringIn, first.bet, first.escalationLevel], [25, 25, 50, 0])
        XCTAssertTrue(first.result.wentToShowdown)
        XCTAssertEqual(Set(first.result.shownHands.keys), [0, 1], "The Professore folded on fifth street.")
        XCTAssertEqual(first.result.shownHands[0], cards("K♣ K♥ 2♦  9♦ 4♠ K♠ 7♣"), "Down cards, then up cards.")
        XCTAssertEqual(first.result.shownHands[1], cards("Q♦ J♠ 3♣  5♣ 8♥ 5♦ 8♠"))
        XCTAssertEqual(first.result.bestHands[0]?.category, .threeOfAKind)
        XCTAssertEqual(first.result.bestHands[0]?.cards.map(\.rank), [.king, .king, .king, .nine, .seven])
        XCTAssertEqual(first.result.bestHands[1]?.category, .twoPair)
        XCTAssertEqual(first.result.bestHands[1]?.cards.map(\.rank), [.eight, .eight, .five, .five, .queen])
        XCTAssertEqual(first.result.pots.map(\.amount).reduce(0, +), 390)
        XCTAssertEqual(first.result.payouts, [0: 390])
        XCTAssertEqual(first.chipsByPlayer, [0: 3220, 1: 2830, 2: 2950])
        XCTAssertTrue(first.bustedThisHand.isEmpty)

        // Hand 2: call 25, then fold two sixes to the Professore's two aces and his bet of 100.
        let second = try await driver.playHand(deck: table.deck(forHand: 1))
        XCTAssertEqual([second.ante, second.bringIn, second.bet, second.escalationLevel], [25, 25, 50, 0])
        XCTAssertTrue(second.result.wentToShowdown)
        XCTAssertEqual(Set(second.result.shownHands.keys), [1, 2], "The player is out: the others show.")
        XCTAssertEqual(second.result.shownHands[1], cards("10♣ 10♥ 9♥  4♦ Q♣ 8♦ 3♠"))
        XCTAssertEqual(second.result.shownHands[2], cards("K♥ 9♣ 2♥  A♠ A♦ 7♠ 4♣"))
        XCTAssertEqual(second.result.bestHands[1]?.category, .pair)
        XCTAssertEqual(second.result.bestHands[1]?.cards.map(\.rank), [.ten, .ten, .queen, .nine, .eight])
        XCTAssertEqual(second.result.bestHands[2]?.category, .pair)
        XCTAssertEqual(second.result.bestHands[2]?.cards.map(\.rank), [.ace, .ace, .king, .nine, .seven])
        XCTAssertEqual(second.result.pots.map(\.amount).reduce(0, +), 350)
        XCTAssertEqual(second.result.payouts, [2: 350])
        XCTAssertEqual(second.chipsByPlayer, [0: 3170, 1: 2680, 2: 3150])

        await driver.endSession()
        let events = await listening.value
        let spent = await hero.isSpent
        let beyond = await hero.askedBeyondTheScript
        XCTAssertTrue(spent, "The player was asked every move the script has.")
        XCTAssertEqual(beyond, 0, "And not once more.")

        // What each hand opens with: the stakes, and the fiches everyone sits down with.
        let begins = events.compactMap { payload -> [Int]? in
            if case let .handBegan(_, ante, bringIn, bet, seats) = payload {
                return [ante, bringIn, bet] + seats.sorted { $0.seatID < $1.seatID }.map(\.chips)
            }
            return nil
        }
        XCTAssertEqual(begins, [[25, 25, 50, 3000, 3000, 3000], [25, 25, 50, 3220, 2830, 2950]])

        // Everyone antes, every hand.
        let antes = events.compactMap { payload -> String? in
            if case let .antePosted(seat, amount, allIn) = payload { return "\(seat) antes \(amount)\(allIn ? " all-in" : "")" }
            return nil
        }
        XCTAssertEqual(antes, ["0 antes 25", "1 antes 25", "2 antes 25", "0 antes 25", "1 antes 25", "2 antes 25"])

        // The player's own down cards, as they arrive: two on third street, one on seventh.
        let downs = events.compactMap { payload -> [Card]? in
            if case let .privateDownCards(0, cards) = payload { return cards }
            return nil
        }
        XCTAssertEqual(downs, [cards("K♣ K♥"), cards("2♦"), cards("6♣ 6♦")])
        let othersDowns = events.filter { payload in
            if case let .privateDownCards(seat, _) = payload { return seat != 0 }
            return false
        }
        XCTAssertTrue(othersDowns.isEmpty, "Nobody else's down cards reach the player.")

        // The table as it is told: the bring-in, every street with its up cards in the order
        // they are dealt, every action in the order it is taken, the showdown and the pot.
        let told = events.compactMap { payload -> String? in
            switch payload {
            case let .handBegan(number, _, _, _, _): return "hand \(number + 1)"
            case let .upCardDealt(seat, card, street): return "\(street.rawValue): \(seat) shows \(card)"
            case let .bringInPosted(seat, amount, _): return "\(seat) brings in \(amount)"
            case let .streetBegan(street): return "street \(street.rawValue)"
            case .communityCardDealt: return "community card"
            case let .playerActed(seat, action):
                switch action {
                case .folded: return "\(seat) folds"
                case .checked: return "\(seat) checks"
                case let .called(amount, _): return "\(seat) calls \(amount)"
                case let .bet(to, amount, _): return "\(seat) bets to \(to) (\(amount))"
                case let .raised(to, amount, _): return "\(seat) raises to \(to) (\(amount))"
                }
            case let .handShown(seat, _, category, _): return "\(seat) shows down \(category)"
            case let .potAwarded(index, amount, winners): return "pot \(index): \(amount) to \(winners)"
            case let .handEnded(_, showdown, payouts, _):
                return "ended\(showdown ? " at showdown" : ""): \(payouts.sorted { $0.key < $1.key }.map { "\($0.key) +\($0.value)" })"
            case .playerBusted: return "bust"
            default: return nil
            }
        }
        XCTAssertEqual(told, [
            "hand 1",
            "3: 0 shows 9♦", "3: 1 shows 5♣", "3: 2 shows A♥",
            "1 brings in 25",
            "2 calls 25", "0 calls 25", "1 checks",
            "street 4", "4: 0 shows 4♠", "4: 1 shows 8♥", "4: 2 shows J♣",
            "2 checks", "0 checks", "1 checks",                         // the ace speaks first
            "street 5", "5: 0 shows K♠", "5: 1 shows 5♦", "5: 2 shows 6♥",
            "1 bets to 50 (50)", "2 folds", "0 raises to 120 (120)", "1 calls 70",   // the pair of fives speaks first
            "street 6", "6: 0 shows 7♣", "6: 1 shows 8♠",
            "1 checks", "0 checks",                                     // two pair showing speak first
            "street 7",
            "1 checks", "0 checks",
            "0 shows down Three of a Kind", "1 shows down Two Pair",
            "pot 0: 150 to [0]", "pot 1: 240 to [0]",
            "ended at showdown: [\"0 +390\"]",

            "hand 2",
            "3: 0 shows J♠", "3: 1 shows 4♦", "3: 2 shows A♠",
            "1 brings in 25",
            "2 calls 25", "0 calls 25", "1 checks",
            "street 4", "4: 0 shows 3♥", "4: 1 shows Q♣", "4: 2 shows A♦",
            "2 bets to 100 (100)", "0 folds", "1 calls 100",            // the two aces speak first
            "street 5", "5: 1 shows 8♦", "5: 2 shows 7♠",
            "2 checks", "1 checks",
            "street 6", "6: 1 shows 3♠", "6: 2 shows 4♣",
            "2 checks", "1 checks",
            "street 7",
            "2 checks", "1 checks",
            "1 shows down Pair", "2 shows down Pair",
            "pot 0: 150 to [2]", "pot 1: 200 to [2]",
            "ended at showdown: [\"2 +350\"]",
        ])

        // Each opponent did exactly what is written for it in each hand: nothing was left
        // over to spill into the next one, and nothing was made up.
        for (index, range) in handRanges(in: events).enumerated() {
            for seat in 1...2 {
                let acted = events[range].filter { payload in
                    if case let .playerActed(who, _) = payload { return who == seat }
                    return false
                }.count
                XCTAssertEqual(acted, table.hands[index].opponents[seat]?.count,
                               "hand \(index + 1), seat \(seat)")
            }
        }

        // What the player was offered at each of their turns: the pot, what it costs to stay,
        // and the window the raise box opens on.
        let offers = await hero.offers
        XCTAssertEqual(offers, [
            // hand 1
            Offer(street: .third, pot: 125, toCall: 25, canCheck: false, opens: false, minTo: 50, maxTo: 175, stack: 2975),
            Offer(street: .fourth, pot: 150, toCall: 0, canCheck: true, opens: true, minTo: 50, maxTo: 150, stack: 2950),
            Offer(street: .fifth, pot: 200, toCall: 50, canCheck: false, opens: false, minTo: 100, maxTo: 300, stack: 2950),
            Offer(street: .sixth, pot: 390, toCall: 0, canCheck: true, opens: true, minTo: 50, maxTo: 390, stack: 2830),
            Offer(street: .seventh, pot: 390, toCall: 0, canCheck: true, opens: true, minTo: 50, maxTo: 390, stack: 2830),
            // hand 2
            Offer(street: .third, pot: 125, toCall: 25, canCheck: false, opens: false, minTo: 50, maxTo: 175, stack: 3195),
            Offer(street: .fourth, pot: 250, toCall: 100, canCheck: false, opens: false, minTo: 200, maxTo: 450, stack: 3170),
        ])
    }

    func testTheRaiseOfTheFirstStudHandIsUnderThePotLimitCeiling() throws {
        // Fifth street of the first hand, straight from the engine: the Studente has bet 50
        // and the Professore has folded. The script's 120 is a legal raise, above the
        // minimum and under the ceiling — the driver would otherwise bend it to fit.
        let table = ClockTowerTutorialHands.stud
        var hand = StudHand(seats: seats(), ante: table.ante, bringIn: table.bringIn, bet: table.bet,
                            deck: table.deck(forHand: 0))
        for move: StudAction in [.call, .call, .check,          // third: Professore, player, Studente
                                 .check, .check, .check,        // fourth
                                 .bet(50), .fold] {             // fifth: Studente, Professore
            try hand.apply(move)
        }
        let legal = try XCTUnwrap(hand.legalActions())
        XCTAssertEqual(hand.street, .fifth)
        XCTAssertEqual(legal.seatID, 0)
        XCTAssertEqual(legal.callAmount, 50)
        XCTAssertTrue(legal.canRaise)
        XCTAssertEqual(legal.minRaiseTo, 100, "The bet, and as much again.")
        XCTAssertEqual(legal.maxRaiseTo, 300, "The 50 to call, and the 250 the pot holds once they are in.")
        XCTAssertEqual(table.hands[0].hero[2], .raise(120))
        var over = hand
        XCTAssertThrowsError(try over.apply(.raise(310))) { error in
            XCTAssertEqual(error as? StudActionError, .raiseAbovePotLimit(maximumTo: 300))
        }
        var under = hand
        XCTAssertThrowsError(try under.apply(.raise(90))) { error in
            XCTAssertEqual(error as? StudActionError, .raiseBelowMinimum(minimumTo: 100))
        }
        XCTAssertNoThrow(try hand.apply(.raise(120)))
        XCTAssertEqual(hand.actingSeatID, 1, "The Studente answers the raise.")
        XCTAssertEqual(hand.legalActions()?.callAmount, 70)
    }

    func testWhatTheOtherRaisesOfTheBoxWouldLeaveOnTheTable() throws {
        // The fact sheet lists what the first hand becomes if the script asks for another of
        // the amounts the box offers on fifth street — the minimum, one, two or three presses
        // of plus, the pot. Only the raise changes; everyone else does what is written.
        let table = ClockTowerTutorialHands.stud
        var seen: [String] = []
        for raise in [100, 110, 120, 130, 300] {
            var hand = StudHand(seats: seats(), ante: table.ante, bringIn: table.bringIn, bet: table.bet,
                                deck: table.deck(forHand: 0))
            for move: StudAction in [.call, .call, .check, .check, .check, .check, .bet(50), .fold,
                                     .raise(raise), .call, .check, .check, .check, .check] {
                try hand.apply(move)
            }
            let result = try XCTUnwrap(hand.result)
            XCTAssertEqual(result.bestHands[1]?.category, .twoPair)
            seen.append("raise to \(raise): pot \(result.pots.map(\.amount).reduce(0, +)), "
                        + "fiches \(result.finalStacks[0] ?? 0) / \(result.finalStacks[1] ?? 0) / \(result.finalStacks[2] ?? 0)")
        }
        XCTAssertEqual(seen, [
            "raise to 100: pot 350, fiches 3200 / 2850 / 2950",
            "raise to 110: pot 370, fiches 3210 / 2840 / 2950",
            "raise to 120: pot 390, fiches 3220 / 2830 / 2950",
            "raise to 130: pot 410, fiches 3230 / 2820 / 2950",
            "raise to 300: pot 750, fiches 3400 / 2650 / 2950",
        ])
    }

    // MARK: - What an action is told to have cost (D-157)

    /// The acted events of one hand played through a driver, in order.
    private func acted(_ driver: StudSessionDriver, deck: Deck) async throws -> (told: [StudEventPayload], outcome: StudHandOutcome) {
        let stream = await driver.events(as: .spectator)
        let listening = Task { () -> [StudEventPayload] in
            var seen: [StudEventPayload] = []
            for await event in stream {
                if case .playerActed = event.payload { seen.append(event.payload) }
            }
            return seen
        }
        let outcome = try await driver.playHand(deck: deck)
        await driver.endSession()
        return (await listening.value, outcome)
    }

    func testTheCallThatEndsAHandIsToldWithWhatItCost() async throws {
        // Neither hand of the tutorial ends on a call, so one is played here that does: the
        // first deck again, but on seventh street the Studente bets 50 and the player, who
        // holds three kings, calls. That call ends the hand and the engine pays the pot in
        // the same step — to the caller. Read from the stack, the call would come out as the
        // pot it won, with the sign turned; it is told with what the seat put in.
        let table = ClockTowerTutorialHands.stud
        let hero = ScriptedStudHero([.call, .check, .raise(120), .check, .call])
        let driver = StudSessionDriver(capacity: 3, seats: [
            StudSeatAssignment(position: 0, playerID: 0, chips: table.chips, provider: hero),
            StudSeatAssignment(position: 1, playerID: 1, chips: table.chips,
                               provider: ScriptedStudActionProvider([.check, .check, .bet(50), .call, .check, .bet(50)])),
            StudSeatAssignment(position: 2, playerID: 2, chips: table.chips,
                               provider: ScriptedStudActionProvider([.call, .check, .fold])),
        ], ante: table.ante, bringIn: table.bringIn, bet: table.bet)

        let (told, outcome) = try await acted(driver, deck: table.deck(forHand: 0))
        XCTAssertTrue(outcome.result.wentToShowdown)
        XCTAssertEqual(outcome.result.payouts, [0: 490], "Three kings take the pot: 390 and the last 50 from each.")
        XCTAssertEqual(outcome.chipsByPlayer, [0: 3270, 1: 2780, 2: 2950])
        XCTAssertEqual(told.suffix(2), [
            .playerActed(seatID: 1, action: .bet(to: 50, amount: 50, isAllIn: false)),
            .playerActed(seatID: 0, action: .called(amount: 50, isAllIn: false)),
        ])
        // And every amount told in the hand is what the seat put in, bring-in included: the
        // Studente's bring-in is his own 25 already on the street when he is asked.
        XCTAssertEqual(told, [
            .playerActed(seatID: 2, action: .called(amount: 25, isAllIn: false)),
            .playerActed(seatID: 0, action: .called(amount: 25, isAllIn: false)),
            .playerActed(seatID: 1, action: .checked),
            .playerActed(seatID: 2, action: .checked),
            .playerActed(seatID: 0, action: .checked),
            .playerActed(seatID: 1, action: .checked),
            .playerActed(seatID: 1, action: .bet(to: 50, amount: 50, isAllIn: false)),
            .playerActed(seatID: 2, action: .folded),
            .playerActed(seatID: 0, action: .raised(to: 120, amount: 120, isAllIn: false)),
            .playerActed(seatID: 1, action: .called(amount: 70, isAllIn: false)),
            .playerActed(seatID: 1, action: .checked),
            .playerActed(seatID: 0, action: .checked),
            .playerActed(seatID: 1, action: .bet(to: 50, amount: 50, isAllIn: false)),
            .playerActed(seatID: 0, action: .called(amount: 50, isAllIn: false)),
        ])
    }

    func testAnAllInCallThatEndsAHandIsStillAnAllIn() async throws {
        // The same trap with the last fiches: the player sits down with 100, antes 25, calls
        // the bring-in, and on fourth street calls the Professore's 50 with all that is left.
        // The Studente has folded, so nobody can act any more: the hand runs out and pays the
        // player in the same step. The stack is no longer empty when the driver looks — but
        // the call was an all-in of 50.
        let table = ClockTowerTutorialHands.stud
        let hero = ScriptedStudHero([.call, .call])
        let driver = StudSessionDriver(capacity: 3, seats: [
            StudSeatAssignment(position: 0, playerID: 0, chips: 100, provider: hero),
            StudSeatAssignment(position: 1, playerID: 1, chips: table.chips,
                               provider: ScriptedStudActionProvider([.fold])),
            StudSeatAssignment(position: 2, playerID: 2, chips: table.chips,
                               provider: ScriptedStudActionProvider([.call, .bet(50)])),
        ], ante: table.ante, bringIn: table.bringIn, bet: table.bet)

        let (told, outcome) = try await acted(driver, deck: table.deck(forHand: 0))
        XCTAssertTrue(outcome.result.wentToShowdown)
        XCTAssertEqual(outcome.result.bestHands[0]?.category, .pair, "Two kings: without the Studente the cards fall otherwise.")
        XCTAssertEqual(outcome.result.payouts, [0: 250])
        XCTAssertEqual(outcome.chipsByPlayer, [0: 250, 1: 2950, 2: 2900])
        XCTAssertEqual(told, [
            .playerActed(seatID: 2, action: .called(amount: 25, isAllIn: false)),
            .playerActed(seatID: 0, action: .called(amount: 25, isAllIn: false)),
            .playerActed(seatID: 1, action: .folded),
            .playerActed(seatID: 2, action: .bet(to: 50, amount: 50, isAllIn: false)),
            .playerActed(seatID: 0, action: .called(amount: 50, isAllIn: true)),
        ])
        let beyond = await hero.askedBeyondTheScript
        XCTAssertEqual(beyond, 0)
    }

    func testCompletingTheBringInIsToldAsARaiseToTheFullBet() async throws {
        // The seat that paid the bring-in has 25 on the street before it is ever asked. When
        // it completes its own bring-in, and when it calls a completion, what is told is what
        // it adds — and the level it reaches counts the 25 already there.
        let table = ClockTowerTutorialHands.stud
        let completes = StudSessionDriver(capacity: 3, seats: [
            StudSeatAssignment(position: 0, playerID: 0, chips: table.chips, provider: ScriptedStudActionProvider([.call, .fold])),
            StudSeatAssignment(position: 1, playerID: 1, chips: table.chips, provider: ScriptedStudActionProvider([.raise(50)])),
            StudSeatAssignment(position: 2, playerID: 2, chips: table.chips, provider: ScriptedStudActionProvider([.call, .fold])),
        ], ante: table.ante, bringIn: table.bringIn, bet: table.bet)
        let first = try await acted(completes, deck: table.deck(forHand: 0)).told
        XCTAssertEqual(first, [
            .playerActed(seatID: 2, action: .called(amount: 25, isAllIn: false)),
            .playerActed(seatID: 0, action: .called(amount: 25, isAllIn: false)),
            .playerActed(seatID: 1, action: .raised(to: 50, amount: 25, isAllIn: false)),
            .playerActed(seatID: 2, action: .folded),
            .playerActed(seatID: 0, action: .folded),
        ])

        let called = StudSessionDriver(capacity: 3, seats: [
            StudSeatAssignment(position: 0, playerID: 0, chips: table.chips, provider: ScriptedStudActionProvider([.fold])),
            StudSeatAssignment(position: 1, playerID: 1, chips: table.chips, provider: ScriptedStudActionProvider([.call, .fold])),
            StudSeatAssignment(position: 2, playerID: 2, chips: table.chips, provider: ScriptedStudActionProvider([.raise(50), .bet(50)])),
        ], ante: table.ante, bringIn: table.bringIn, bet: table.bet)
        let second = try await acted(called, deck: table.deck(forHand: 0)).told
        XCTAssertEqual(second.prefix(3), [
            .playerActed(seatID: 2, action: .raised(to: 50, amount: 50, isAllIn: false)),
            .playerActed(seatID: 0, action: .folded),
            .playerActed(seatID: 1, action: .called(amount: 25, isAllIn: false)),
        ])
    }

    // MARK: - Helpers

    /// The stretch of events of each hand, from its `handBegan` to the next one.
    private func handRanges(in events: [StudEventPayload]) -> [Range<Int>] {
        let starts = events.indices.filter { index in
            if case .handBegan = events[index] { return true }
            return false
        }
        return starts.enumerated().map { offset, start in
            start..<(offset + 1 < starts.count ? starts[offset + 1] : events.count)
        }
    }
}
