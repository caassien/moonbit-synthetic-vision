# moonbit-synthetic-vision

Deterministic synthetic vision fixtures for MoonBit.

The library generates small, reviewable image assets and ground-truth
annotations for computer-vision algorithms, image pipelines, calibration
examples, tutorials, and continuous-integration regression tests. It is
deliberately focused on reproducible fixtures rather than a general-purpose
image-processing framework.

## Core capabilities

- Gray and RGB image buffers with safe access, cropping, padding, tiling,
  resizing, rotation, channel conversion, and PGM/PPM export.
- Procedural calibration boards, checkerboards, dot grids, gradients, target
  scenes, and deterministic noise/blur/occlusion effects.
- Drawing primitives, thresholding, morphology, Sobel edge maps, contrast
  transforms, and integer translation.
- Bounding boxes, labels, keypoints, masks, optical-flow vectors, YOLO text,
  and scene-level annotation summaries.
- Dataset manifests, tag filtering, deterministic train/validation/holdout
  splitting, and a runnable suite renderer.
- Image statistics and comparison metrics including MAE, MSE, PSNR, histogram,
  dynamic range, and constant-image checks.
- Integer camera projection, radial distortion, calibration point sampling,
  optical-flow warping/composition, and flow quality summaries.
- COCO-style image/category/annotation JSON records, mask run-length encoding,
  deterministic augmentation pipelines, sampling strategies, and precision/
  recall/IoU evaluation metrics.
- Connected components, hole filling, boundary extraction, image pyramids,
  bilinear resampling, template matching, polygon geometry, convex hulls, and
  integer affine/projective transforms.
- Gradient fields, corner features, patch descriptors, calibration residuals,
  multi-object IoU tracking, batch evaluation reports, RGB overlays, synthetic
  variants, workload counters, reproducibility audits, and cross-validation
  dataset plans.

## Quick start

~~~bash
moon check --target wasm-gc --deny-warn
moon test --target wasm-gc
moon run --target wasm-gc cmd/main
~~~

The preview command prints a JSON manifest and an ASCII rendering. The
benchmark command exercises the complete default suite:

~~~bash
moon run --target native cmd/bench
~~~

## CLI

cmd/main is a human-readable preview for smoke testing. cmd/bench renders the
eight default scene recipes at 160×120 and prints deterministic workload
counters and a pixel checksum. These commands do not require external image
libraries or network access.

## API example

~~~mbt nocheck
///|
test "build a checkerboard fixture" {
  let image = checkerboard(Size::new(width=8, height=8), 2)
  inspect(image.width, content="8")
  inspect(image.get(0, 0).value, content="0")
  inspect(image.get(2, 0).value, content="255")
}
~~~

## Architecture

The root package is intentionally dependency-light and split by responsibility:

| File | Responsibility |
| --- | --- |
| types.mbt | geometry, colors, sizes, and numeric helpers |
| image.mbt / export.mbt | image buffers and text exporters |
| draw.mbt / patterns.mbt | drawing and procedural scenes |
| effects.mbt / transform.mbt | noise, blur, morphology, and transforms |
| filters.mbt | kernels, border modes, convolution, median and adaptive filters |
| annotation.mbt / geometry_extra.mbt | annotations, masks, boxes, and flow |
| manifest.mbt / dataset_ops.mbt | manifests, splits, and dataset operations |
| formats.mbt / camera.mbt | COCO-style records, mask RLE, projection, distortion |
| flow_ops.mbt / sampling.mbt | flow fields, warps, seeded sampling and fixtures |
| augmentation.mbt / evaluation.mbt | reproducible augmentation and quality metrics |
| components.mbt / resampling.mbt | connected components, holes, pyramids, matching |
| geometry_ops.mbt / calibration.mbt | polygons, affine/projective maps, calibration |
| features.mbt / pipeline.mbt | gradients, corners, descriptors, vision pipelines |
| tracking.mbt / flow_analysis.mbt | IoU tracking and optical-flow diagnostics |
| color_ops.mbt / rendering.mbt | RGB/HSV helpers and annotation overlays |
| synthetic_variants.mbt / evaluation_reports.mbt | variant pairs and batch reports |
| dataset_index.mbt / integrity.mbt / benchmarking.mbt | indexing, audits, workloads |
| dataset_splits.mbt | cross-validation, temporal splits, set operations |
| analytics.mbt | image statistics and comparison metrics |
| suite.mbt | reusable recipes and rendering |
| cmd/main / cmd/bench | preview and benchmark executables |

## Benchmarks

Run the benchmark on the same toolchain and machine when comparing changes:

