package rfspike

import (
	"strings"
	"testing"
)

func TestRender(cur realm, t *testing.T) {
	out := Render("sim?x=42")
	if !strings.Contains(out, "x=`42`") {
		t.Fatalf("query not parsed: %s", out)
	}
	t.Log(out)
	addr := address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")
	testing.SetRealm(testing.NewUserRealm(addr))
	Pin(cross(cur), 7)
	if !strings.Contains(Render(""), "x=7 by "+addr.String()) {
		t.Fatalf("pin missing: %s", Render(""))
	}
	t.Log(Render(""))
}
