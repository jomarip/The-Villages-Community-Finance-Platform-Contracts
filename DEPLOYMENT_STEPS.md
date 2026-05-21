# Deployment Steps for Bardock Testnet

## Current Status
✅ Modules compiled successfully
✅ Config profiles set up (default and testnet)
✅ Contract address: `0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8`

## Upgraded contracts (Open/Demo mode)

The current testnet account already has an **older** version of the modules. The upgraded contracts (with `parameter_registry_addr`, open/demo parameters) change `CommunityConfig` and entry points, so they are **backward-incompatible**. The chain rejects in-place publish with:

`BACKWARD_INCOMPATIBLE_MODULE_UPDATE ... changed layout of struct CommunityConfig, changed parameter types of function register_community, update_community`

To deploy the **upgraded** contracts you must use a **new account address** (no existing villages_finance modules):

1. **Create and fund a new account** (or use a different existing account that has never published villages_finance).
2. **Set the new address** in `Move.toml` under `[addresses]` → `villages_finance = "0xNEW_ADDRESS"`.
3. **Add a new profile** in `.movement/config.yaml` (or `.aptos/config.yaml`) for that account with its private key and testnet URLs.
4. **Publish** (package is >60KB so override size check or use chunked publish):
   ```bash
   movement move publish \
     --named-addresses villages_finance=0xNEW_ADDRESS \
     --profile testnet \
     --override-size-check
   ```
5. **Initialize** using the compiled script and the **new** account as signer:
   ```bash
   movement move run-script \
     --compiled-script-path build/villages_finance/bytecode_scripts/initialize.mv \
     --profile testnet
   ```
6. **Update the frontend** `CONTRACT_ADDRESS` (and hub address) in `thevillage/src/lib/config.ts` to the new address so the app talks to the upgraded deployment.

To keep using the **old** deployment at `0x2144ec...`, do not publish the upgraded package to that address; keep the frontend pointing at it for the previous behavior.

## Step-by-Step Deployment (first-time or new address)

### Step 1: Check Account Balance

First, verify your account has testnet tokens for gas:

```bash
cd villages_finance

# Using Aptos CLI (if config is in .aptos/)
aptos account list --account 0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 --profile testnet

# OR using Movement CLI (if available)
movement account list --account 0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 --profile testnet
```

### Step 2: Fund Account (if needed)

If your account balance is low or zero, fund it from the faucet:

```bash
# Using Aptos CLI
aptos account fund-with-faucet --account 0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 --profile testnet

# OR using Movement CLI
movement account fund-with-faucet --account 0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 --profile testnet
```

### Step 3: Publish Modules

Publish all compiled modules to the blockchain:

```bash
# Using Aptos CLI
aptos move publish \
  --named-addresses villages_finance=0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 \
  --profile testnet

# OR using Movement CLI
movement move publish \
  --named-addresses villages_finance=0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 \
  --profile testnet
```

**Important:** The deployer account must match the address in `Move.toml` (`0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8`).

**Package size:** The upgraded package exceeds 60KB. Use `--override-size-check` or `--chunked-publish` if the default publish fails with a size error.

### Step 4: Verify Modules Published

Check that all modules are now on-chain:

```bash
# Using Aptos CLI
aptos account list --account 0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 --profile testnet | grep "::"

# OR using Movement CLI
movement account list --account 0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 --profile testnet
```

You should see all 16 modules listed (event_history, admin, batch_utils, compliance, etc.).

### Step 5: Initialize All Modules

Run the initialization script to set up all module resources:

```bash
# Using Aptos CLI
aptos move run-script \
  --compiled-script-path build/villages_finance/bytecode_scripts/initialize.mv \
  --profile testnet

# OR using Movement CLI
movement move run-script \
  --compiled-script-path build/villages_finance/bytecode_scripts/initialize.mv \
  --profile testnet
```

This will initialize:
- ✅ Admin module
- ✅ Members module
- ✅ Compliance module
- ✅ TimeBank module
- ✅ Investment Pool module
- ✅ Project Registry module
- ✅ Parameters module
- ✅ Fractional Asset module
- ✅ Registry Hub module
- ✅ Community Token (VCT)
- ✅ Time Token (timeDollar)
- ✅ Treasury
- ✅ Governance
- ✅ Rewards

### Step 6: Verify Initialization

Check that resources were created:

```bash
# Using Aptos CLI
aptos account list \
  --account 0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 \
  --profile testnet

# OR using Movement CLI
movement account list \
  --account 0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 \
  --profile testnet
```

Look for resources like:
- `AdminCapability`
- `MembershipRegistry`
- `ComplianceRegistry`
- `TimeBank`
- `PoolRegistry`
- `ProjectRegistry`
- `Treasury`
- `Governance`
- `RewardsPool`
- Token resources (VCT and timeDollar)

## Alternative: Initialize Missing Modules Only

If some modules are already initialized and you only need to initialize the missing ones:

```bash
# Using Aptos CLI
aptos move run-script \
  --compiled-script-path build/villages_finance/bytecode_scripts/initialize_missing.mv \
  --profile testnet

# OR using Movement CLI
movement move run-script \
  --compiled-script-path build/villages_finance/bytecode_scripts/initialize_missing.mv \
  --profile testnet
```

## Troubleshooting

### "Module not found" errors
- Ensure modules were published successfully (Step 3)
- Verify you're using the correct profile (`--profile testnet`)
- Check the RPC URL in config.yaml is correct

### "Insufficient balance" errors
- Fund your account from the faucet (Step 2)
- Check account balance: `aptos account list --account <ADDRESS> --profile testnet`

### "Already initialized" errors
- This is normal - initialization is idempotent
- Use `initialize_missing.mv` if you want to skip already-initialized modules

### Transaction failures
- Check transaction status in explorer: https://explorer.movementnetwork.xyz/?network=bardock+testnet
- Verify you're using the admin account (matches contract address)
- Ensure network is accessible (testnet.movementnetwork.xyz)

## Next Steps After Deployment

Once initialized, you can:

1. **Register a community:**
```bash
aptos move run-script \
  --compiled-script-path build/villages_finance/bytecode_scripts/register_community.mv \
  --profile testnet \
  --args address:0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8 \
  --args u64:1 \
  # ... (additional registry addresses)
```

2. **Register a member:**
```bash
aptos move run-script \
  --compiled-script-path build/villages_finance/bytecode_scripts/register_member.mv \
  --profile testnet \
  --args address:<MEMBER_ADDRESS> \
  --args u8:1
```

3. **Whitelist an address:**
```bash
aptos move run-script \
  --compiled-script-path build/villages_finance/bytecode_scripts/whitelist_address.mv \
  --profile testnet \
  --args address:<ADDRESS_TO_WHITELIST>
```

## Notes

- **Contract Address:** `0x16310a1d01085ecd5c1978539c4b303a183db68869b3c197ad51b84e012427a8`
- **Network:** Bardock Testnet (Movement Network)
- **RPC URL:** `https://testnet.movementnetwork.xyz/v1`
- **Faucet URL:** `https://faucet.testnet.movementnetwork.xyz/`
- **Initialization is idempotent:** Safe to run multiple times
- **Admin permissions:** Only the deployer (admin) can initialize modules
