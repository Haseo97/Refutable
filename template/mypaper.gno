package mypaper

import (
	"chain"
	"chain/runtime"
	"strings"

	rf "gno.land/p/g1us3r5d5k9vqw2hp0sq9yvzj48nm563mh8ctkch/refutable"
)

// 1. Declare the parameters readers may change, with their valid domain.
var specs = []rf.ParamSpec{
	{Key: "apr", Label: "Staking APR", Unit: "%", Default: 12, Min: 0, Max: 40, Step: 1},
	{Key: "stake", Label: "Share staked", Unit: "%", Default: 60, Min: 10, Max: 90, Step: 5},
}

// 2. Implement the model: deterministic, integers only.
type model struct{}

func (model) Params() []rf.ParamSpec { return specs }

func (model) Simulate(p rf.Params) rf.Result {
	supply := int64(1_000_000)
	var vals []int64
	for m := 1; m <= 24; m++ {
		staked := rf.MulDiv(supply, p.Get("stake"), 100)
		supply += rf.MulDiv(staked, p.Get("apr"), 1200) // monthly emissions
		vals = append(vals, supply)
	}
	return rf.Result{StepName: "month", Series: []rf.Series{{Key: "supply", Label: "Supply", Values: vals}}}
}

// 3. State claims that must hold everywhere in the domain.
func (model) Claims() []rf.Claim {
	return []rf.Claim{{
		ID: "S1", Title: "Bounded dilution",
		Statement: "Supply grows less than 25% in two years.",
		Check: func(r rf.Result) rf.Verdict {
			for i, v := range r.Values("supply") {
				if v >= 1_250_000 {
					return rf.Verdict{Step: i + 1, Detail: "supply +25% in month " + rf.FormatFixed(int64(i+1), 1, 0)}
				}
			}
			return rf.Verdict{Holds: true, Detail: "supply stays under +25%"}
		},
	}}
}

// 4. Wire the ledger: the framework re-runs and verifies every submission.
var book = rf.NewBook()

func SubmitCounterExample(cur realm, claimID, params string) {
	ce := book.Submit(model{}, claimID, params, cur.Previous().Address(), runtime.ChainHeight())
	chain.Emit("CounterExample", "claim", ce.ClaimID, "params", ce.Params)
}

// 5. Render the paper; ParseLenient never fails on reader input.
func Render(path string) string {
	_, query, _ := strings.Cut(path, "?")
	p, _ := rf.ParseLenient(specs, query)
	m := model{}
	r, vs := rf.Evaluate(m, p)
	out := rf.Banner(book, m, "/r/you/mypaper:sim?", "/r/you/mypaper:list")
	out += "# My paper\n\n" + rf.ParamsTable(p, true) + "\n"
	for i, c := range m.Claims() {
		out += "- **" + c.ID + "** " + c.Statement + " " + rf.Badge(vs[i], "month") + "\n"
	}
	chart := rf.Chart{Title: "Supply", StepName: "month", Lines: []rf.Line{{Label: "supply", Values: r.Values("supply"), Color: "#2563eb"}}}
	return out + "\n" + chart.Markdown()
}
