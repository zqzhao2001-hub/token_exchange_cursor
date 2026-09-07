const { ethers } = require('ethers');
const fs = require('fs');
const path = require('path');
const solc = require('solc');
require('dotenv').config();

async function main() {
    console.log('开始部署...\n');
    
    // 连接BSC主网
    const provider = new ethers.JsonRpcProvider(process.env.BSC_RPC);
    const wallet = new ethers.Wallet(process.env.PRIVATE_KEY, provider);
    
    console.log('部署地址:', wallet.address);
    
    // 检查余额
    const balance = await provider.getBalance(wallet.address);
    console.log('BNB余额:', ethers.formatEther(balance), 'BNB\n');
    
    if (balance === 0n) {
        console.log('错误: 账户没有BNB，无法支付gas费');
        return;
    }
    
    // 读取合约源码
    const contractPath = path.join(__dirname, '../contracts/TokenExchangeV2.sol');
    const source = fs.readFileSync(contractPath, 'utf8');
    
    // 编译合约
    console.log('编译合约...');
    const input = {
        language: 'Solidity',
        sources: {
            'TokenExchangeV2.sol': { content: source }
        },
        settings: {
            optimizer: { enabled: true, runs: 200 },
            outputSelection: {
                '*': { '*': ['abi', 'evm.bytecode'] }
            }
        }
    };
    
    const output = JSON.parse(solc.compile(JSON.stringify(input)));
    
    if (output.errors) {
        const errors = output.errors.filter(e => e.severity === 'error');
        if (errors.length > 0) {
            console.log('编译错误:');
            errors.forEach(e => console.log(e.formattedMessage));
            return;
        }
    }
    
    const contract = output.contracts['TokenExchangeV2.sol']['TokenExchangeV2'];
    const abi = contract.abi;
    const bytecode = contract.evm.bytecode.object;
    
    console.log('编译成功\n');
    
    // 部署合约
    console.log('部署合约...');
    const factory = new ethers.ContractFactory(abi, bytecode, wallet);
    
    const deployTx = await factory.deploy();
    console.log('交易哈希:', deployTx.deploymentTransaction().hash);
    console.log('等待确认...\n');
    
    await deployTx.waitForDeployment();
    const contractAddress = await deployTx.getAddress();
    
    console.log('========================================');
    console.log('部署成功!');
    console.log('合约地址:', contractAddress);
    console.log('========================================\n');
    
    console.log('下一步:');
    console.log('1. 将合约地址填入 frontend/index.html 第145行');
    console.log('2. 用 0x125f1bd7350828111ebcda7960d843d7863770c1 地址');
    console.log('   调用代币合约approve，授权代币给此合约');
    
    // 保存ABI
    fs.writeFileSync(
        path.join(__dirname, '../frontend/abi.json'),
        JSON.stringify(abi, null, 2)
    );
    console.log('\nABI已保存到 frontend/abi.json');
}

main().catch(console.error);
