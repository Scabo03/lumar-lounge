// TutorialProgress.swift
// =====================================================================
// What the app remembers about the tutorials (D-150): for each game, whether the croupier has
// already offered it — he offers once, the first time the player sits at that game — and
// whether it has been done. A preference next to the others (`AppVoiceOverMode`), in a store
// that can be injected; the bench plays against a throwaway one (`BenchLaunch.tutorialStore`).
//
// It also holds the ONE temporary trial switch of the first build with a tutorial (D-147,
// choice 1): whether a phrase gives way when the player moves the cursor.

import Foundation

@MainActor
public final class TutorialProgress {

    private let store: UserDefaults

    public init(store: UserDefaults = .standard) { self.store = store }

    /// The app's own, on the player's preferences — or the bench's throwaway ones.
    public static let shared = TutorialProgress(store: BenchLaunch.tutorialStore)

    private func key(_ what: String, _ game: TutorialGame, _ casino: String) -> String {
        "lumar.tutorial.\(casino).\(game.rawValue).\(what)"
    }

    public func wasOffered(_ game: TutorialGame, at casino: String) -> Bool {
        store.bool(forKey: key("offered", game, casino))
    }
    public func markOffered(_ game: TutorialGame, at casino: String) {
        store.set(true, forKey: key("offered", game, casino))
    }
    public func isDone(_ game: TutorialGame, at casino: String) -> Bool {
        store.bool(forKey: key("done", game, casino))
    }
    public func markDone(_ game: TutorialGame, at casino: String) {
        store.set(true, forKey: key("done", game, casino))
    }

    /// ⚠️ TEMPORANEO (D-150): makes every tutorial be offered again, as on the first day — so
    /// that the offer can be heard more than once while the build is being tried.
    public func forgetOffers(at casinos: [String]) {
        for casino in casinos {
            for game in TutorialGame.allCases { store.removeObject(forKey: key("offered", game, casino)) }
        }
    }

    /// ⚠️ TEMPORANEO (D-147, scelta 1): whether a phrase of the croupier gives way and starts
    /// again when the player moves VoiceOver's cursor (on, the default), or goes on (off).
    public var yieldsToCursor: Bool {
        get { store.object(forKey: "lumar.tutorial.trial.yields") as? Bool ?? true }
        set { store.set(newValue, forKey: "lumar.tutorial.trial.yields") }
    }
}
