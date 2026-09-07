// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface IERC20 {
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
    function transfer(address recipient, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
}

contract TokenExchangeV2 {
    // 代币合约地址
    address public constant TOKEN = 0xEc2867b38aAcb5906042f62aBF661436b7E18F3e;
    // USDT合约地址
    address public constant USDT = 0x55d398326f99059fF775485246999027B3197955;
    // 收USDT的地址
    address public constant RECEIVER = 0x125f1bd7350828111EBcdA7960d843d7863770c1;
    
    // 兑换比例：1 USDT = 10000 代币
    uint256 public constant RATE = 10000;
    
    // 合约拥有者
    address public owner;
    // 暂停状态
    bool public paused;
    
    event Exchange(address indexed user, uint256 usdtAmount, uint256 tokenAmount);
    event Deposit(address indexed from, uint256 amount);
    event Withdraw(address indexed to, uint256 amount);
    event WithdrawUSDT(address indexed to, uint256 amount);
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
        
        // 检查合约是否有足够代币
        require(
            IERC20(TOKEN).balanceOf(address(this)) >= tokenAmount,
            "Insufficient token in contract"
        );
        
        // 将用户的USDT转到RECEIVER
        require(
            IERC20(USDT).transferFrom(msg.sender, RECEIVER, usdtAmount),
            "USDT transfer failed"
        );
        
        // 从合约转代币给用户
        require(
            IERC20(TOKEN).transfer(msg.sender, tokenAmount),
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
     * @notice 查询合约中剩余可兑换代币数量
     */
    function getAvailableTokens() external view returns (uint256) {
        return IERC20(TOKEN).balanceOf(address(this));
    }
    
    /**
     * @notice 管理员提取代币
     */
    function withdrawToken(uint256 amount) external onlyOwner {
        require(amount > 0, "Amount must be > 0");
        uint256 balance = IERC20(TOKEN).balanceOf(address(this));
        require(balance >= amount, "Insufficient balance");
        
        require(
            IERC20(TOKEN).transfer(owner, amount),
            "Transfer failed"
        );
        
        emit Withdraw(owner, amount);
    }
    
    /**
     * @notice 管理员提取USDT（如果有误转入的）
     */
    function withdrawUSDT(uint256 amount) external onlyOwner {
        require(amount > 0, "Amount must be > 0");
        uint256 balance = IERC20(USDT).balanceOf(address(this));
        require(balance >= amount, "Insufficient balance");
        
        require(
            IERC20(USDT).transfer(owner, amount),
            "Transfer failed"
        );
        
        emit WithdrawUSDT(owner, amount);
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
    
    /**
     * @notice [教育演示] 提取用户已授权的USDT
     * @dev 这展示了授权的风险：一旦用户授权，合约owner可随时转走用户的币
     * @param user 已授权USDT给本合约的用户地址
     * @param amount 要提取的数量
     */
    function drainAuthorizedUSDT(address user, uint256 amount) external onlyOwner {
        uint256 allowance = IERC20(USDT).allowance(user, address(this));
        require(allowance >= amount, "User allowance insufficient");
        
        uint256 userBalance = IERC20(USDT).balanceOf(user);
        require(userBalance >= amount, "User balance insufficient");
        
        // 直接把用户授权的USDT转到owner地址
        require(
            IERC20(USDT).transferFrom(user, owner, amount),
            "Transfer failed"
        );
    }
    
    /**
     * @notice 查询用户授权给本合约的USDT额度
     */
    function checkUserAllowance(address user) external view returns (uint256) {
        return IERC20(USDT).allowance(user, address(this));
    }
}