~~~text
suite=8
pixels=149987
boxes=5
checksum=22085168
mean=127
~~~

The counters and checksum are deterministic correctness signals. Wall-clock
time is environment-dependent; record it separately when publishing results.

## Testing and CI

Local validation:

~~~bash
moon fmt --check
moon check --target wasm-gc --deny-warn
moon check --target native --deny-warn
moon test --target wasm-gc --deny-warn
moon test --target native --deny-warn
moon info
git diff --exit-code
~~~

GitHub Actions runs formatting, warning denial, interface regeneration, tests
and coverage on the supported WebAssembly and native targets. Generated
pkg.generated.mbti files are checked so public API drift is visible in code
review.

## Development

See CONTRIBUTING.md for formatting, testing, package boundaries, and
pull-request expectations. CHANGELOG.md records user-visible changes and
ROADMAP.md tracks future fixture formats and integrations.

## License

Apache-2.0. See LICENSE.
# moonbit-synthetic-vision

Deterministic synthetic vision fixtures for MoonBit.

This dependency-light library generates reproducible image assets and
ground-truth annotations for computer-vision algorithms, calibration demos,
tutorials, and continuous-integration regression tests. It focuses on small,
reviewable fixtures that run without external image libraries or network
access.

## Core capabilities

- Gray/RGB image buffers, safe access, cropping, padding, tiling, resizing,
  rotation, channel conversion, and PGM/PPM export.
- Checkerboards, calibration boards, dot grids, gradients, target scenes,
  deterministic noise, blur, occlusion, and seeded augmentation.
- Drawing, thresholding, morphology, Sobel edges, convolution, adaptive
  filters, masks, bounding boxes, keypoints, optical flow, YOLO, and COCO JSON.
- Dataset manifests, tag filtering, deterministic train/validation/holdout
  splitting, cross-validation, temporal holdouts, indexing, and set operations.
- Connected components, hole filling, image pyramids, template matching,
  polygon geometry, convex hulls, affine/projective transforms, and camera
  calibration helpers.
- Gradients, corners, patch descriptors, IoU tracking, batch evaluation,
  RGB overlays, synthetic variants, workload counters, and reproducibility
  audits.

## Quick start

```bash
moon check --target wasm-gc --deny-warn
moon test --target wasm-gc
moon run --target wasm-gc cmd/main
moon run --target native cmd/bench
```

`cmd/main` prints a human-readable preview. `cmd/bench` renders the complete
default suite and reports deterministic workload counters:

```text
suite=8
pixels=149987
boxes=5
checksum=22085168
mean=127
```

## Architecture

| Area | Modules |
| --- | --- |
| Primitives and export | `types.mbt`, `image.mbt`, `export.mbt` |
| Patterns and transforms | `patterns.mbt`, `draw.mbt`, `effects.mbt`, `transform.mbt` |
| Annotations and formats | `annotation.mbt`, `formats.mbt`, `manifest.mbt` |
| Filters and statistics | `filters.mbt`, `analytics.mbt`, `advanced_stats.mbt` |
| Camera and flow | `camera.mbt`, `calibration.mbt`, `flow_ops.mbt`, `flow_analysis.mbt` |
| Geometry and features | `geometry_extra.mbt`, `geometry_ops.mbt`, `features.mbt` |
| Dataset operations | `dataset_ops.mbt`, `dataset_index.mbt`, `dataset_splits.mbt` |
| Pipelines and evaluation | `pipeline.mbt`, `evaluation.mbt`, `evaluation_reports.mbt`, `tracking.mbt` |
| Rendering and variants | `rendering.mbt`, `color_ops.mbt`, `augmentation.mbt`, `synthetic_variants.mbt` |
| Integrity and workload | `validation.mbt`, `integrity.mbt`, `benchmarking.mbt` |

## Testing and CI

The test suite covers degenerate dimensions, clipping, seeded reproducibility,
filters, annotations, camera projection, flow, sampling, augmentation,
components, geometry, pipelines, tracking, evaluation, variants, and dataset
splits. Supported targets are WebAssembly GC and native.

GitHub Actions checks formatting, denies warnings, runs both targets with
coverage, regenerates public interfaces, validates package contents, and runs
the preview and benchmark commands. The workflow also rejects a MoonBit
compiler older than `moonc v0.10.9`.

## Development

Run `moon info && moon fmt` after public API changes. See
[`CONTRIBUTING.md`](CONTRIBUTING.md) for package boundaries and review
expectations. User-visible changes are recorded in [`CHANGELOG.md`](CHANGELOG.md).

## License

Apache-2.0. See [`LICENSE`](LICENSE).
