

# Symbolic Execution (Halmos) Learnings

### 1. Fuzzing vs Symbolic Testing
*   Fuzzing (Foundry `testFuzz_`): Throws thousands of random concrete numbers (like `50` or `1,000`) and hopes to hit a bug. Mostly guessing.
*   Symbolic (Halmos `check_`): Uses Algebra. `amount` becomes symbol `X`. It evaluates equations to mathematically prove a property is true for *every single possible number in existence* simultaneously.

### 2. Preventing "Path Explosion"
Halmos unwinds `for` loops for every possible execution path. To prevent it from freezing while trying to evaluate $2^{256}$ loop iterations, always bound your symbolic variables using `vm.assume()` early in the test (e.g., `vm.assume(epochId <= 5)`).

### 3. Avoiding "Vacuous Truths"
If you don't constrain variables correctly or don't trigger the actual state-changing functions, Halmos might invent an abstract universe where the test passes for the wrong reasons (a "Vacuous Truth").
*   Fix: Explicitly build the timeline of state changes in your test containing symbolic variables (e.g. warp time, prank sender, call deposit function) so Halmos is forced to evaluate the exact logic paths over time.

### 4. Mutation Testing (How to trust a green `[PASS]`)
Never trust a passing formal verification test until you have successfully seen it fail.
1. Write the test -> `[PASS]`
2. Go into the smart contract and intentionally add a bug that violates your invariant (e.g. change `+= amount` to `+= (amount * 2)` to break the Fair Share invariant).
3. Run Halmos -> It MUST say `[FAIL]` and print a counterexample. If it still passes, your test logic is flawed and the solver is bypassing your bug.

### 5. Fixing `KeyError: 'ast'`
Halmos reads Foundry's Abstract Syntax Tree (AST) to build its equations. Foundry turns this off by default to save computing time. 
*   Fix: Add `ast = true` to your `foundry.toml` profile, or manually run `forge build --force --ast` before running `halmos`.

### 6. The 3 Phases of our "Fair Share" Test (Mutation Testing in Action)
We wanted to prove: `UserA + UserB <= TotalVaultPoints`.

Scenario 1: The Vacuous Truth (Test Passed, but was useless)
*   What we did: We wrote the test *without* passing `amountA` and `amountB`, and *without* calling `notifyTransfer()`. 
*   Result: `[PASS]`
*   Why: Because no state-changing functions were called, Halmos assumed variables were completely abstract. It invented a fictional universe where $0 + 0 \le 0$ and said it was true, completely bypassing the contract's actual deposit logic.

Scenario 2: The Bad Mutation (Test Passed, but the code was broken)
*   What we did: We added `amountA/B` to force the timeline. Then, we intentionally broke the contract logic by changing `shares += amount` to `shares -= amount`. 
*   Result: `[PASS]`
*   Why: Our invariant checks if the sum of the parts is $\le$ the whole. By *subtracting* the user's shares (making them smaller) while the Total Supply still went up (making it larger), the inequality $smaller + smaller \le LARGER$ remained mathematically true. The solver couldn't break the assert, even though the code was broken!

Scenario 3: The Good Mutation (Test Failed, proving the test works!)
*   What we did: We changed the broken code to `shares += (amount * 2)`. This inflated the user's points without inflating the total supply.
*   Result: `[FAIL]` (Counterexample printed)
*   Why: The math equation became $LARGE + LARGE \le smaller$. Halmos immediately realized the universe was broken and spat out the exact hexadecimal values for `amountA` and `amountB` that shattered the invariant. We successfully proved our test works and can now trust it when we revert the code back to safety.

