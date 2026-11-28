// StreamPay frontend config — testnet addresses.
// tUSD8 is the deployed test stablecoin (verified in docs/scoping.md).
// StreamPay address stays null until the contract is deployed.
const CONFIG = {
  chain: { id: 44005, name: "Aevum Testnet", rpc: "https://rpc-test.qday.info" },
  explorer: "https://explorer-test.qday.info",
  faucet: "https://faucet.qday.info",
  contracts: {
    // TODO: fill in after testnet deploy.
    streamPay: null,
    tusd8: "0x456569838f1d43009A91ebA4263147Afd7233483",
  },
};
