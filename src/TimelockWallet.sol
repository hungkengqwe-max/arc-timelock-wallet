// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
}

contract TimelockWallet {
    IERC20 public immutable usdc;
    address public owner;

    struct Lock {
        uint256 amount;
        uint256 unlockAt;
        bool withdrawn;
    }
    Lock[] public locks;
    uint256 public totalLocked;

    event Locked(uint256 indexed id, uint256 amount, uint256 unlockAt);
    event Withdrawn(uint256 indexed id, uint256 amount);

    constructor(address _usdc) {
        require(_usdc != address(0), "BAD_USDC");
        usdc = IERC20(_usdc);
        owner = msg.sender;
    }

    modifier onlyOwner() { require(msg.sender == owner, "NOT_OWNER"); _; }

    function lock(uint256 amount, uint256 unlockAt) external onlyOwner {
        require(amount > 0 && unlockAt > block.timestamp, "BAD_PARAMS");
        require(usdc.transferFrom(msg.sender, address(this), amount), "TRANSFER_FAILED");
        locks.push(Lock(amount, unlockAt, false));
        totalLocked += amount;
        emit Locked(locks.length - 1, amount, unlockAt);
    }

    function withdraw(uint256 id) external onlyOwner {
        Lock storage l = locks[id];
        require(!l.withdrawn && block.timestamp >= l.unlockAt, "LOCKED");
        l.withdrawn = true;
        totalLocked -= l.amount;
        require(usdc.transfer(owner, l.amount), "TRANSFER_FAILED");
        emit Withdrawn(id, l.amount);
    }

    function lockCount() external view returns (uint256) { return locks.length; }
}
