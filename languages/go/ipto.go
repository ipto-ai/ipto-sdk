// Package ipto runs the installed ipto-network CLI.
package ipto

import (
	"context"
	"encoding/json"
	"fmt"
	"os/exec"
	"strings"
)

// Client's zero value looks up ipto-network on PATH.
type Client struct {
	Executable string
}

func (c Client) run(ctx context.Context, action string, args ...string) (json.RawMessage, error) {
	bin := c.Executable
	if bin == "" {
		bin = "ipto-network"
	}
	out, err := exec.CommandContext(ctx, bin, append([]string{action}, args...)...).Output()
	if err != nil {
		if ctx.Err() != nil {
			return nil, ctx.Err()
		}
		if exit, ok := err.(*exec.ExitError); ok {
			return nil, fmt.Errorf("%s %s: %w: %s", bin, action, err, strings.TrimSpace(string(exit.Stderr)))
		}
		return nil, fmt.Errorf("%s %s: %w", bin, action, err)
	}
	if !json.Valid(out) {
		return nil, fmt.Errorf("%s %s: invalid JSON on stdout", bin, action)
	}
	return out, nil
}

func (c Client) write(ctx context.Context, action string, confirm []bool, args ...string) (json.RawMessage, error) {
	if len(confirm) > 1 {
		return nil, fmt.Errorf("%s: expected at most one confirmation", action)
	}
	if len(confirm) == 1 && confirm[0] {
		args = append(args, "--confirm")
	}
	return c.run(ctx, action, args...)
}

func (c Client) Me(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "me")
}

func (c Client) Profile(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "profile")
}

func (c Client) Listings(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "listings")
}

func (c Client) Requests(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "requests")
}

func (c Client) Request(ctx context.Context, id string) (json.RawMessage, error) {
	return c.run(ctx, "request", id)
}

func (c Client) Responses(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "responses")
}

func (c Client) Drives(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "drives")
}

func (c Client) Offers(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "offers")
}

func (c Client) Orders(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "orders")
}

func (c Client) Draft(ctx context.Context, file string, confirm ...bool) (json.RawMessage, error) {
	return c.write(ctx, "draft", confirm, file)
}

func (c Client) Submit(ctx context.Context, id, updatedAt string, confirm ...bool) (json.RawMessage, error) {
	return c.write(ctx, "submit", confirm, id, "--updated-at", updatedAt)
}

func (c Client) Respond(ctx context.Context, id, file string, confirm ...bool) (json.RawMessage, error) {
	return c.write(ctx, "respond", confirm, id, file)
}

func (c Client) Logout(ctx context.Context) (json.RawMessage, error) {
	return c.run(ctx, "logout")
}
