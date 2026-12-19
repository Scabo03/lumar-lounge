// ReplyWatch.swift
// =====================================================================
// Knows whether the player has acted and has not yet heard what the table answered
// (D-120).
//
// Opponents' actions are chatter: the lowest tier, dropped under pressure, and never
// re-posted when VoiceOver discards them (D-094, D-108) — re-posting them all is what
// made the player hear "giocatore 1 passa" eleven times. ONE of them is different: the
// first thing an opponent does after the player's own action. It is the answer to what
// the player just did, and the thing they will react to. That line is promised.
//
// Pure and game-agnostic: the four poker tables ask it the same question.

import Foundation

struct ReplyWatch: Equatable {

    private(set) var isAwaited = false

    /// The player's own action was presented: the next opponent's action answers it.
    mutating func playerActed() { isAwaited = true }

    /// An opponent acted. Returns whether this is the answer the player is waiting for —
    /// true once per player action.
    mutating func opponentActed() -> Bool {
        defer { isAwaited = false }
        return isAwaited
    }

    /// A new hand: nothing the player did is still unanswered.
    mutating func handBegan() { isAwaited = false }
}
