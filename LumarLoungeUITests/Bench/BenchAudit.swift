// BenchAudit.swift
// =====================================================================
// What the bench does with the findings of Xcode's accessibility audit (D-114).
//
// The audit reports seven kinds of finding. Run on every screen of the app as it
// stands, it reports none of two kinds, a handful of a third, and some hundreds
// of the other four. Treating all seven alike would leave two honest options —
// fail everything, or tolerate everything — and both make the audit worthless.
// So the policy is stated here, once, per KIND, with the reason:
//
// ENFORCED — a finding fails the test.
//   • element description, trait: what VoiceOver has to say about an element and
//     what it is. The project's first-class concern; every screen is clean.
//   • hit region, on CONTROLS: a button the player must press cannot be smaller
//     than the 44-point target. (Found and fixed by this audit: the seven
//     "leave table" buttons were 36 points tall or a bare line of text.)
//   • contrast, on the roulette and the blackjack table while no box is open
//     (D-123). Nothing there is dimmed on purpose but a disabled button. The
//     roulette's felt was black on black for anyone with the phone in light
//     appearance; this is what keeps it from coming back.
//
// RECORDED AS DEBT — counted and logged, never silently dropped.
//   • Dynamic Type, text clipped: what is left after the tables were repaired (D-129).
//     Nothing leaves the screen or is drawn over any more — the text-size bench measures
//     that, and FAILS on it, which this audit cannot do: it judges each text alone.
//     DYNAMIC TYPE ON A TABLE IS AUDITED WITH THE CEILING LIFTED, by the text-size bench.
//     The question is whether each text follows the player's size; a table lets it, up to
//     the largest size it can hold, and stops all of it there at once (`TableText.largest`).
//     Asked with the ceiling on, the audit answers for the ceiling: it calls every text of
//     every table partially unsupported, the ones that follow and the ones that do not, and
//     a text with a fault of its own cannot be told from the rest.
//   • contrast, elsewhere: text dimmed ON PURPOSE to show an inactive state (a
//     folded seat, a blocked button that explains itself), and secondary text that
//     is genuinely borderline. Only the second is debt, but telling them apart
//     needs eyes.
//   • hit region, on information: a badge or a read-out is not a control.
//   • element detection: visible text deliberately kept out of VoiceOver because
//     the element next to it already says it (a box title, a result caption).
//
// SET ASIDE — logged under a name of its own, and not debt.
//   • contrast ON A DISABLED CONTROL: a button that cannot be pressed now is dimmed on
//     purpose, and an inactive control is outside the contrast criterion. The audit
//     used to leave such a button alone by itself. Since the buttons of a table carry
//     the border a tutorial lights up (D-150) it judges the TEXT inside a disabled
//     button as a text of its own — the blackjack's Split, 3.2 to 1 — though not one
//     pixel of it changed: the two screenshots were compared. So the exemption is
//     stated here instead of being left to what the audit happens to do.
//   • contrast OUT OF SIGHT: text the player cannot see, because a box's darkening
//     layer covers it or because it lies past the end of what scrolls. The audit
//     samples the screen where the text would be, and does not find it there. It
//     was more than half of the contrast findings, and hid the ones that mattered.
//
// The debt is not hidden: the bench log carries one `audit-debt` line per
// finding, `scripts/bench.sh` totals them per kind, and the count is in the
// phase report. It is listed in ROADMAP.md as work to do.

import XCTest

enum BenchAudit {

    /// The screens where every text in sight must have its contrast (see above).
    static let contrastMustHold: Set<String> = ["roulette table", "blackjack table"]

    /// What a session's audit looks for on a screen: everything, except that the text of a
    /// table and of its boxes is asked about elsewhere, without the ceiling (see above).
    static func kinds(inASessionOn screen: String) -> XCUIAccessibilityAuditType {
        let underTheCeiling = screen.hasSuffix(" table") || screen.hasSuffix(" box")
        return underTheCeiling ? XCUIAccessibilityAuditType.all.subtracting(.dynamicType) : .all
    }

    /// Whether a finding of this kind, on this element, fails the test. `inSight`: the
    /// player can see the element. `temporary`: it belongs to a debug badge, which goes
    /// away with its flag. `disabled`: it is, or is the text of, a control that cannot be
    /// pressed now.
    @MainActor
    static func fails(_ issue: XCUIAccessibilityAuditIssue, on screen: String, inSight: Bool, temporary: Bool,
                      disabled: Bool = false) -> Bool {
        let type = issue.auditType
        if type == .sufficientElementDescription || type == .trait { return true }
        if type == .contrast { return inSight && !temporary && !disabled && contrastMustHold.contains(screen) }
        if type == .hitRegion, let element = issue.element {
            switch element.elementType {
            case .button, .switch, .toggle, .slider, .stepper, .link, .textField, .segmentedControl:
                return true
            default:
                return false
            }
        }
        return false
    }
}
