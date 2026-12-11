// TestTier.swift
// =====================================================================
// The unit suite has two tiers (D-114).
//
// The FAST tier runs in every session and has to stay quick — seconds, not
// minutes — or it stops being run. A test that simulates thousands of hands, or
// that measures time, declares itself EXTENDED here, with the reason, and is
// skipped unless `LUMAR_TEST_TIER=extended` (which `scripts/test-full.sh` sets).
//
// The declaration lives IN the test, not in a list kept somewhere else: whoever
// reads the test sees at once why it is not in the fast tier, and whoever adds a
// slow test is told by the fast tier's time budget to declare it.
//
// (One copy of this file per test target: test targets cannot share code without
// a module, and a module for one function would be worse than three copies.)

import XCTest

/// Skips the calling test in the fast tier.
func extendedTier(_ reason: String, file: StaticString = #filePath, line: UInt = #line) throws {
    try XCTSkipUnless(ProcessInfo.processInfo.environment["LUMAR_TEST_TIER"] == "extended",
                      "extended tier — \(reason)", file: file, line: line)
}
