# 000: render-query spike (Phase 0)

Question: on the mainnet toolchain (v1.8.1), does gnoweb pass `:sim?x=1` to `Render`,
does a crossing call + event work, and does an SVG `data:` chart render?

## Verdict: VALIDATED

### What worked
- `gno version` = v1.8.1 = mainnet's current release (misc/deployments/mainnet.gno.land/UPGRADES.md, branch chain/mainnet).
- gnoweb `GET /r/dev/rfspike:sim?x=150` → `Render("sim?x=150")`; `p/moul/realmpath/v0.Parse` splits path/query.
- Crossing function `func Pin(cur realm, x int)`; caller = `cur.Previous().Address()`; height = `chain/runtime.ChainHeight()`;
  `chain.Emit` events show in tx receipt. Pattern from examples/gno.land/r/gnoland/boards2/v0/public.gno.
- Tests: `func TestX(cur realm, t *testing.T)` + `Fn(cross(cur), ...)` + `testing.SetRealm(testing.NewUserRealm(addr))`
  (examples/.../counter test; gnovm/tests/stdlibs/testing/context_testing.gno). NOTE docs/resources/gno-testing.md still shows stale `Increment(cross)`.
- `p/nt/svg/v0` `canvas.Render(alt)` → `![alt](data:image/svg+xml;base64,...)`, displayed by gnoweb (docs/users/explore-with-gnoweb.md "Images").
- gnokey maketx call against gnodev: OK, ~3.3M gas for a tiny call.

### Surprises
- Windows: two gno CLI bugs patched locally in ~/src/gno (pkgpath backslashes in modcache loader; nil deref in fileExists). Tooling only.
- `gno test` fetches /p deps from the chain domain RPC (mainnet) — so tests compile against what is really deployed.
- Floats are softfloat in the VM (gnovm/pkg/gnolang/internal/softfloat) → deterministic; we still use int64 fixed-point for gas + exact thresholds.

### Mainnet facts (queried from https://rpc.gno.land:443, chain id gnoland-1)
- code_submission_policy = inert; approver oracle status board: https://gpas.gno.land
- run_submitters = GovDAO T1 only → no MsgRun for us; use MsgCall.
- bank restricted_denoms = [] → transfers unlocked now.
- storage_price = 100ugnot/byte.
