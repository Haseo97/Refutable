package rfspike

import (
	"chain"
	"chain/runtime"
	"strconv"
	"strings"

	"gno.land/p/moul/realmpath/v0"
	"gno.land/p/nt/svg/v0"
	"gno.land/p/nt/ufmt/v0"
)

var pins []string

// Pin is a crossing function: stores a note and emits an event.
func Pin(cur realm, x int) {
	caller := cur.Previous().Address()
	h := runtime.ChainHeight()
	pins = append(pins, ufmt.Sprintf("x=%d by %s at height %d", x, caller.String(), h))
	chain.Emit("Pinned", "x", strconv.Itoa(x), "by", caller.String())
}

func Render(path string) string {
	req := realmpath.Parse(path)
	var sb strings.Builder
	sb.WriteString("# Spike\n\n")
	sb.WriteString("raw path: `" + path + "`\n\n")
	sb.WriteString("req.Path: `" + req.Path + "`  x=`" + req.Query.Get("x") + "`\n\n")
	for _, p := range pins {
		sb.WriteString("- PIN: " + p + "\n")
	}
	x, _ := strconv.Atoi(req.Query.Get("x"))
	c := svg.NewCanvas(200, 60).WithViewBox(0, 0, 200, 60)
	c.Append(svg.NewRectangle(0, 0, 200, 60, "#eee"), svg.NewRectangle(0, 10, x, 40, "steelblue"))
	sb.WriteString("\n" + c.Render("bar") + "\n")
	sb.WriteString("\n[sim x=150](:sim?x=150)\n")
	return sb.String()
}
