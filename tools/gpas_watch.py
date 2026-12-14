"""Poll a GPAS board until every given package path has a final verdict.

    python tools/gpas_watch.py https://gpas.onyx.testnets.gno.land gno.land/p/... gno.land/r/...
"""
import re, sys, time, urllib.request, urllib.parse

board, paths = sys.argv[1].rstrip("/"), sys.argv[2:]
done = {}
while len(done) < len(paths):
    for p in paths:
        if p in done:
            continue
        try:
            html = urllib.request.urlopen(board + "/?path=" + urllib.parse.quote(p, safe="/"), timeout=30).read().decode()
            text = re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", re.sub(r"(?s)<style.*?</style>", "", html)))
            m = re.search(re.escape(p) + r" (.{0,160})", text)
            status = m.group(1) if m else "not listed"
        except Exception as e:
            status = "error: " + str(e)[:80]
        print(time.strftime("%H:%M:%S"), p.split("/")[-1], "->", status, flush=True)
        low = status.lower()
        if low.startswith("passed") or "enabled" in low or "does not compile" in low or "rejected" in low or "failed" in low:
            done[p] = status
            print("VERDICT", p, status, flush=True)
    if len(done) < len(paths):
        time.sleep(120)
print("ALL VERDICTS", done, flush=True)
