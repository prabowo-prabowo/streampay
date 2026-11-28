// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

/// @title StreamPay
/// @notice Milestone-gated payroll streaming on Aevum Testnet (tUSD8).
/// An employer funds a stream once; the worker's pay vests linearly
/// after a cliff, and the employer can release milestone chunks early by
/// approving them. The worker claims vested pay at any time (pull).
/// The employer can cancel: unvested funds return, vested pay stays
/// claimable by the worker.
///
/// Vesting math (all in the token's smallest units):
///   linear vested = 0 before start+cliff,
///                   linearTotal * elapsed / duration inside the window,
///                   linearTotal at/after start+cliff+duration.
///   vested = min(total, linear vested + sum(approved milestone amounts)).
/// Milestones are a carve-out of `total`, so `linearTotal =
/// total - sum(milestones)`; approving a milestone moves its amount from
/// the linear schedule into "vested now". Vested can therefore never
/// exceed `total`, and a milestone approved before the cliff still pays
/// out — it is an explicit employer approval, not time-based vesting.
///
/// Safety controls (the on-chain half of QDay's agent-wallet story —
/// session-scoped wallets with spending limits, enforced natively here):
///   * Daily spend cap: at most `dailyCap` claimable per UTC day
///     (0 = no cap). A compromised worker key cannot drain a stream
///     in a single day.
///   * Cancel freezes vesting: after cancel, `vestedAmount` is pinned
///     to the snapshot taken at cancel time, so no more pay accrues.
///   * Pull payments + reentrancy guard + checks-effects-interactions.
///
/// @dev Fee. A claim fee in basis points, paid from the claimed amount
/// (same pattern as TapeEscrow). feeBps is 0 during the demo phase;
/// the owner can raise it up to MAX_FEE_BPS (5%). Cancels/refunds are
/// always fee-free and in full.
contract StreamPay {
    struct Milestone {
        uint256 amount;
        bool approved;
    }

    struct Stream {
        address employer;
        address worker;
        address token;
        uint256 total;
        uint256 linearTotal;
        uint64 start;
        uint64 cliffSeconds;
        uint64 durationSeconds;
        uint256 dailyCap;
        uint256 claimed;
        uint256 claimedToday;
        uint64 claimDay;
        bool cancelled;
        uint256 vestedAtCancel;
        Milestone[] milestones;
    }

    /// @notice Max milestones per stream (bounds the approval-sum loop).
    uint256 public constant MAX_MILESTONES = 32;
    /// @notice Hard cap on the claim fee: 5%.
    uint256 public constant MAX_FEE_BPS = 500;
    /// @notice Seconds in a UTC day, for the daily spend cap window.
    uint64 public constant DAY = 86400;

    /// @notice Where claim fees go.
    address public immutable feeRecipient;
    /// @notice Claim fee in basis points (0 = demo phase, no fee).
    uint256 public feeBps;
    /// @notice Deployer; may only change feeBps.
    address public owner;

    uint256 public nextStreamId;
    mapping(uint256 => Stream) private streams;

    bool private _locked;

    event StreamCreated(
        uint256 indexed id,
        address indexed employer,
        address indexed worker,
        address token,
        uint256 total,
        uint64 start,
        uint64 cliffSeconds,
        uint64 durationSeconds,
        uint256 dailyCap
    );
    event MilestoneApproved(uint256 indexed id, uint256 indexed index, uint256 amount);
    event Claimed(uint256 indexed id, address indexed worker, uint256 amount, uint256 fee);
    event Cancelled(uint256 indexed id, address indexed employer, uint256 refunded, uint256 vested);
    event FeeChanged(uint256 feeBps);

    error NoSuchStream();
    error AlreadyCancelled();
    error NotEmployer();
    error NotWorker();
    error InvalidParams();
    error MilestoneAlreadyApproved();
    error InvalidMilestone();
    error NothingClaimable();
    error CapExceeded();
    error FeeTooHigh();
    error NotOwner();
    error Reentrant();

    modifier nonReentrant() {
        if (_locked) revert Reentrant();
        _locked = true;
        _;
        _locked = false;
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    constructor(address _feeRecipient, uint256 _feeBps) {
        require(_feeRecipient != address(0), "StreamPay: zero fee recipient");
        if (_feeBps > MAX_FEE_BPS) revert FeeTooHigh();
        feeRecipient = _feeRecipient;
        feeBps = _feeBps;
        owner = msg.sender;
    }

    /// @notice Change the claim fee (owner only, capped at 5%).
    function setFeeBps(uint256 _feeBps) external onlyOwner {
        if (_feeBps > MAX_FEE_BPS) revert FeeTooHigh();
        feeBps = _feeBps;
        emit FeeChanged(_feeBps);
    }

    /// @notice Create a stream and lock `total` of `token` in it.
    /// The employer (msg.sender) must have approved this contract first.
    /// @param worker who earns the pay and claims it.
    /// @param token ERC-20 to lock (tUSD8 on Aevum Testnet).
    /// @param total total pay locked (token's smallest units).
    /// @param start vesting clock start (unix seconds; may be in the past).
    /// @param cliffSeconds linear vesting starts start+cliffSeconds.
    /// @param durationSeconds linear vesting window after the cliff.
    /// @param milestoneAmounts per-milestone carve-outs; sum must be <= total.
    /// @param dailyCap max claimable per UTC day (0 = no cap).
    /// @return id the new stream id.
    function createStream(
        address worker,
        address token,
        uint256 total,
        uint64 start,
        uint64 cliffSeconds,
        uint64 durationSeconds,
        uint256[] calldata milestoneAmounts,
        uint256 dailyCap
    ) external returns (uint256 id) {
        if (worker == address(0) || token == address(0)) revert InvalidParams();
        if (worker == msg.sender) revert InvalidParams();
        if (total == 0 || durationSeconds == 0) revert InvalidParams();
        if (milestoneAmounts.length > MAX_MILESTONES) revert InvalidParams();

        uint256 milestoneSum;
        for (uint256 i; i < milestoneAmounts.length; ++i) {
            milestoneSum += milestoneAmounts[i];
        }
        if (milestoneSum > total) revert InvalidParams();

        id = nextStreamId++;
        Stream storage s = streams[id];
        s.employer = msg.sender;
        s.worker = worker;
        s.token = token;
        s.total = total;
        s.linearTotal = total - milestoneSum;
        s.start = start;
        s.cliffSeconds = cliffSeconds;
        s.durationSeconds = durationSeconds;
        s.dailyCap = dailyCap;
        for (uint256 i; i < milestoneAmounts.length; ++i) {
            s.milestones.push(Milestone({amount: milestoneAmounts[i], approved: false}));
        }

        require(IERC20(token).transferFrom(msg.sender, address(this), total), "StreamPay: fund failed");
        emit StreamCreated(
            id, msg.sender, worker, token, total, start, cliffSeconds, durationSeconds, dailyCap
        );
    }

    /// @notice Employer approves a milestone: its amount vests immediately.
    function approveMilestone(uint256 id, uint256 index) external {
        Stream storage s = _get(id);
        if (s.cancelled) revert AlreadyCancelled();
        if (msg.sender != s.employer) revert NotEmployer();
        if (index >= s.milestones.length) revert InvalidMilestone();
        if (s.milestones[index].approved) revert MilestoneAlreadyApproved();
        s.milestones[index].approved = true;
        emit MilestoneApproved(id, index, s.milestones[index].amount);
    }

    /// @notice Worker claims `amount` of vested pay (pull).
    function claim(uint256 id, uint256 amount) external nonReentrant {
        Stream storage s = _get(id);
        if (msg.sender != s.worker) revert NotWorker();
        if (amount == 0) revert InvalidParams();
        uint256 available = _claimable(s);
        if (amount > available) revert NothingClaimable();

        // Daily spend cap (0 = no cap), tracked per UTC day.
        if (s.dailyCap > 0) {
            uint64 day = uint64(block.timestamp / DAY);
            if (s.claimDay != day) {
                s.claimedToday = 0;
                s.claimDay = day;
            }
            if (s.claimedToday + amount > s.dailyCap) revert CapExceeded();
            s.claimedToday += amount;
        }

        s.claimed += amount;
        uint256 fee = (amount * feeBps) / 10000;
        uint256 toWorker = amount - fee;
        require(IERC20(s.token).transfer(s.worker, toWorker), "StreamPay: claim failed");
        if (fee > 0) {
            require(IERC20(s.token).transfer(feeRecipient, fee), "StreamPay: fee failed");
        }
        emit Claimed(id, s.worker, toWorker, fee);
    }

    /// @notice Employer cancels: vesting freezes at the current vested
    /// amount, unvested funds return to the employer, and the worker keeps
    /// the right to claim the vested remainder.
    function cancel(uint256 id) external nonReentrant {
        Stream storage s = _get(id);
        if (s.cancelled) revert AlreadyCancelled();
        if (msg.sender != s.employer) revert NotEmployer();
        uint256 vested = _vested(s);
        s.cancelled = true;
        s.vestedAtCancel = vested;
        // Everything that never vested returns to the employer. Note the
        // refund is total - vested, NOT total - vested - claimed: `vested`
        // already includes the amounts paid out so far, and the worker
        // keeps the right to claim vested - claimed afterwards. Subtracting
        // `claimed` again would strand exactly `claimed` in the contract.
        uint256 refund = s.total - vested;
        if (refund > 0) {
            require(IERC20(s.token).transfer(s.employer, refund), "StreamPay: refund failed");
        }
        emit Cancelled(id, s.employer, refund, vested);
    }

    /// @notice Vested amount right now (capped at total; frozen at cancel).
    function vestedAmount(uint256 id) external view returns (uint256) {
        return _vested(_get(id));
    }

    /// @notice Claimable amount right now (vested minus already claimed).
    function claimable(uint256 id) external view returns (uint256) {
        return _claimable(_get(id));
    }

    /// @notice Scalar fields of a stream (the struct holds a nested
    /// milestone array, so there is no auto-generated getter).
    function getStream(uint256 id)
        external
        view
        returns (
            address employer,
            address worker,
            address token,
            uint256 total,
            uint256 linearTotal,
            uint64 start,
            uint64 cliffSeconds,
            uint64 durationSeconds,
            uint256 dailyCap,
            uint256 claimed,
            bool cancelled
        )
    {
        Stream storage s = _get(id);
        return (
            s.employer,
            s.worker,
            s.token,
            s.total,
            s.linearTotal,
            s.start,
            s.cliffSeconds,
            s.durationSeconds,
            s.dailyCap,
            s.claimed,
            s.cancelled
        );
    }

    /// @notice Number of milestones on a stream.
    function milestoneCount(uint256 id) external view returns (uint256) {
        return _get(id).milestones.length;
    }

    /// @notice One milestone (amount, approved).
    function milestone(uint256 id, uint256 index) external view returns (uint256 amount, bool approved) {
        Stream storage s = _get(id);
        if (index >= s.milestones.length) revert InvalidMilestone();
        Milestone storage m = s.milestones[index];
        return (m.amount, m.approved);
    }

    /// @dev Vested amount for a stream in storage.
    function _vested(Stream storage s) internal view returns (uint256) {
        if (s.cancelled) return s.vestedAtCancel;
        uint256 linear;
        uint256 vestStart = uint256(s.start) + uint256(s.cliffSeconds);
        if (block.timestamp >= vestStart) {
            uint256 elapsed = block.timestamp - vestStart;
            if (elapsed >= s.durationSeconds) {
                linear = s.linearTotal;
            } else {
                linear = (s.linearTotal * elapsed) / s.durationSeconds;
            }
        }
        uint256 approved;
        for (uint256 i; i < s.milestones.length; ++i) {
            if (s.milestones[i].approved) approved += s.milestones[i].amount;
        }
        uint256 vested = linear + approved;
        return vested > s.total ? s.total : vested;
    }

    /// @dev Claimable amount for a stream in storage.
    function _claimable(Stream storage s) internal view returns (uint256) {
        uint256 vested = _vested(s);
        return vested > s.claimed ? vested - s.claimed : 0;
    }

    function _get(uint256 id) internal view returns (Stream storage) {
        Stream storage s = streams[id];
        if (s.employer == address(0)) revert NoSuchStream();
        return s;
    }
}
