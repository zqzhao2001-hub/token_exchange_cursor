const { ethers } = require('ethers');
require('dotenv').config();

async function main() {
    const provider = new ethers.JsonRpcProvider(process.env.BSC_RPC);
    const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);
    
    console.log('钱包地址:', wallet.address);
    
    // 代币合约地址
    const TOKEN_ADDRESS = '0xEc2867b38aAcb5906042f62aBF661436b7E18F3e';
    // 兑换合约地址
    const EXCHANGE_CONTRACT = '0x4EABcDA15a0EAdd270C8eeC71F33987F47862e8b';
    
    const abi = [
        'function approve(address spender, uint256 amount) returns (bool)',
        'function allowance(address owner, address spender) view returns (uint256)',
        'function balanceOf(address) view returns (uint256)'
    ];
    
    const tokenContract = new ethers.Contract(TOKEN_ADDRESS, abi, wallet);
    
    // 查询代币余额
    const balance = await tokenContract.balanceOf(wallet.address);
    console.log('代币余额:', ethers.formatUnits(balance, 18));
    
    // 查询当前授权额度
    const currentAllowance = await tokenContract.allowance(wallet.address, EXCHANGE_CONTRACT);
    console.log('当前授权额度:', ethers.formatUnits(currentAllowance, 18));
    
    if (currentAllowance > 0n) {
        console.log('\n已经授权过了，无需重复授权');
        return;
    }
    
    console.log('\n正在授权代币给兑换合约...');
    
    const tx = await tokenContract.approve(EXCHANGE_CONTRACT, ethers.MaxUint256);
    console.log('交易哈希:', tx.hash);
    console.log('等待确认...');
    
    await tx.wait();
    console.log('授权成功！');
    
    // 再次查询
    const newAllowance = await tokenContract.allowance(wallet.address, EXCHANGE_CONTRACT);
    console.log('新授权额度:', ethers.formatUnits(newAllowance, 18));
}

main().catch(console.error);
