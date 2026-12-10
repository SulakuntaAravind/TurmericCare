# TurmericCare backend (FastAPI)

## 1. Put the models in place
Unzip `deploy_bundle.zip` from NB3 into `models/`:

```
models/
  pipeline.py  pipeline_config.json  tc_preproc.py  tc_lesion.py  global_ref.json
  seg_lraspp.onnx  classifier_mnv3.pt  classifier_mnv3.onnx
```

## 1b. Put the RAG index in place
Unzip `rag_index_bundle.zip` from NB4 into `rag_index/`. It contains chunks.jsonl, embeddings.npy, rag_config.json, cibrc_turmeric_label_claims.csv and tc_rag.py.
Set the environment variable `GROQ_API_KEY` on the server. Never put the key in the app.

## 2. Fill the advice table (by hand, from the PDFs)
Nothing is generated. Every row must point to a source and a page.
**Fastest way:** NB4 writes `advice_table_DRAFT.csv` and `sources.csv`. Copy both into `advice/` (rename the draft to `advice_table.csv`), open each row's PDF page, fix the dose, schedule and disease if needed, and set `verified` to `yes`. Only verified rows are served.

- `advice/sources.csv`: `source_id,title,publisher,year_edition,url,date_accessed`
- `advice/advice_table.csv`: `disease,item_type,recommendation,active_ingredient,dose,dose_unit,schedule,source_id,page,label_claim_turmeric,notes`
  - `disease`: exactly one of `Aphids_Disease`, `Blotch`, `Leaf_Spot`
  - `item_type`: `cultural` | `biological` | `chemical` | `monitoring` | `other`
  - `label_claim_turmeric`: `yes` / `no` / `unknown`, checked against the CIB&RC "Major Uses of Pesticides" tables
  - Copy doses exactly as written. If two sources give different doses, add both rows; the API shows both and never merges them.
- `advice/severity_scale.csv` (optional): only if a source defines a percentage-based scale.
  Columns: `disease,grade,min_percent,max_percent,source_id,page`

The server refuses to start if a row has an unknown `source_id`, no page, or an invalid value. A disease with no rows returns `status: not_found`.

## 3. Run locally
```bash
python -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --port 8080
# open http://localhost:8080/docs to try /analyze with a photo
```

## 4. Deploy

### Option A: Google Cloud Run (same Google account as Firebase)
```bash
gcloud auth login
gcloud config set project YOUR_FIREBASE_PROJECT_ID
gcloud run deploy turmericcare-api --source . --region asia-south1 \
  --memory 2Gi --cpu 2 --concurrency 1 --min-instances 0 --max-instances 2 \
  --timeout 60 --allow-unauthenticated \
  --set-env-vars MODEL_VERSION=nb3-v2,TORCH_THREADS=2,GROQ_API_KEY=YOUR_KEY
```
The printed URL is your `serverUrl` for the app. Set a budget alert in Billing.
Turn on Firebase ID-token checks with `REQUIRE_FIREBASE_AUTH=1`; the app must then send `Authorization: Bearer <idToken>`.

### Option B: Hugging Face Spaces (Docker)
Create a Docker Space, push this folder, and add `ENV PORT=7860` to the Dockerfile.
The free CPU Space sleeps when idle, so the first request after sleeping is slow.

## 5. API
| Method | Path | Body | Notes |
|---|---|---|---|
| GET | `/health` | none | model version, thresholds, number of advice rows |
| POST | `/analyze` | multipart: `image` (file), `lang` (`en`/`ml`), `images` (true/false) | max 10 MB; send a 1024-px JPEG from the app |
| GET | `/advice/{disease}?severity_percent=` | none | advice only (for offline-first use) |
| POST | `/ask` | form: `question` | grounded answer: `{status: found|not_found|unavailable, items:[{statement, quote, source_id, source_title, page, label_claim, label_note}]}` |

`/analyze` returns:
- `status`: `ok` | `low_confidence` | `uncertain_pair` | `no_leaf_found`
- `disease`, `confidence`, `probabilities`
- `severity`: `{percent, lesion_count, note}`
- `images`: `{cutout, heatmap, lesion}`, base64 JPEG
- `management`: `{status: found|not_found|not_needed|withheld, recommendations[...], practices[...], sources_differ[...], sources[...], severity_grade}`
- `timings`, `model_version`, `disclaimer`

Advice is returned only when `status` is `ok`. Healthy leaves get severity 0 and no damage analysis.
