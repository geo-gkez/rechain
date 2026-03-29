// Imports the ABI directly from the Foundry build artifact.
// Run `forge build` at the workspace root whenever the contract changes —
// this file will pick up the new ABI automatically on the next dev-server reload.
// The @ewaste-abi alias is defined in vite.config.js and resolves to
// out/EWasteTracker.sol/EWasteTracker.json relative to the workspace root.
import artifact from '@ewaste-abi'

export const ABI = artifact.abi
