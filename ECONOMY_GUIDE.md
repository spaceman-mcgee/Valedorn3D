# Physical treasure and currency

The 3D branch previously had equipment ownership with no general loot inventory or wallet. `scripts/loot/ledger.gd` now owns all physical coin balances, gemstone stacks, resolved source rewards and aggregate receipts. Existing equipment ownership stays with the equipment system.

Bronze, Silver and Gold are integer balances. 10 Bronze equals 1 Silver, and 10 Silver equals 1 Gold. The explicit `exchange()` service consumes exact inputs and leaves remainders. For future shops, `change_wallet()` validates every denomination before applying any mutation. It never makes automatic change. The 3D prototype has no banker or merchant UI. Gemstones retain the 2D stack limit of 49 and base value metadata of 14. No new rarity or price is assigned.

A pickup commits its inventory transfer and claim in the same ledger operation. A full bag leaves the pending reward in the scene. Save/load restores wallet, stacks, resolved sources and claims together. Older saves initialize an empty loot ledger. The debug treasure field creates an independent ledger, and practice claims never enter ordinary saves or Chronicle totals. The Chronicle's Legacy overview reads aggregated ordinary pickups and opened chests without adding individual timeline entries.
