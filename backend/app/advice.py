"""Curated, cited advice table. Nothing is generated: every row is copied by hand from a source document, with its page.

advice/sources.csv        source_id,title,publisher,year_edition,url,date_accessed
advice/advice_table.csv   (NB4 draft format accepted; only rows with verified=yes are used)
                          disease,item_type,recommendation,active_ingredient,dose,dose_unit,schedule,source_id,page,label_claim_turmeric,notes
advice/severity_scale.csv (OPTIONAL) disease,grade,min_percent,max_percent,source_id,page   <- only if a source defines a scale
"""
import csv
from pathlib import Path
from collections import defaultdict

ITEM_TYPES = {"cultural", "biological", "chemical", "monitoring", "other"}
LABEL_VALUES = {"yes", "no", "unknown"}

def _read(path):
    if not path.exists(): return []
    with open(path, newline="", encoding="utf-8") as f:
        return [{k.strip(): (v or "").strip() for k, v in r.items()} for r in csv.DictReader(f) if any((v or "").strip() for v in r.values())]

class AdviceStore:
    def __init__(self, folder):
        folder = Path(folder)
        self.sources = {r["source_id"]: r for r in _read(folder / "sources.csv")}
        self.rows = _read(folder / "advice_table.csv"); self.scale = _read(folder / "severity_scale.csv")
        if self.rows and "verified" in self.rows[0]:      # NB4 draft format: only human-verified rows are served
            self.rows = [r for r in self.rows if r.get("verified", "").lower() in ("yes", "y", "true", "1")]
        self.n_rows, self.n_sources = len(self.rows), len(self.sources)
        problems = []
        for k, r in enumerate(self.rows, 2):
            if r.get("source_id") not in self.sources: problems.append(f"advice_table.csv line {k}: unknown source_id '{r.get('source_id')}'")
            if not r.get("page"): problems.append(f"advice_table.csv line {k}: page is required")
            if r.get("item_type", "other") not in ITEM_TYPES: problems.append(f"advice_table.csv line {k}: item_type must be one of {sorted(ITEM_TYPES)}")
            if r.get("label_claim_turmeric", "unknown") not in LABEL_VALUES: problems.append(f"advice_table.csv line {k}: label_claim_turmeric must be yes/no/unknown")
        if problems: raise ValueError("Advice table errors:\n" + "\n".join(problems))

    def _grade(self, disease, pct):
        if pct is None: return None
        for r in self.scale:
            if r["disease"] == disease and float(r["min_percent"]) <= pct < float(r["max_percent"]):
                return dict(grade=r["grade"], source_id=r["source_id"], page=r["page"])
        return None

    def lookup(self, disease, severity_percent=None):
        rows = [r for r in self.rows if r["disease"] == disease]
        if not rows:
            msg = "No verified advice found in the curated sources for this condition."
            if disease == "Aphids_Disease":
                msg += " The pest causing this damage is not confirmed; please show the leaf to an agriculture officer or entomologist."
            return dict(status="not_found", message=msg, recommendations=[], practices=[], sources=[], sources_differ=[], severity_grade=None)
        recs, practices = [], []
        for r in rows:
            item = dict(text=r["recommendation"], source_id=r["source_id"], page=r["page"], notes=r.get("notes", ""))
            if r["item_type"] == "chemical":
                item.update(active_ingredient=r.get("active_ingredient", ""), dose=r.get("dose", ""), dose_unit=r.get("dose_unit", ""),
                            schedule=r.get("schedule", ""), label_claim=r.get("label_claim_turmeric", "unknown"))
                recs.append(item)
            else:
                item.update(type=r["item_type"], schedule=r.get("schedule", "")); practices.append(item)
        by_ai = defaultdict(list)                       # same active ingredient, different dose in different sources -> show each, never merge
        for r in recs:
            if r["active_ingredient"]: by_ai[r["active_ingredient"].lower()].append(r)
        differ = [dict(active_ingredient=k, values=[dict(dose=f"{x['dose']} {x['dose_unit']}".strip(), source_id=x["source_id"], page=x["page"]) for x in v])
                  for k, v in by_ai.items() if len({(x["dose"], x["dose_unit"]) for x in v}) > 1]
        used = sorted({r["source_id"] for r in rows})
        order = {"yes": 0, "no": 1, "unknown": 2}
        def _per_litre(r):
            u = (r.get("dose_unit") or "").lower().replace(" ", "")
            return any(x in u for x in ("/l", "perlitre", "perliter", "%"))
        # products registered for turmeric first; within those, per-litre (tank-mix) doses before per-hectare table rows
        recs.sort(key=lambda r: (order.get(r.get("label_claim", "unknown"), 3), not _per_litre(r)))
        return dict(status="found", recommendations=recs, practices=practices, sources_differ=differ,
                    sources=[dict(source_id=s, **{k: v for k, v in self.sources[s].items() if k != "source_id"}) for s in used],
                    severity_grade=self._grade(disease, severity_percent),
                    plan=action_plan(disease, severity_percent, recs, practices))


