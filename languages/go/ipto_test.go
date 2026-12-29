package ipto

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"reflect"
	"strings"
	"testing"
)

func TestMain(m *testing.M) {
	switch os.Getenv("IPTO_GO_TEST_CHILD") {
	case "echo":
		json.NewEncoder(os.Stdout).Encode(append(os.Args[1:], os.Getenv("IPTO_NETWORK_ENV")))
		return
	case "fail":
		fmt.Fprintln(os.Stderr, "offline")
		os.Exit(7)
	case "invalid":
		fmt.Println("oops")
		return
	}
	os.Exit(m.Run())
}

func TestCommands(t *testing.T) {
	t.Setenv("IPTO_GO_TEST_CHILD", "echo")
	t.Setenv("IPTO_NETWORK_ENV", "test")
	c := Client{Executable: os.Args[0]}
	ctx := context.Background()
	check := func(want ...string) func(json.RawMessage, error) {
		return func(out json.RawMessage, err error) {
			t.Helper()
			var got []string
			if err != nil || json.Unmarshal(out, &got) != nil || !reflect.DeepEqual(got, append(want, "test")) {
				t.Fatalf("%v: got %s, %v", want, out, err)
			}
		}
	}
	const file = "my $metadata; 1.json"
	check("me")(c.Me(ctx))
	check("profile")(c.Profile(ctx))
	check("listings")(c.Listings(ctx))
	check("requests")(c.Requests(ctx))
	check("request", "id")(c.Request(ctx, "id"))
	check("responses")(c.Responses(ctx))
	check("drives")(c.Drives(ctx))
	check("offers")(c.Offers(ctx))
	check("orders")(c.Orders(ctx))
	check("draft", file)(c.Draft(ctx, file))
	check("draft", file, "--confirm")(c.Draft(ctx, file, true))
	check("submit", "id", "--updated-at", "a b")(c.Submit(ctx, "id", "a b", false))
	check("submit", "id", "--updated-at", "a b", "--confirm")(c.Submit(ctx, "id", "a b", true))
	check("respond", "id", file)(c.Respond(ctx, "id", file))
	check("respond", "id", file, "--confirm")(c.Respond(ctx, "id", file, true))
	check("logout")(c.Logout(ctx))
	for mode, message := range map[string]string{"fail": "offline", "invalid": "JSON"} {
		t.Setenv("IPTO_GO_TEST_CHILD", mode)
		if _, err := c.Me(ctx); err == nil || !strings.Contains(err.Error(), message) {
			t.Fatalf("%s: %v", mode, err)
		}
	}
}
