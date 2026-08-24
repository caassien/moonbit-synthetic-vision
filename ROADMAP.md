# Roadmap

## 0.1

- Deterministic gray/RGB image primitives.
- Calibration and target scene recipes.
- Detection boxes, masks and optical-flow samples.
- CLI preview, examples, tests and CI.

## 0.2 (complete)

- Radial lens distortion and integer camera projection helpers.
- COCO-like JSON export for instance annotations.
- More calibration targets: ChArUco-style grids and asymmetric circle grids.
- Dataset split helpers for train/validation/holdout fixture sets.

## 0.3 (complete)

- Integer camera projection, radial distortion and calibration point sampling.
- COCO-style annotation JSON, mask run-length encoding and evaluation metrics.
- Reproducible augmentation and seeded fixture sampling.
- Connected components, resampling, polygon geometry, projective warps,
  feature extraction, tracking, batch evaluation, and reproducibility audits.
- Cross-validation, temporal holdout, dataset indexing, and workload reports.

## Later

- Richer lens models with calibration metadata and parameter estimation.

- Optional binary Netpbm export.
- JavaScript target demo page.
- Interop notes for converting PGM/PPM to PNG in external tools.
- Additional benchmark presets for segmentation and optical flow.
