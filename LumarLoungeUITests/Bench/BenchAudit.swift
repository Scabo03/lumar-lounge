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
//
// RECORDED AS DEBT — counted and logged, never silently dropped.
//   • Dynamic Type, text clipped: the tables are fixed-geometry — cards, badges
//     and the large numerals are sized to fit the screen (D-089, D-100) and do not
//     grow across the whole range the audit tries. A real limitation for a
//     low-vision player, and a design job, not a fix.
//   • contrast: three different things the audit cannot tell apart — text dimmed
//     ON PURPOSE to show an inactive state (a folded seat, a disabled button),
//     the table seen through a modal's darkening layer, and secondary text that
//     is genuinely borderline. Only the last is debt, but it needs eyes.
//   • hit region, on information: a badge or a read-out is not a control.
//   • element detection: visible text deliberately kept out of VoiceOver because
//     the element next to it already says it (a box title, a result caption).
//
// The debt is not hidden: the bench log carries one `audit-debt` line per
// finding, `scripts/bench.sh` totals them per kind, and the count is in the
// phase report. It is listed in ROADMAP.md as work to do.

import XCTest

enum BenchAudit {

    /// Whether a finding of this kind, on this element, fails the test.
    @MainActor
    static func fails(_ issue: XCUIAccessibilityAuditIssue) -> Bool {
        let type = issue.auditType
        if type == .sufficientElementDescription || type == .trait { return true }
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
