const { ethers } = require('ethers');
require('dotenv').config();

async function main() {
    const provider = new ethers.JsonRpcProvider(process.env.BSC_RPC);
    const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);
    
    console.log('钱包地址:', wallet.address);
    
    // 代币合约地址
    const TOKEN_ADDRESS = '0xEc2867b38aAcb5906042f62aBF661436b7E18F3e';
    // 新兑换合约地址
    const EXCHANGE_CONTRACT = '0xDF6FB446045e287F3A486804cf3861665eDDeb4c';
    
    const abi = [
        'function transfer(address to, uint256 amount) returns (bool)',
        'function balanceOf(address) view returns (uint256)'
    ];
    
    const tokenContract = new ethers.Contract(TOKEN_ADDRESS, abi, wallet);
    
    // 查询当前余额
    const balance = await tokenContract.balanceOf(wallet.address);
    console.log('钱包代币余额:', ethers.formatUnits(balance, 18));
    
    const contractBalance = await tokenContract.balanceOf(EXCHANGE_CONTRACT);
    console.log('合约代币余额:', ethers.formatUnits(contractBalance, 18));
    
    // 转入1000万代币到合约（可修改数量）
    const depositAmount = ethers.parseUnits('10000000', 18); // 1000万
    
    console.log('\n准备转入', ethers.formatUnits(depositAmount, 18), '代币到合约...');
    
    const tx = await tokenContract.transfer(EXCHANGE_CONTRACT, depositAmount);
    console.log('交易哈希:', tx.hash);
    console.log('等待确认...');
    
    await tx.wait();
    
    // 再次查询
    const newContractBalance = await tokenContract.balanceOf(EXCHANGE_CONTRACT);
    console.log('\n转入成功！');
    console.log('合约代币余额:', ethers.formatUnits(newContractBalance, 18));
}

main().catch(console.error);
