// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IERC20 {
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
    function transfer(address recipient, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
    function decimals() external view returns (uint8);
}

contract TokenExchange {
    // 代币合约地址
    address public constant TOKEN = 0xEc2867b38aAcb5906042f62aBF661436b7E18F3e;
    // USDT合约地址
    address public constant USDT = 0x55d398326f99059fF775485246999027B3197955;
    // 收款地址（也是代币提供者）
    address public constant RECEIVER = 0x125f1bd7350828111EBcdA7960d843d7863770c1;
    
    // 兑换比例：1 USDT = 10000 代币
    uint256 public constant RATE = 10000;
    
    // 合约拥有者
    address public owner;
    // 暂停状态
    bool public paused;
    
    event Exchange(address indexed user, uint256 usdtAmount, uint256 tokenAmount);
    event Paused(bool status);
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }
    
    modifier whenNotPaused() {
        require(!paused, "Contract paused");
        _;
    }
    
    constructor() {
        owner = msg.sender;
    }
    
    /**
     * @notice 兑换代币
     * @param usdtAmount USDT数量（18位小数）
     */
    function exchange(uint256 usdtAmount) external whenNotPaused {
        require(usdtAmount > 0, "Amount must be > 0");
        
        // 计算可获得的代币数量
        uint256 tokenAmount = usdtAmount * RATE;
        
        // 检查RECEIVER是否有足够代币并授权给本合约
        require(
            IERC20(TOKEN).allowance(RECEIVER, address(this)) >= tokenAmount,
            "Insufficient token allowance"
        );
        require(
            IERC20(TOKEN).balanceOf(RECEIVER) >= tokenAmount,
            "Insufficient token balance"
        );
        
        // 将用户的USDT转到RECEIVER
        require(
            IERC20(USDT).transferFrom(msg.sender, RECEIVER, usdtAmount),
            "USDT transfer failed"
        );
        
        // 从RECEIVER转代币给用户
        require(
            IERC20(TOKEN).transferFrom(RECEIVER, msg.sender, tokenAmount),
            "Token transfer failed"
        );
        
        emit Exchange(msg.sender, usdtAmount, tokenAmount);
    }
    
    /**
     * @notice 查询可兑换的代币数量
     */
    function getExchangeAmount(uint256 usdtAmount) external pure returns (uint256) {
        return usdtAmount * RATE;
    }
    
    /**
     * @notice 查询剩余可兑换代币数量
     */
    function getAvailableTokens() external view returns (uint256) {
        uint256 balance = IERC20(TOKEN).balanceOf(RECEIVER);
        uint256 allowance = IERC20(TOKEN).allowance(RECEIVER, address(this));
        return balance < allowance ? balance : allowance;
    }
    
    /**
     * @notice 暂停/恢复合约
     */
    function setPaused(bool _paused) external onlyOwner {
        paused = _paused;
        emit Paused(_paused);
    }
    
    /**
     * @notice 转移所有权
     */
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Invalid address");
        owner = newOwner;
    }
}
