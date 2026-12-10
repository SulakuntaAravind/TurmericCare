# TurmericCare

Turmeric leaf disease detection, severity grading and source-verified treatment advice from a single
smartphone photograph.

Most plant-disease apps return a label for every photo they are given, are trained on single leaves against
plain backgrounds, and stop at the name of the disease. A grower also needs to know whether the answer can
be trusted, how much of the leaf is damaged, and which documented treatment applies. TurmericCare adds those
three things, and declines to answer when it should.

**What it does with one photograph**

1. Separates the target leaf from soil, weeds and overlapping foliage
2. Classifies it as Leaf Spot, Leaf Blotch, aphid-like damage or healthy
3. Measures the share of the leaf that is diseased and maps it to the published 0–6 leaf-area scale
4. Returns a stage-appropriate management plan in which every step cites the source document and page

If the prediction is uncertain, or the image is not a turmeric leaf at all, the system withholds advice and
asks for a retake instead of guessing.

---

## Results

Measured on a leakage-safe split, where all photographs of the same physical leaf are kept in one split.

| | Result |
|---|---|
| Leaf segmentation, field scenes | IoU **0.920** (0.65 without field-scene training) |
| Leaf segmentation, laboratory | IoU 0.968–0.980 |
| Classification, laboratory | **96.1%** (MobileNetV3 92.3%) |
| Classification, field scenes | **92.8%** (MobileNetV3 87.8%, difference +5.0 points, 95% CI 1.7–8.6, p = 0.0015) |
| With the reliability gate | answers **82.9%** of field scenes, **98.0%** of those correct |
| Wrong accepted diagnoses | **1.7%** of all field photographs, against 7.2% ungated |
| Open-set rejection | AUROC **0.999** on weeds, soil and leaf litter |
| Severity vs manual marking | MAE **3.2** percentage points, r = 0.991, weighted κ = **0.94** |
| Advisory faithfulness | 22/30 statements fully supported, 8 partly, **0 unsupported** |

Classifier inference is 81.4 ms per leaf on two CPU threads.

---

## How it works

**Leaf isolation.** An LR-ASPP MobileNetV3 segmenter exported to ONNX (12.2 MB) runs at 384×384. Public
turmeric datasets contain only single leaves on white paper, so a generator composites those leaves into
cluttered field scenes — other turmeric leaves, grass, weeds, soil, occlusion, shadow, blur and JPEG
artefacts — and the segmenter is fine-tuned on them. That alone moves field IoU from 0.65 to 0.920. Where
the automatic mask picks the wrong leaf, one tap hands the job to MobileSAM.

**Classification.** The isolated leaf is cropped, placed on a neutral grey canvas and passed to a DINOv2
ViT-S/14 with its last four transformer blocks fine-tuned. Training on the canvas rather than the raw photo
matters: a classifier given the whole field scene scores 36.2%.

**The reliability gate.** Two independent checks decide whether a prediction is shown. Temperature scaling
(T = 0.450) calibrates the confidence, and a Mahalanobis distance against the class means in feature space
detects inputs unlike anything in training. A result is accepted only if confidence ≥ 0.85 and distance
≤ 27.86; otherwise the app asks for a retake or recommends an expert. Both thresholds were fixed on
validation data.

**Severity.** Lesion pixels are found in CIELAB space, where a colour shift from green toward brown or red
separates disease from shadow and glare. The diseased fraction maps to the 0–6 grade of Palarpawar and
Ghurde, and the grades group into Early, Moderate and Severe action stages. Aphid damage is reported as a
scar count rather than an area, because scattered scars cannot be measured reliably as a fraction.

**Advisory.** The treatment table holds 32 recommendations, each checked by hand against its page in 15
agronomic sources (ICAR-IISR, TNAU, NIPHM, DPPQS, KAU, AICRP and the CIB&RC registered-product lists). No
dose is ever written by a language model. For free-text questions, 344 page-anchored passages are retrieved
by BM25 and dense embeddings fused with reciprocal rank fusion, answered with exact quotes, and every quote
is then verified against the page it cites. Statements that fail are discarded.

---

## Repository layout

```
backend/           FastAPI server, inference pipeline and advisory logic
  app/             API and request handling
  models/          ONNX models, OOD statistics, pipeline configuration
  advice/          verified recommendation table and source documents
  rag_index/       page-anchored passages and embeddings
evaluation_kit/    scripts that reproduce the numbers above
turmericcare/      Flutter application
```

---

## Setup

### Model weights

Three checkpoints are too large for the repository. Download them from the
[v1.0 release](https://github.com/SulakuntaAravind/TurmericCare/releases/tag/v1.0) and place them as:

```
classifier_dinov2.pt  ->  backend/models/classifier_dinov2.pt
classifier_mnv3.pt    ->  backend/models/classifier_mnv3.pt
mobile_sam.pt         ->  backend/mobile_sam.pt
```

The ONNX segmenter, the ONNX MobileNetV3 classifier, the out-of-distribution statistics and the RAG index
are already in the repository.

### Backend

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Set the environment variables, then start the server:

```powershell
$env:MODEL_VERSION="nb7-dinov2"
$env:TAP_SELECT="1"
$env:GROQ_API_KEY="your-groq-key"
uvicorn app.main:app --host 0.0.0.0 --port 8080
```

| Variable | Purpose |
|---|---|
| `MODEL_VERSION` | `nb7-dinov2` selects the DINOv2 classifier; omit for the MobileNetV3 baseline |
| `TAP_SELECT` | `1` enables MobileSAM tap-to-select |
| `GROQ_API_KEY` | required only for the document assistant; diagnosis works without it |

Check it is up at `http://localhost:8080/health`, or browse the API at `/docs`.

**Endpoints:** `/analyze`, `/ask`, `/advice`, `/health`.

### Flutter app

```powershell
cd turmericcare
flutter pub get
flutter run
```

Point the app at your server's address. On a phone, `localhost` means the phone — use the machine's LAN or
hotspot IP, for example `http://192.168.137.1:8080`. Android blocks plaintext HTTP by default, so a
development build over HTTP needs `android:usesCleartextTraffic="true"` on the `<application>` tag in
`android/app/src/main/AndroidManifest.xml`.

---

## Dataset

Built on the public turmeric leaf dataset of Hossain et al. (2025), described by Ahmed et al. (2025), with
photographs collected in Pabna district, Bangladesh. After removing duplicates and conflicting labels, 860
original photographs remain, grouped into 266 physical leaves so that no leaf appears in more than one
split. The augmented copies shipped with the dataset are not used. The dataset is not redistributed here —
download it from the original source.

---

## Limitations

- Field results come from generated scenes built from laboratory leaves. Only nine real field photographs
  were available, without confirmed labels.
- The model has not yet been tested on an independent turmeric dataset collected elsewhere.
- Severity was marked by one annotator on 20 leaves, and advisory faithfulness judged by one reviewer on 30
  statements.
- Only four classes are learned; anything else is returned as Unknown.
- The app needs a server connection and has no offline mode.

---

## Acknowledgements

MobileSAM is by [Chaoning Zhang et al.](https://github.com/ChaoningZhang/MobileSAM) (Apache-2.0). DINOv2 is
by Meta AI Research. Agronomic recommendations are drawn from ICAR-IISR, TNAU Agritech, NIPHM, DPPQS, KAU,
AICRP and the CIB&RC registered-product lists, cited page by page in the advisory table.

A manuscript describing this work is in preparation.
