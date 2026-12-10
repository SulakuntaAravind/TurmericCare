"""RAG faithfulness check for TurmericCare ("Ask the documents").

Step 1 (backend running):   python rag_faithfulness.py collect
    -> asks 16 fixed questions to http://localhost:8080/ask, keeps up to 30 answer statements,
       writes rag_check.csv (fill the 'label' column) and rag_raw.json.
Step 2 (after labelling):  python rag_faithfulness.py score
    -> prints the faithfulness numbers for the paper.

How to label each row (column 'label'):
    F = faithful        : everything the statement says is stated in the quote (same product, dose, timing, disease).
    P = partly faithful : main point is in the quote, but the statement adds or changes a detail (e.g. dose unit, timing, disease).
    U = unsupported     : the quote does not say this (or says something different).
Judge ONLY statement vs quote. The quote itself was already checked automatically to appear word-for-word
on the cited page. If you want, open the PDF at 'page' to see the context.
"""
import csv, json, math, sys, time
from pathlib import Path

SERVER = "http://localhost:8080"
QUESTIONS = [
    "How can leaf blotch of turmeric be managed?",
    "How can leaf spot of turmeric be managed?",
    "Which fungicide is registered for turmeric leaf spot and what is the dose?",
    "How often should mancozeb be sprayed for leaf blotch?",
    "What is the waiting period before harvest after spraying azoxystrobin and difenoconazole?",
    "How should seed rhizomes be treated before planting?",
    "How is rhizome rot of turmeric managed?",
    "How are thrips controlled in turmeric?",
    "How can shoot borer be controlled in turmeric?",
    "Which crop rotation is recommended for turmeric?",
    "Which turmeric varieties are resistant to leaf blotch?",
    "How are Trichoderma or Pseudomonas used in turmeric?",
    "How are nematodes managed in turmeric?",
    "What cultural practices reduce leaf spot in turmeric?",
    "How should seed rhizomes be stored?",
    "What is the spray schedule of propiconazole for foliar diseases of turmeric?",
]
MAX_ITEMS = 30
FIELDS = ["id", "question", "statement", "quote", "source_title", "page", "label_claim", "label", "note"]


def collect():
    import requests
    raw, rows, per_q = [], [], []
    for q in QUESTIONS:
        t0 = time.time()
        try:
            r = requests.post(f"{SERVER}/ask", data={"question": q}, timeout=180).json()
        except Exception as e:
            r = dict(status="error", message=str(e), items=[])
        r["question"], r["seconds"] = q, round(time.time() - t0, 1)
        raw.append(r); per_q.append(r.get("items") or [])
        print(f"{r['status']:>10}  {len(r.get('items') or []):2d} items  {r['seconds']:5.1f}s  {q}")
    k = 0
    while len(rows) < MAX_ITEMS and any(per_q):   # round-robin so every question contributes
        for qi, items in enumerate(per_q):
            if items and len(rows) < MAX_ITEMS:
                it = items.pop(0); k += 1
                rows.append(dict(id=k, question=QUESTIONS[qi], statement=it.get("statement", ""), quote=it.get("quote", ""),
                                 source_title=it.get("source_title") or it.get("source_id", ""), page=it.get("page", ""),
                                 label_claim=it.get("label_claim", ""), label="", note=""))
    with open("rag_check.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS); w.writeheader(); w.writerows(rows)
    json.dump(raw, open("rag_raw.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    found = sum(r["status"] == "found" for r in raw)
    print(f"\n{found}/{len(raw)} questions answered; {len(rows)} statements written to rag_check.csv (open in Excel, fill 'label' with F / P / U).")


def wilson(k, n, z=1.96):
    if n == 0: return (0.0, 0.0)
    p = k / n; d = 1 + z * z / n; c = (p + z * z / (2 * n)) / d; h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return (c - h, c + h)


def score():
    rows = list(csv.DictReader(open("rag_check.csv", encoding="utf-8-sig")))
    lab = [r["label"].strip().upper()[:1] for r in rows if r["label"].strip()]
    n = len(lab); f, p, u = lab.count("F"), lab.count("P"), lab.count("U")
    if n == 0: sys.exit("No labels yet - fill the 'label' column with F, P or U.")
    raw = json.load(open("rag_raw.json", encoding="utf-8")) if Path("rag_raw.json").exists() else []
    lo, hi = wilson(f, n); lo2, hi2 = wilson(f + p, n)
    print(f"Questions answered: {sum(r['status'] == 'found' for r in raw)}/{len(raw)} (others: 'not found in the documents')")
    print(f"Statements labelled: {n}")
    print(f"Faithful (F):            {f:2d}  = {f/n:.1%}  (95% CI {lo:.1%} - {hi:.1%})")
    print(f"At least partly (F + P): {f+p:2d}  = {(f+p)/n:.1%}  (95% CI {lo2:.1%} - {hi2:.1%})")
    print(f"Unsupported (U):         {u:2d}  = {u/n:.1%}")
    if raw: print(f"Median answer time: {sorted(r['seconds'] for r in raw)[len(raw)//2]} s")


if __name__ == "__main__":
    {"collect": collect, "score": score}.get(sys.argv[1] if len(sys.argv) > 1 else "", lambda: print(__doc__))()
