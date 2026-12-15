# Refutable

**Papers that can be proven wrong, on chain.**

Research papers, governance proposals and tokenomics docs ship as static PDFs. Their charts hold under the author's assumptions, and nobody can check what happens under any others. Refutable turns a paper into a [Gno.land](https://gno.land) realm:

- The paper is the realm's `Render()`. Every table and chart is computed live from the model code, which sits on chain next to it.
- Readers stress-test the model from the URL: `…/treasury:sim?churn=10&grants=250` re-renders the whole paper under those assumptions.
- When a reader finds assumptions inside the author's declared domain that break a claim, they call `SubmitCounterExample`. The realm **re-runs the model itself**, checks that the claim really fails, and pins a warning to the top of the paper, crediting the submitter. No human judge is involved. Nobody can remove it, including the author, who can only append a response.

## Live deployment

**Mainnet (`gnoland-1`):** [the paper](https://gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury) · [a breaking stress-test](https://gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury:sim?churn=10&grants=250) · [sensitivity map](https://gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury:map) · [counter-examples](https://gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury:counterexamples) · [model code](https://gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury$source&file=model.gno)

Both packages went live on 2026-12-15 through the mainnet package approver (framework submitted at block 2301383, paper at 2301385). The paper holds one real counter-example: C1 with `churn=10&grants=250`, submitted from a second key at block 2303246 (tx `tfUgHxHhBk1tcM7oJCUcuPPvSYz0b4oo3mvZL8PV7GQ=`), so its warning banner is visible.

An earlier build also runs on the Onyx testnet ([paper](https://onyx.testnets.gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury)); see [Changes since the Onyx build](#changes-since-the-onyx-build).

| Package | Path |
|---|---|
| Framework (pure package) | `gno.land/p/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable` |
| Treasury paper (realm) | `gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury` |

## The flagship paper: can a community treasury survive 36 months?

A protocol treasury holds 40M of its own tokens ($10.0M at $0.25). It pays a fixed dollar grant budget every month by selling tokens and earns a fee on its users' volume. Users grow and churn, emissions dilute the token, and the price follows user growth. The author claims, **for every assumption inside the declared domain**:

| | Claim | Author's defaults | How hard to break |
|---|---|---|---|
| C1 | The treasury pays its grants every month for at least 36 months | holds | two parameters, e.g. `churn=10&grants=250` (empty in month 33) |
| C2 | Its dollar value never falls below 20% of the start in year 1 | holds | no single parameter does it, it takes a combination |
| C3 | In month 24, fees alone cover the grant budget | holds | one parameter, e.g. `fee=10` |

Readers can change six parameters, each with a declared domain: `growth` 0–15 %/mo, `churn` 0–12 %/mo, `inflation` 0–40 %/yr, `fee` 5–100 bps, `grants` 50–400 k$/mo and `elasticity` 0–10. The model equations are on the paper's home page and in [`r/treasury/model.gno`](r/treasury/model.gno).

### Pages

| Path | What it shows |
|---|---|
| `:` (home) | Abstract, claims with live status, charts and tables at the author's assumptions, model, declared domain, example stress-tests |
| `:sim?k=v&…` | The paper recomputed with your parameters: verdict per claim next to the author's, the diff, charts with both runs, nudge links for every parameter, and a ready-made transaction if a claim breaks |
| `:map?k=v&…` | Sensitivity map: each parameter swept over its whole domain around a point, each cell a full simulation colored by which claims survive, and clickable |
| `:counterexamples?page=N` | Every verified counter-example with author responses, 20 per page |
| `$source&file=model.gno` | The model code, via gnoweb's source view |

Bad input never breaks a page. Out-of-domain values are clamped, off-grid values rounded and unknown keys ignored, and each adjustment is shown as a warning.

## Submit a counter-example

When a stress-test breaks a claim, the `:sim` page shows a wallet link and a gnokey command, for example:

```sh
gnokey maketx call -pkgpath "gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury" \
  -func SubmitCounterExample -args "C1" -args "churn=10&grants=250" \
  -gas-fee 100000ugnot -gas-wanted 40000000 -broadcast \
  -chainid gnoland-1 -remote https://rpc.gno.land:443 YOUR_KEY
```

`SubmitCounterExample(claimID, params)`:

1. parses `params` strictly: unknown keys, non-integers, off-step values and anything outside the declared domain are rejected;
2. re-runs the simulation and the claim's check on chain;
3. rejects the call if the claim actually holds, or if the same claim and parameter set (in canonical form) is already recorded;
4. otherwise stores `{claim, params, submitter, block height, failing month, detail}` and emits a `CounterExample` event.

Missing keys take the author's defaults. Claim IDs are case-insensitive.

To test a candidate for free before paying, query `Check`:

```sh
gnokey query vm/qeval -remote https://rpc.gno.land:443 \
  -data 'gno.land/r/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable/treasury.Check("C1","churn=10&grants=250")'
```

It returns `(valid, holds, detail)`. The first build on Onyx returns `(holds, detail)`.

Every `:sim` page that breaks a claim prints this query next to the transaction, filled in, so readers can verify before paying.

The author can call `RespondToCounterExample(index, text)` to append a plain-text response (at most 8 per entry, 600 bytes each). Responses are escaped (markdown, `$` math, HTML entities) and stripped of control and bidirectional-override characters, so they cannot restyle, hide or disguise anything. No function edits or deletes an entry.

## Architecture

```mermaid
flowchart TB
    reader([Reader]) -- "gnoweb URL<br/>:sim?churn=10&grants=250" --> render
    challenger([Challenger]) -- "MsgCall<br/>SubmitCounterExample" --> submit
    author([Author]) -- "MsgCall<br/>RespondToCounterExample" --> respond

    subgraph realm["r/…/refutable/treasury (the paper)"]
        render["Render(path)<br/>home · sim · map · counterexamples"]
        submit[SubmitCounterExample]
        respond[RespondToCounterExample]
        model["Model<br/>Params · Simulate · Claims"]
        book[("Book<br/>append-only ledger")]
    end

    subgraph pkg["p/…/refutable (the framework)"]
        parse["ParseLenient / ParseStrict"]
        run["Run · Evaluate<br/>bounds + MulDiv"]
        ledger["Book.Submit<br/>re-run, verify, dedupe"]
        ui["Banner · Chart (SVG) · tables"]
    end

    render --> parse --> run --> model
    render --> ui
    submit --> ledger --> run
    ledger --> book
    respond --> book
    ui -. reads .-> book
```

The framework knows nothing about treasuries. A paper implements one interface:

```go
type Model interface {
    Params() []ParamSpec       // keys, labels, units, default, declared domain [Min, Max], step
    Simulate(p Params) Result  // deterministic; a few time series of at most 120 steps
    Claims() []Claim           // ID, statement, Check(Result) Verdict
}
```

### Why Gno

- **The paper and its proof are the same object.** The text, the model and the verdicts all come from one realm, and gnoweb's source view shows the exact code that produced every number.
- **Markdown is the interface.** There's no frontend to trust or keep alive: `Render` returns the paper, and gnoweb displays it, SVG charts included.
- **Query strings are the API.** Every stress-test is a shareable URL, computed by the chain's free read-only `qrender`.
- **Verification is native.** Accepting a counter-example is a deterministic re-execution inside the VM, not an oracle, a vote or a moderator.

## Write your own paper

[`template/`](template/) is a complete paper (a staking-dilution claim) in about 70 lines, with a passing test. The essential parts:

```go
var specs = []rf.ParamSpec{
	{Key: "apr", Label: "Staking APR", Unit: "%", Default: 12, Min: 0, Max: 40, Step: 1},
	{Key: "stake", Label: "Share staked", Unit: "%", Default: 60, Min: 10, Max: 90, Step: 5},
}

type model struct{}

func (model) Params() []rf.ParamSpec { return specs }
func (model) Simulate(p rf.Params) rf.Result { /* integer math, rf.MulDiv */ }
func (model) Claims() []rf.Claim { /* each with Check(r) rf.Verdict */ }

var book = rf.NewBook()

func SubmitCounterExample(cur realm, claimID, params string) {
	book.Submit(model{}, claimID, params, cur.Previous().Address(), runtime.ChainHeight())
}

func Render(path string) string {
	_, query, _ := strings.Cut(path, "?")
	p, _ := rf.ParseLenient(specs, query)
	r, verdicts := rf.Evaluate(model{}, p)
	// rf.Banner, rf.ParamsTable, rf.Badge, rf.SeriesTable, rf.Chart{…}.Markdown()
}
```

## Design decisions

- **Integer fixed-point, no floats.** USD is in whole dollars, prices in micro-dollars, rates in basis points. The GnoVM implements floats in software (`gnovm/pkg/gnolang/internal/softfloat`), so they would be deterministic too. Integers keep gas low and make thresholds exact and reproducible off-chain. Every multiplication goes through `rf.MulDiv`, which panics on overflow instead of wrapping.
- **An independent reference model.** [`tools/model_reference.py`](tools/model_reference.py) re-implements the treasury model in Python with Go's truncating division. The Gno tests assert its exact numbers (e.g. month-48 treasury value $21,206,848).
- **Strict for transactions, lenient for reading.** A counter-example must be exactly inside the domain. A URL never errors.
- **Canonical dedupe.** `grants=250&churn=10` and `churn=10&grants=250&growth=6` are the same counter-example.
- **Spam resistance.** Each counter-example locks the submitter's own storage deposit. The cap is 200 per claim, so flooding one claim can never block another.
- **Constant-cost writes.** Entries are stored in 32-entry chunks and per-claim stats are indexed, so a submission's cost doesn't grow with the ledger.

## Limits

| Bound | Value |
|---|---|
| Parameters per model | 16 |
| Simulation steps | 120 (the treasury paper uses 48) |
| Series per result | 12 |
| Parameter query string | 512 bytes |
| Counter-examples per claim | 200 |
| Author responses | 8 per entry, 600 bytes each |

Measured costs on gno v1.9.0, the version mainnet runs since block 2300800:

- `SubmitCounterExample` uses ~14–18M gas. Storage is ~3.5 KB for a further entry on a claim (≈0.35 GNOT deposit at 100 ugnot/byte), ~6.3 KB for a claim's first entry and ~9.3 KB for the very first entry, which creates the ledger chunk.
- Rendering costs ~0.1B gas for the home and `:sim` pages and ~0.55–0.73B for `:map`, against a 3B gas budget per query.
- Deploying stores 37.8 KB (framework) + 45.7 KB (paper), about 8.4 GNOT of deposit. Mainnet simulation: 61M + 51M gas.

## Tests

```sh
gno test ./p/refutable ./r/treasury ./template   # run from the repo root (gnowork.toml)
python tools/model_reference.py churn=10 grants=250
```

There are 12 framework tests, 12 paper tests and 1 template test. They cover:

- parameter parsing: valid, invalid, out of domain, defaults, deterministic errors;
- determinism, and an exact match against the reference model;
- each claim at the defaults (holds) and at known breaking points;
- `SubmitCounterExample`: accepts a real break, rejects a holding claim, out-of-domain input, unknown claims and duplicates;
- append-only guarantees, including copies that can't mutate the ledger;
- the per-claim cap, pagination, and author-only responses;
- snapshot checks of every render path;
- rendering at all 64 corners of the domain, plus hostile URLs.

## Changes since the Onyx build

The packages on Onyx are the first build. Gno packages are immutable, so these fixes ship with the mainnet deploy:

- per-claim cap instead of a global one;
- chunked ledger storage (submission cost no longer grows with the ledger);
- paginated counter-example list;
- `Check` returns `(valid, holds, detail)`;
- case-insensitive claim IDs;
- deterministic parse errors;
- grammar of the warning banner;
- gno v1.9.0: `$` escaped in user text (gnoweb now renders `$…$` as math), control and bidi characters stripped;
- a free `Check` query printed next to every counter-example transaction;
- the home page's "open problem" (C2) turns into a credit once C2 falls on chain.

## Known limitations

- **The domain is the author's choice.** A claim can only be refuted inside the ranges the author declared, so a narrow domain makes a claim easy to defend. The domain is shown in every paper, and readers should judge it.
- **The model is the author's choice too.** Refutable proves that a claim follows (or doesn't) from the published model, not that the model describes reality.
- **Front-running.** A pending counter-example is visible in the mempool, and someone could resubmit it first and take the credit.
- **No bounties yet.** Escrowing GNOT on a claim, paid to the first verified counter-example, is designed but not built.

## Repository layout

```
p/refutable/       framework: params, model runner, ledger, render helpers, tests
r/treasury/        the treasury paper: model, realm functions, render, tests
template/          a minimal paper to copy
tools/             reference model (Python), GPAS status watcher
spikes/            phase-0 notes: Render query strings, crossing calls, SVG on gnoweb
```