# ------------------------------------------------------------------------------------------------------
# Severity-based action plan. Every product, dose and practice inside the plan is taken only from the
# verified, cited advice rows.
# ------------------------------------------------------------------------------------------------------
# Per-leaf disease grade: the standard 0-6 scale used for turmeric leaf spot and leaf blotch
# (Palarpawar & Ghurde 1989; used e.g. by Chawda et al. 2012 for Colletotrichum leaf spot and by
# Chopada & Rakholiya 2015 for Taphrina leaf blotch): 0 = no infection, 1 = 0.1-10 %, 2 = 10.1-20 %,
# 3 = 20.1-30 %, 4 = 30.1-40 %, 5 = 40.1-50 %, 6 = > 50 % of the leaf area infected.
# The grouping of grades into three ACTION stages (Early = grade 1, Moderate = 2-3, Severe = 4-6)
# is TurmericCare's own rule and is labelled as such in the app.
GRADE_UPPER = [(0.0, 0), (10.0, 1), (20.0, 2), (30.0, 3), (40.0, 4), (50.0, 5)]
SCALE_NOTE = "0-6 leaf-area scale for turmeric leaf spot / leaf blotch (Palarpawar & Ghurde, 1989)"
RULE_NOTE = ("Grade from the published 0-6 leaf-area scale (" + SCALE_NOTE + "). Grouping into Early (grade 1), "
             "Moderate (2-3) and Severe (4-6) is TurmericCare's own rule. Products and doses come only from the cited sources.")


def grade_of(pct):
    for hi, g in GRADE_UPPER:
        if pct <= hi: return g
    return 6


def stage_of(pct):
    if pct is None: return None
    g = grade_of(float(pct))
    if g <= 1: return "early", "Early", g
    if g <= 3: return "moderate", "Moderate", g
    return "severe", "Severe", g


def _ref(item):
    return dict(source_id=item["source_id"], page=item["page"])


def action_plan(disease, pct, recs, practices):
    st = stage_of(pct)
    if st is None: return None
    key, label, grade = st
    # Plan step uses a product a farmer can mix per tank: prefer label-claim rows with a per-litre / % dose and a
    # spray timing (registration tables give per-hectare doses and the harvest waiting period, not a schedule).
    def _usable(r):
        unit = (r.get("dose_unit") or "").lower().replace(" ", "")
        per_litre = any(u in unit for u in ("/l", "perlitre", "perliter", "%")) or unit in ("ml/l", "g/l")
        timing = bool(r.get("schedule")) and "waiting period" not in r["schedule"].lower()
        return (r.get("label_claim") != "yes", not per_litre, not timing)
    first = min(recs, key=_usable) if recs else None
    clean = [p for p in practices if any(w in p["text"].lower() for w in ("remove", "pluck", "sanitation", "destroy"))]
    rotate = [p for p in practices if "rotation" in p["text"].lower()]
    steps = []
    def add(title, text, refs=()): steps.append(dict(title=title, text=text, refs=[_ref(r) for r in refs]))
    spray_txt = None
    if first:
        dose = f"{first['dose']} {first['dose_unit']}".strip()
        spray_txt = f"{first['active_ingredient']} at {dose}" + (f" ({first['schedule']})" if first.get("schedule") else "")
    if key == "early":
        summary = "Only a small part of the leaf is damaged. Act now to stop the spread."
        if clean: add("Remove infected leaves", clean[0]["text"], clean[:1])
        if spray_txt: add("Start protective spraying", f"The sources advise spraying when symptoms first appear: {spray_txt}. Other options are listed below.", [first])
        add("Check again in 7 days", "Look at nearby plants. If new spots appear, follow the full spray schedule.")
    elif key == "moderate":
        summary = "The disease is established on this leaf. Spray now and keep the schedule."
        if spray_txt: add("Spray now", f"{spray_txt}. Repeat as per the schedule in the source.", [first])
        if clean: add("Field sanitation", clean[0]["text"], clean[:1])
        add("Check the whole field", "Scan a few leaves from different parts of the field to see how far it has spread.")
    else:
        summary = "A large part of the leaf is damaged. Act quickly and get expert help."
        if spray_txt: add("Spray immediately", f"{spray_txt}. Do not skip the repeat sprays.", [first])
        if clean: add("Remove badly affected leaves", clean[0]["text"], clean[:1])
        add("Contact your agriculture officer", "Ask an officer to confirm the disease and check the rest of the field.")
    if rotate: add("Next season", rotate[0]["text"], rotate[:1])
    return dict(stage=key, label=label, grade=grade, max_grade=6, percent=round(float(pct), 1), summary=summary, steps=steps, rule_note=RULE_NOTE)
