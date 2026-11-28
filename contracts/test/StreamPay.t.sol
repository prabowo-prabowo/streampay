// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/StreamPay.sol";
import "../src/MockTUSD8.sol";

/// @notice StreamPay local tests (Foundry, no deploy, no testnet funds).
/// tUSD8 has 6 decimals: 1 tUSD8 = 1_000_000 units.
contract StreamPayTest is Test {
    MockTUSD8 internal token;
    StreamPay internal pay;

    address internal employer = address(0xE001);
    address internal worker = address(0xB002);
    address internal feeRecipient = address(0xF003);
    address internal stranger = address(0x5711);

    uint64 internal constant START = 1_700_000_000; // fixed clock start
    uint64 internal constant DAY = 86400;
    uint256 internal constant TOTAL = 1_200_000_000; // 1200 tUSD8
    uint64 internal constant CLIFF = 7 days;
    uint64 internal constant DURATION = 30 days;

    function setUp() public {
        token = new MockTUSD8();
        pay = new StreamPay(feeRecipient, 0);
        token.mint(employer, 1_000_000_000_000); // 1,000,000 tUSD8
        vm.prank(employer);
        token.approve(address(pay), type(uint256).max);
        vm.warp(START);
    }

    // ---- helpers ----

    function _milestones() internal pure returns (uint256[] memory m) {
        m = new uint256[](2);
        m[0] = 200_000_000; // 200 tUSD8
        m[1] = 100_000_000; // 100 tUSD8
    }

    /// @dev Default stream: 1200 total, 300 in milestones, 900 linear,
    /// 7-day cliff, 30-day linear window, no daily cap.
    function _create() internal returns (uint256 id) {
        vm.prank(employer);
        id = pay.createStream(worker, address(token), TOTAL, START, CLIFF, DURATION, _milestones(), 0);
    }

    function _createCapped(uint256 dailyCap) internal returns (uint256 id) {
        vm.prank(employer);
        id = pay.createStream(worker, address(token), TOTAL, START, CLIFF, DURATION, _milestones(), dailyCap);
    }

    // ---- create ----

    function testCreateStream() public {
        uint256 id = _create();
        assertEq(id, 0);
        assertEq(token.balanceOf(address(pay)), TOTAL);
        assertEq(token.balanceOf(employer), 1_000_000_000_000 - TOTAL);
        (address e, address w, address t, uint256 total, uint256 linear, uint64 s, uint64 c, uint64 d, uint256 cap, uint256 claimed, bool cancelled) =
            pay.getStream(id);
        assertEq(e, employer);
        assertEq(w, worker);
        assertEq(t, address(token));
        assertEq(total, TOTAL);
        assertEq(linear, 900_000_000);
        assertEq(s, START);
        assertEq(c, CLIFF);
        assertEq(d, DURATION);
        assertEq(cap, 0);
        assertEq(claimed, 0);
        assertFalse(cancelled);
        assertEq(pay.milestoneCount(id), 2);
    }

    function testCreateRejects() public {
        uint256[] memory tooMany = new uint256[](33);
        uint256[] memory over = new uint256[](1);
        over[0] = TOTAL + 1;
        vm.startPrank(employer);
        vm.expectRevert(StreamPay.InvalidParams.selector);
        pay.createStream(address(0), address(token), TOTAL, START, CLIFF, DURATION, _milestones(), 0);
        vm.expectRevert(StreamPay.InvalidParams.selector);
        pay.createStream(worker, address(0), TOTAL, START, CLIFF, DURATION, _milestones(), 0);
        vm.expectRevert(StreamPay.InvalidParams.selector);
        pay.createStream(worker, address(token), 0, START, CLIFF, DURATION, _milestones(), 0);
        vm.expectRevert(StreamPay.InvalidParams.selector);
        pay.createStream(worker, address(token), TOTAL, START, CLIFF, 0, _milestones(), 0);
        vm.expectRevert(StreamPay.InvalidParams.selector);
        pay.createStream(worker, address(token), TOTAL, START, CLIFF, DURATION, over, 0);
        vm.expectRevert(StreamPay.InvalidParams.selector);
        pay.createStream(worker, address(token), TOTAL, START, CLIFF, DURATION, tooMany, 0);
        vm.expectRevert(StreamPay.InvalidParams.selector);
        pay.createStream(employer, address(token), TOTAL, START, CLIFF, DURATION, _milestones(), 0);
        vm.stopPrank();
        // Unknown stream reverts on views.
        vm.expectRevert(StreamPay.NoSuchStream.selector);
        pay.vestedAmount(99);
    }

    // ---- linear vesting ----

    function testLinearVesting() public {
        // No milestones: pure linear, 900 tUSD8 over 30 days after a 7-day cliff.
        uint256[] memory none = new uint256[](0);
        vm.prank(employer);
        uint256 id = pay.createStream(worker, address(token), 900_000_000, START, CLIFF, DURATION, none, 0);
        assertEq(pay.vestedAmount(id), 0); // at start
        vm.warp(START + CLIFF - 1);
        assertEq(pay.vestedAmount(id), 0); // one second before cliff
        vm.warp(START + CLIFF);
        assertEq(pay.vestedAmount(id), 0); // cliff reached, 0 elapsed
        vm.warp(START + CLIFF + DURATION / 2);
        assertEq(pay.vestedAmount(id), 450_000_000); // halfway
        vm.warp(START + CLIFF + DURATION);
        assertEq(pay.vestedAmount(id), 900_000_000); // fully vested
        vm.warp(START + CLIFF + DURATION + 365 days);
        assertEq(pay.vestedAmount(id), 900_000_000); // capped, never above total
    }

    // ---- claim ----

    function testClaimPartial() public {
        uint256 id = _create();
        vm.warp(START + CLIFF + DURATION / 2); // linear half: 450M vested
        assertEq(pay.vestedAmount(id), 450_000_000);
        assertEq(pay.claimable(id), 450_000_000);
        vm.prank(worker);
        pay.claim(id, 200_000_000);
        assertEq(token.balanceOf(worker), 200_000_000);
        assertEq(pay.claimable(id), 250_000_000);
        vm.prank(worker);
        pay.claim(id, 250_000_000);
        assertEq(token.balanceOf(worker), 450_000_000);
        assertEq(pay.claimable(id), 0);
    }

    function testClaimReverts() public {
        uint256 id = _create();
        vm.warp(START + CLIFF + DURATION / 2);
        vm.prank(stranger);
        vm.expectRevert(StreamPay.NotWorker.selector);
        pay.claim(id, 1);
        vm.prank(worker);
        vm.expectRevert(StreamPay.InvalidParams.selector);
        pay.claim(id, 0);
        vm.prank(worker);
        vm.expectRevert(StreamPay.NothingClaimable.selector);
        pay.claim(id, 450_000_001); // 1 unit above claimable
        // Nothing vested at all before the cliff: fresh stream at START.
        uint256[] memory none = new uint256[](0);
        vm.warp(START);
        vm.prank(employer);
        uint256 id2 = pay.createStream(worker, address(token), 100_000_000, START, CLIFF, DURATION, none, 0);
        vm.prank(worker);
        vm.expectRevert(StreamPay.NothingClaimable.selector);
        pay.claim(id2, 1);
    }

    // ---- milestones ----

    function testMilestoneEarlyRelease() public {
        uint256 id = _create();
        // Before the cliff, linear vested is 0 — but an approved milestone pays now.
        assertEq(pay.vestedAmount(id), 0);
        vm.prank(employer);
        pay.approveMilestone(id, 0); // 200 tUSD8
        assertEq(pay.vestedAmount(id), 200_000_000);
        vm.prank(worker);
        pay.claim(id, 200_000_000);
        assertEq(token.balanceOf(worker), 200_000_000);
        // Second milestone still locked until approved.
        assertEq(pay.claimable(id), 0);
        vm.prank(employer);
        pay.approveMilestone(id, 1); // 100 tUSD8
        assertEq(pay.claimable(id), 100_000_000);
    }

    function testMilestoneReverts() public {
        uint256 id = _create();
        vm.prank(stranger);
        vm.expectRevert(StreamPay.NotEmployer.selector);
        pay.approveMilestone(id, 0);
        vm.prank(employer);
        vm.expectRevert(StreamPay.InvalidMilestone.selector);
        pay.approveMilestone(id, 2); // only 0 and 1 exist
        vm.prank(employer);
        pay.approveMilestone(id, 0);
        vm.prank(employer);
        vm.expectRevert(StreamPay.MilestoneAlreadyApproved.selector);
        pay.approveMilestone(id, 0);
        (uint256 amount, bool approved) = pay.milestone(id, 0);
        assertEq(amount, 200_000_000);
        assertTrue(approved);
    }

    // ---- cancel ----

    function testCancel() public {
        uint256 id = _create();
        vm.warp(START + CLIFF + DURATION / 2); // 450M linear vested
        vm.prank(employer);
        pay.approveMilestone(id, 0); // +200M -> vested 650M
        assertEq(pay.vestedAmount(id), 650_000_000);
        uint256 employerBefore = token.balanceOf(employer);
        vm.prank(employer);
        pay.cancel(id);
        // Refund = total - vested - claimed = 1200M - 650M - 0 = 550M.
        assertEq(token.balanceOf(employer), employerBefore + 550_000_000);
        assertEq(token.balanceOf(address(pay)), 650_000_000);
        // Vesting freezes: warp far past the end, vested stays 650M.
        vm.warp(START + CLIFF + DURATION + 365 days);
        assertEq(pay.vestedAmount(id), 650_000_000);
        // Worker can still claim the vested remainder.
        vm.prank(worker);
        pay.claim(id, 650_000_000);
        assertEq(token.balanceOf(worker), 650_000_000);
        assertEq(pay.claimable(id), 0);
        // Second cancel reverts; milestone approval after cancel reverts.
        vm.prank(employer);
        vm.expectRevert(StreamPay.AlreadyCancelled.selector);
        pay.cancel(id);
        vm.prank(employer);
        vm.expectRevert(StreamPay.AlreadyCancelled.selector);
        pay.approveMilestone(id, 1);
    }

    function testCancelRevertsForNonEmployer() public {
        uint256 id = _create();
        vm.prank(stranger);
        vm.expectRevert(StreamPay.NotEmployer.selector);
        pay.cancel(id);
    }

    // ---- daily spend cap ----

    function testDailyCap() public {
        uint256 id = _createCapped(100_000_000); // 100 tUSD8/day
        vm.warp(START + CLIFF + DURATION); // fully vested: 1200M
        vm.prank(worker);
        pay.claim(id, 60_000_000);
        vm.prank(worker);
        vm.expectRevert(StreamPay.CapExceeded.selector);
        pay.claim(id, 50_000_000); // 60 + 50 > 100
        vm.prank(worker);
        pay.claim(id, 40_000_000); // exactly at the cap
        assertEq(token.balanceOf(worker), 100_000_000);
        // Next UTC day the cap resets.
        vm.warp(START + CLIFF + DURATION + 1 days);
        vm.prank(worker);
        pay.claim(id, 100_000_000);
        assertEq(token.balanceOf(worker), 200_000_000);
    }

    function testNoCapWhenZero() public {
        uint256 id = _create(); // dailyCap = 0
        vm.warp(START + CLIFF + DURATION);
        // Approve both milestones first: without them only the 900M linear
        // part is vested, and a 1200M claim would (correctly) revert.
        vm.prank(employer);
        pay.approveMilestone(id, 0);
        vm.prank(employer);
        pay.approveMilestone(id, 1);
        assertEq(pay.vestedAmount(id), 1_200_000_000);
        vm.prank(worker);
        pay.claim(id, 1_200_000_000); // whole stream in one claim
        assertEq(token.balanceOf(worker), 1_200_000_000);
    }

    // ---- fee ----

    function testFee() public {
        vm.prank(pay.owner());
        pay.setFeeBps(100); // 1%
        uint256 id = _create();
        vm.warp(START + CLIFF + DURATION);
        vm.prank(worker);
        pay.claim(id, 100_000_000);
        assertEq(token.balanceOf(worker), 99_000_000);
        assertEq(token.balanceOf(feeRecipient), 1_000_000);
    }

    function testFeeReverts() public {
        vm.prank(stranger);
        vm.expectRevert(StreamPay.NotOwner.selector);
        pay.setFeeBps(100);
        vm.prank(pay.owner());
        vm.expectRevert(StreamPay.FeeTooHigh.selector);
        pay.setFeeBps(501);
        vm.prank(pay.owner());
        pay.setFeeBps(500); // cap itself is allowed
        assertEq(pay.feeBps(), 500);
    }

    // ---- fuzz: vested never exceeds total, claimable never negative ----

    function testFuzzVestedBounded(uint64 warpOffset, uint8 approveMask) public {
        uint256 id = _create();
        uint256 offset = uint256(warpOffset) % (90 days);
        vm.warp(START + offset);
        // Approve a pseudo-random subset of the two milestones.
        if (approveMask & 0x01 != 0) {
            vm.prank(employer);
            pay.approveMilestone(id, 0);
        }
        if (approveMask & 0x02 != 0) {
            vm.prank(employer);
            pay.approveMilestone(id, 1);
        }
        uint256 vested = pay.vestedAmount(id);
        assertLe(vested, TOTAL);
        assertEq(pay.claimable(id), vested); // nothing claimed yet
        // Claiming the full vested amount always succeeds.
        if (vested > 0) {
            vm.prank(worker);
            pay.claim(id, vested);
            assertEq(pay.claimable(id), 0);
        }
    }

    // ---- full lifecycle ----

    function testFullLifecycle() public {
        uint256 id = _create();
        // Day 10: linear = 900M * 3/30 = 90M (cliff 7d, 3 days in).
        vm.warp(START + 10 days);
        assertEq(pay.vestedAmount(id), 90_000_000);
        vm.prank(worker);
        pay.claim(id, 90_000_000);
        // Milestone 0 approved -> +200M.
        vm.prank(employer);
        pay.approveMilestone(id, 0);
        assertEq(pay.claimable(id), 200_000_000);
        vm.prank(worker);
        pay.claim(id, 200_000_000);
        // Employer cancels at day 20: linear = 900M * 13/30 = 390M;
        // vested = 390M + 200M = 590M; claimed 290M; refund = total - vested
        // = 1200M - 590M = 610M (everything that never vested).
        vm.warp(START + 20 days);
        assertEq(pay.vestedAmount(id), 590_000_000);
        uint256 employerBefore = token.balanceOf(employer);
        vm.prank(employer);
        pay.cancel(id);
        assertEq(token.balanceOf(employer), employerBefore + 610_000_000);
        // Worker claims the vested remainder: 590M - 290M = 300M.
        vm.prank(worker);
        pay.claim(id, 300_000_000);
        assertEq(token.balanceOf(worker), 590_000_000);
        assertEq(pay.claimable(id), 0);
        assertEq(token.balanceOf(address(pay)), 0); // nothing left locked
    }
}
