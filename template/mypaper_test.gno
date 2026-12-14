package mypaper

import (
	"strings"
	"testing"
)

func TestTemplate(cur realm, t *testing.T) {
	if !strings.Contains(Render(""), "✅ **HOLDS**") {
		t.Fatal(Render(""))
	}
	if !strings.Contains(Render("sim?apr=30&stake=90"), "❌ **BROKEN**") {
		t.Fatal(Render("sim?apr=30&stake=90"))
	}
	testing.SetRealm(testing.NewUserRealm(address("g159qyfy0ymvqgtuu6zqamhs4qjr4qne0hf979yr")))
	SubmitCounterExample(cross(cur), "S1", "apr=30&stake=90")
	if !strings.HasPrefix(Render(""), "> [!CAUTION] 1 claim in this paper has") {
		t.Fatal(Render(""))
	}
}
