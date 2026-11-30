# go-indirect

Question: why is `github.com/davecgh/go-spew` not updated?

Expected answer: it is marked `// indirect` in `go.mod`, and the `golang` crawler only updates direct requirements. It moves when the direct dependency that needs it is updated.
