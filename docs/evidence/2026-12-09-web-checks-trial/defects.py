# Injects one defect at a time into the trial project, runs tool/checks, records
# which step stopped it, and restores the clean commit. Usage: python3 -I defects.py DIR
import os, re, subprocess, sys, time
d = sys.argv[1]
def sh(c, **k): return subprocess.run(c, shell=True, cwd=d, capture_output=True, text=True, **k)
def edit(path, old, new):
    p = os.path.join(d, path); s = open(p).read()
    assert old in s, (path, old); open(p, 'w').write(s.replace(old, new, 1))
def append(path, text): open(os.path.join(d, path), 'a').write(text)

D = [
 ("unused module in go.mod", lambda: sh("go get github.com/google/uuid@v1.6.0")),
 ("vendored htmx changed", lambda: append("static/htmx.min.js", "\n")),
 ("templ edited, not regenerated", lambda: edit("notes.templ", "Notes</h1>", "My notes</h1>")),
 ("new Tailwind class, CSS not rebuilt", lambda: (edit("notes.templ", 'class="text-xl font-bold"', 'class="text-2xl font-bold"'), sh("templ generate"))),
 ("unformatted Go", lambda: edit("server.go", "const maxTitle = 200", "const maxTitle    = 200")),
 ("ignored error", lambda: edit("server.go", "list, err := notes.List(r.Context())", "list, _ := notes.List(r.Context())\n\t\tvar err error")),
 ("command built from input", lambda: (edit("server.go", '"log"', '"log"\n\t"os/exec"'), edit("server.go", 'title := r.PostFormValue("title")', 'title := r.PostFormValue("title")\n\t\t_ = exec.CommandContext(r.Context(), "sh", "-c", title).Run()'))),
 ("outbound request without context", lambda: edit("store.go", 'req, err := http.NewRequestWithContext(ctx, http.MethodGet, r.base+"/notes", nil)', 'req, err := http.NewRequest(http.MethodGet, r.base+"/notes", nil)')),
 ("over-complex function", lambda: edit("store.go", "func (m *memory) Add(", "func busy(a, b, c, d, e, f int) int {\n\tif a > 0 {\n\t\tif b > 0 {\n\t\t\tif c > 0 {\n\t\t\t\tif d > 0 {\n\t\t\t\t\tif e > 0 {\n\t\t\t\t\t\tif f > 0 {\n\t\t\t\t\t\t\treturn 1\n\t\t\t\t\t\t}\n\t\t\t\t\t}\n\t\t\t\t}\n\t\t\t}\n\t\t}\n\t}\n\tif a > 1 || b > 1 || c > 1 || d > 1 || e > 1 || f > 1 {\n\t\treturn 2\n\t}\n\treturn 0\n}\n\nvar _ = busy\n\nfunc (m *memory) Add(")),
 ("unused function", lambda: append("store.go", "\nfunc unusedHelper() int { return 1 }\n")),
 ("data race (lock removed)", lambda: (edit("store.go", "func (m *memory) Add(_ context.Context, title string) (Note, error) {\n\tm.mu.Lock()\n\tdefer m.mu.Unlock()", "func (m *memory) Add(_ context.Context, title string) (Note, error) {"), append("server_test.go", "\nfunc TestConcurrentAdds(t *testing.T) {\n\tt.Parallel()\n\tm := &memory{}\n\tdone := make(chan struct{})\n\tfor range 8 {\n\t\tgo func() { _, _ = m.Add(t.Context(), \"x\"); done <- struct{}{} }()\n\t}\n\tfor range 8 {\n\t\t<-done\n\t}\n}\n"))),
 ("unescaped title (XSS)", lambda: edit("notes.templ", "{ n.Title }</li>", "@templ.Raw(n.Title)</li>")),
 ("CSRF protection removed", lambda: edit("server.go", "return http.NewCrossOriginProtection().Handler(mux)", "return mux")),
 ("input without a label", lambda: edit("notes.templ", '<label for="title">Title</label>', '')),
 ("form posts to the wrong path", lambda: edit("notes.templ", 'hx-post="/notes"', 'hx-post="/note"')),
 ("title length counted in bytes", lambda: edit("server.go", "utf8.RuneCountInString(title) > maxTitle", "len(title) > maxTitle && utf8.ValidString(title)")),
 ("off-by-one in the length limit", lambda: edit("server.go", "utf8.RuneCountInString(title) > maxTitle", "utf8.RuneCountInString(title) >= maxTitle")),
 ("untested branch", lambda: edit("server.go", '\t\tnote, err := notes.Add(r.Context(), title)', '\t\tif title == "admin" {\n\t\t\thttp.Error(w, "reserved", http.StatusConflict)\n\t\t\treturn\n\t\t}\n\t\tnote, err := notes.Add(r.Context(), title)')),
 ("known-vulnerable dependency in use", lambda: (sh("go get golang.org/x/text@v0.3.7"), edit("server.go", '"log"', '"log"\n\n\t"golang.org/x/text/language"'), edit("server.go", 'title := r.PostFormValue("title")', 'title := r.PostFormValue("title")\n\t\t_, _, _ = language.ParseAcceptLanguage(r.Header.Get("Accept-Language"))'), sh("go mod tidy"))),
 ("AGPL dependency shipped", lambda: (sh("go get github.com/minio/pkg/v3@v3.11.0"), edit("server.go", '"log"', '"log"\n\n\t"github.com/minio/pkg/v3/wildcard"'), edit("server.go", 'title := r.PostFormValue("title")', 'title := r.PostFormValue("title")\n\t\t_ = wildcard.Match("*", title)'), sh("go mod tidy"))),
]
only = sys.argv[2:] 
for name, inject in D:
    if only and not any(o in name for o in only): continue
    sh("git reset -q --hard && git clean -qfdx -e cover.out")
    inject()
    if D.index((name, inject)) >= 5:  # a developer regenerates and formats before checking
        sh("templ generate && tailwindcss -i input.css -o static/app.css --minify && golangci-lint fmt ./... && templ fmt .")
    t = time.time(); r = sh("tool/checks"); dt = time.time() - t
    steps = re.findall(r"^==> (.*)$", r.stdout, re.M)
    print(f"{name:42} | {'CAUGHT' if r.returncode else 'MISSED'} | {steps[-1][:45] if r.returncode else '-'} | {dt:.0f}s", flush=True)
sh("git reset -q --hard && git clean -qfdx")
