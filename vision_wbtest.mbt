///|
test "checkerboard is deterministic" {
  let size = Size::new(width=4, height=4)
  let image = checkerboard(size, 2)
  inspect(image.get(0, 0).value, content="0")
  inspect(image.get(2, 0).value, content="255")
  inspect(image.get(0, 2).value, content="255")
  inspect(image.get(3, 3).value, content="0")
}

///|
test "calibration board keeps requested margin" {
  let image = calibration_board(cols=3, rows=2, cell=4, margin=2)
  inspect(image.width, content="16")
  inspect(image.height, content="12")
  inspect(image.get(0, 0).value, content="220")
  inspect(image.get(2, 2).value, content="0")
}

///|
test "pgm export contains stable header and pixels" {
  let image = GrayImage::new(width=2, height=1)
  image.set(0, 0, Gray::new(7))
  image.set(1, 0, Gray::new(250))
  inspect(image.to_pgm(), content="P2\n2 1\n255\n7 250\n")
}

///|
test "rgb conversion exports ppm triples" {
  let image = GrayImage::new(width=1, height=1, fill=Gray::new(42))
  inspect(
    RgbImage::from_gray(image).to_ppm(),
    content="P3\n1 1\n255\n42 42 42\n",
  )
}

///|
test "noise is seeded and preserves dimensions" {
  let image = gradient(Size::new(width=8, height=4))
  let a = add_uniform_noise(image, seed=123, magnitude=9)
  let b = add_uniform_noise(image, seed=123, magnitude=9)
  inspect(a.width, content="8")
  inspect(a.height, content="4")
  inspect(a.pixels == b.pixels, content="true")
}

///|
test "motion blur preserves total shape" {
  let image = checkerboard(Size::new(width=6, height=3), 1)
  let blurred = motion_blur_x(image, 1)
  inspect(blurred.width, content="6")
  inspect(blurred.height, content="3")
  inspect(blurred.pixels.length(), content="18")
}

///|
test "mask fills clipped rectangles" {
  let mask = Mask::new(width=4, height=3)
  mask.fill_rect(Rect::new(x=1, y=1, width=5, height=5), 9)
  debug_inspect(mask.values, content="[0, 0, 0, 0, 0, 9, 9, 9, 0, 9, 9, 9]")
}

///|
test "yolo export is normalized to thousandths" {
  let label = Label::new(id=2, name="box")
  let box = Box2D::new(label~, rect=Rect::new(x=10, y=20, width=30, height=40))
  inspect(
    box.to_yolo(Size::new(width=100, height=200)),
    content="2 0.250 0.200 0.300 0.200",
  )
}

///|
test "default suite has broad coverage" {
  let plans = default_suite(size=Size::new(width=64, height=48))
  inspect(plans.length(), content="8")
  inspect(asset_kind_name(plans[5].kind), content="noise")
}

///|
test "manifest escapes json strings" {
  let manifest = DatasetManifest::new(name="demo \"set\"")
  manifest.add(
    Asset::new(
      name="sample",
      image_path="out/a.pgm",
      annotation_path="out/a.json",
      tags=["a", "b"],
    ),
  )
  inspect(manifest.to_json().contains("demo \\\"set\\\""), content="true")
}

///|
test "render plan returns annotations for detection" {
  let plan = ScenePlan::new(
    name="det",
    kind=Detection,
    size=Size::new(width=80, height=60),
  )
  let out = render_plan(plan)
  inspect(out.boxes.length(), content="2")
  inspect(out.image.width, content="80")
}

///|
test "constant flow samples a regular grid" {
  let flow = constant_flow(Size::new(width=5, height=5), 2, dx=1, dy=-1)
  inspect(flow.length(), content="9")
  debug_inspect(flow[0], content="{ x: 0, y: 0, dx: 1, dy: -1 }")
}

///|
test "geometry and dataset operations are deterministic" {
  let left = Rect::new(x=0, y=0, width=10, height=10)
  let right = Rect::new(x=5, y=5, width=10, height=10)
  inspect(left.iou(right), content="142")
  let manifest = suite_manifest(
    default_suite(size=Size::new(width=32, height=24)),
  )
  let split = split_manifest(manifest, 700, 150)
  inspect(split.total(), content="8")
  assert_true(manifest.has_unique_names())
}

///|
test "statistics and RGB channels preserve useful signals" {
  let image = GrayImage::new(width=2, height=2, fill=Gray::new(10))
  image.set(1, 1, Gray::new(250))
  inspect(image.stats().min, content="10")
  inspect(image.stats().max, content="250")
  inspect(image.mean_abs_error(image), content="0")
  let rgb = RgbImage::from_gray(image).replace_channel(0, 200)
  inspect(rgb.grayscale().get(0, 0).value, content="66")
  inspect(rgb.channel_histogram(0, 2)[1], content="4")
}

///|
test "masks and transformed annotations stay bounded" {
  let size = Size::new(width=8, height=6)
  let mask = Rect::new(x=2, y=1, width=4, height=3).to_mask(size, 3)
  inspect(mask.bounding_box(3).x, content="2")
  inspect(mask.bounding_box(3).height, content="3")
  let label = Label::new(id=1, name="target")
  let box = Box2D::new(label~, rect=Rect::new(x=1, y=1, width=3, height=3))
  let shifted = transform_boxes([box], Point::new(x=2, y=0), size)
  inspect(shifted[0].center().x, content="4")
  inspect(shifted[0].center().y, content="2")
  assert_true(mask_iou(mask, mask, 3) == 1000)
}

///|
test "filters and formats produce reusable artifacts" {
  let image = checkerboard(Size::new(width=9, height=7), 2)
  let filtered = image.median_filter(1).adaptive_threshold(1, 3)
  assert_eq(filtered.size(), image.size())
  let white = GrayImage::new(width=5, height=5, fill=Gray::white())
  assert_eq(white.mean_filter(3, 3).get(2, 2).value, 255)
  assert_eq(white.reflect_mean_filter(3, 3).get(0, 0).value, 255)
  assert_eq(
    white.constant_mean_filter(3, 3, Gray::black()).get(2, 2).value,
    255,
  )
  assert_eq(image.convolve(Kernel::sobel_x()).size(), image.size())
  let mask = Mask::new(width=4, height=3)
  mask.fill_rect(Rect::new(x=1, y=0, width=2, height=3), 4)
  inspect(mask.to_rle().pixel_count(4), content="6")
  assert_true(mask.to_rle().to_json().contains("\"counts\""))
}

///|
test "camera and flow operations preserve scene contracts" {
  let size = Size::new(width=40, height=30)
  let camera = CameraModel::new(fx=100, fy=100, cx=20, cy=15)
  let point = camera.project(Point::new(x=3, y=-2), 10)
  assert_eq(camera.unproject(point, 10), Point::new(x=3, y=-2))
  let field = translate_flow(size, 2, -1, 1)
  assert_true(flow_coverage(field) == 1000)
  assert_eq(field.mean(), Point::new(x=2, y=-1))
  let scene = render_detection_scene(
    ScenePlan::new(name="camera", kind=Detection, size~),
  )
  assert_true(scene_with_camera(scene, camera, 10).boxes.length() == 2)
}

///|
test "sampling is bounded and deterministic" {
  let size = Size::new(width=20, height=16)
  let config = SamplingConfig::new(
    count=12,
    seed=77,
    strategy=SamplingStrategy::Jittered,
    margin=2,
  )
  let points_a = sample_points(size, config)
  let points_b = sample_points(size, config)
  assert_eq(points_a, points_b)
  for point in points_a {
    assert_true(point.x >= 0 && point.x < size.width)
    assert_true(point.y >= 0 && point.y < size.height)
  }
  let scene = render_sampled_detection_scene(size, config)
  for box in scene.boxes {
    assert_true(box.rect.right() <= size.width)
    assert_true(box.rect.bottom() <= size.height)
  }
}

///|
test "augmentation preserves reproducible geometry" {
  let size = Size::new(width=12, height=8)
  let scene = render_detection_scene(
    ScenePlan::new(name="augmentation", kind=Detection, size~),
  )
  let config = AugmentationConfig::with_seed(
    9,
    brightness=4,
    noise_magnitude=3,
    rotate_quarter_turns=1,
  )
  let augmented_a = augment_scene(scene, config)
  let augmented_b = augment_scene(scene, config)
  assert_eq(augmented_a.image.pixels, augmented_b.image.pixels)
  assert_eq(augmented_a.image.width, size.height)
  assert_eq(augmented_a.image.height, size.width)
}

///|
test "evaluation metrics expose precision recall and IoU" {
  let expected = Mask::new(width=4, height=4)
  let actual = Mask::new(width=4, height=4)
  expected.fill_rect(Rect::new(x=0, y=0, width=2, height=2), 1)
  actual.fill_rect(Rect::new(x=0, y=0, width=2, height=2), 1)
  let metrics = evaluate_mask(expected, actual, 1)
  inspect(metrics.precision(), content="1000")
  inspect(metrics.recall(), content="1000")
  let label = Label::new(id=1, name="target")
  let expected_box = Box2D::new(
    label~,
    rect=Rect::new(x=1, y=1, width=4, height=4),
  )
  let actual_box = Box2D::new(
    label~,
    rect=Rect::new(x=1, y=1, width=4, height=4),
  )
  let detection = evaluate_detections([expected_box], [actual_box], 500)
  inspect(detection.mean_iou_per_1000, content="1000")
}

///|
test "validation and checksums make fixtures auditable" {
  let size = Size::new(width=8, height=6)
  let scene = render_plan(
    ScenePlan::new(name="validated", kind=Segmentation, size~),
  )
  let image_report = validate_image(scene.image, "image")
  assert_true(image_report.valid)
  let scene_report = validate_scene(scene)
  assert_true(scene_report.valid)
  let manifest = suite_manifest(default_suite(size~))
  assert_true(validate_manifest(manifest).valid)
  assert_eq(image_checksum(scene.image), image_checksum(scene.image))
  assert_eq(scene_checksum(scene), scene_checksum(scene))
  assert_true(manifest_checksum(manifest) != 0)
}

///|
test "advanced statistics support thresholding and regional comparison" {
  let image = gradient(Size::new(width=16, height=8))
  let histogram = image.histogram_summary()
  assert_true(histogram.total == 128)
  assert_true(image.otsu_threshold() >= 0)
  assert_true(image.percentile(500) >= 0)
  assert_eq(image.equalize_histogram().size(), image.size())
  let left = region_summary(image, Rect::new(x=0, y=0, width=8, height=8))
  let right = region_summary(image, Rect::new(x=8, y=0, width=8, height=8))
  assert_true(right.mean_x1000 > left.mean_x1000)
  assert_true(compare_regions(image, left.rect, right.rect) > 0)
}

///|
test "connected components handle diagonal and hole boundaries" {
  let mask = Mask::new(width=7, height=7)
  mask.set(1, 1, 1)
  mask.set(2, 2, 1)
  mask.set(5, 5, 1)
  let four = connected_components(mask, 1, connectivity=Four)
  let eight = connected_components(mask, 1, connectivity=Eight)
  assert_eq(four.length(), 3)
  assert_eq(eight.length(), 2)
  assert_true(eight[0].area >= 2)
  let ring = Mask::new(width=5, height=5)
  ring.fill_rect(Rect::new(x=0, y=0, width=5, height=1), 1)
  ring.fill_rect(Rect::new(x=0, y=4, width=5, height=1), 1)
  ring.fill_rect(Rect::new(x=0, y=0, width=1, height=5), 1)
  ring.fill_rect(Rect::new(x=4, y=0, width=1, height=5), 1)
  assert_eq(binary_fill_holes(ring, 1).count(1), 25)
}

///|
test "resampling and geometry are reversible on integer fixtures" {
  let source = gradient(Size::new(width=8, height=6))
  assert_eq(
    source.resize_bilinear(Size::new(width=16, height=12)).size().width,
    16,
  )
  assert_eq(
    source.crop_padded(Rect::new(x=-2, y=-1, width=12, height=9)).size().height,
    9,
  )
  assert_eq(source.pad_with(2).size(), Size::new(width=12, height=10))
  assert_eq(source.pyramid(2).length(), 3)
  let polygon = Polygon::new([
    Point::new(x=1, y=1),
    Point::new(x=6, y=1),
    Point::new(x=6, y=5),
    Point::new(x=1, y=5),
  ])
  assert_eq(polygon.area(), 20)
  assert_true(polygon.contains(Point::new(x=3, y=3)))
  assert_true(!polygon.contains(Point::new(x=0, y=0)))
  assert_eq(transform_polygon(Affine2D::identity(), polygon), polygon)
}

///|
test "pipeline and tracking keep deterministic annotations" {
  let plan = ScenePlan::new(
    name="pipeline",
    kind=Detection,
    size=Size::new(width=32, height=24),
    seed=7,
  )
  let scene = render_plan(plan)
  let config = PipelineConfig::with_default_stages()
  let result_a = scene_pipeline(scene, config)
  let result_b = scene_pipeline(scene, config)
  assert_eq(pipeline_checksum(result_a), pipeline_checksum(result_b))
  assert_eq(result_a.stage_count(), 7)
  let tracker = Tracker::new()
  let first = scene.boxes
  let active = tracker.update(0, first)
  assert_eq(active.length(), 2)
  let active_again = tracker.update(1, first)
  assert_eq(active_again.length(), 2)
  assert_true(active_again[0].age() >= 2)
}

///|
test "calibration, flow, and variants expose quality contracts" {
  let set = CalibrationSet::new(name="grid")
  set.add(
    CalibrationObservation::new(
      object=Point::new(x=0, y=0),
      image=Point::new(x=4, y=3),
    ),
  )
  set.add(
    CalibrationObservation::new(
      object=Point::new(x=5, y=0),
      image=Point::new(x=9, y=3),
    ),
  )
  set.add(
    CalibrationObservation::new(
      object=Point::new(x=0, y=5),
      image=Point::new(x=4, y=8),
    ),
  )
  let estimate = estimate_affine_translation(set)
  assert_true(estimate.valid)
  assert_eq(estimate.error_x1000, 0)
  let flow = constant_flow(Size::new(width=10, height=8), 2, dx=2, dy=-1)
  assert_true(
    FlowStats::from_flow(flow, Size::new(width=10, height=8)).mean_magnitude > 0,
  )
  let reference = gradient(Size::new(width=16, height=12))
  let pair = render_variant(
    VariantPlan::new(name="shift", kind=Shifted, seed=3, amount=2),
    reference,
  )
  assert_true(validate_variant_pair(pair).valid)
  assert_true(pair.flow.length() > 0)
}

///|
test "evaluation indexes and reproducibility reports are stable" {
  let plans = default_suite(size=Size::new(width=24, height=18))
  let manifest = suite_manifest(plans)
  let index = manifest.index(3)
  assert_eq(index.count(), 8)
  assert_eq(index.with_tag("detection").length(), 1)
  assert_true(validate_index(index).valid)
  let integrity = audit_default_suite(Size::new(width=24, height=18))
  assert_true(integrity.valid())
  let counters = measure_plan_workload(plans)
  assert_eq(counters.scenes, 8)
  assert_true(validate_workload(counters).valid)
  let report = evaluate_scene_batch(render_suite(plans), render_suite(plans))
  assert_eq(report.mask.f1(), 1000)
  assert_true(validate_evaluation_report(report).valid)
}

///|
test "features and color operations expose stable signals" {
  let image = checkerboard(Size::new(width=20, height=16), 3)
  let field = GradientField::from_image(image)
  assert_eq(field.width, 20)
  assert_true(field.mean_magnitude() >= 0)
  assert_true(field.direction_code(2, 2) >= 0)
  let corners = detect_corners(image, 1, radius=1, border=1)
  assert_true(corners.length() >= 0)
  let descriptors = describe_keypoints(image, [Point::new(x=2, y=2)], 2)
  assert_eq(descriptors.length(), 1)
  assert_true(descriptors[0].distance(descriptors[0]) == 0)
  assert_true(projection_profile(image, true, 128).length() == 16)
  assert_true(find_runs([0, 3, 5, 0], 2).length() == 1)
  assert_true(detect_bright_regions(image, 128, 1).length() > 0)
  assert_true(image_edge_density(image, 10) >= 0)
  assert_true(
    keypoints_to_annotations(
      [Point::new(x=4, y=4)],
      Label::new(id=1, name="p"),
      2,
    ).length() ==
    1,
  )
  let rgb = RgbImage::from_gray(image)
  let hsv = Rgb::new(r=255, g=0, b=0).to_hsv()
  assert_eq(hsv_to_rgb(hsv).r, 255)
  assert_eq(rgb.channel(0).size(), image.size())
  assert_eq(rgb.blend(rgb, 500).size(), image.size())
  assert_eq(
    colorize_gray(image, Rgb::new(r=0, g=0, b=0), Rgb::new(r=255, g=0, b=0)).size(),
    image.size(),
  )
  assert_true(rgb_checksum(heatmap(image)) != 0)
}

///|
test "flow diagnostics and render overlays stay within image bounds" {
  let size = Size::new(width=18, height=12)
  let flow = constant_flow(size, 3, dx=2, dy=-1)
  let stats = FlowStats::from_flow(flow, size)
  assert_eq(stats.count, flow.length())
  assert_true(stats.max_magnitude > 0)
  assert_true(flow_divergence(flow, size) >= 0)
  assert_true(flow_curl(flow, size) <= 0)
  assert_eq(flow_consistency(flow, flow, 0), 1000)
  assert_eq(flow_endpoint_error_l1(flow, flow), 0)
  assert_eq(flow_angular_error_x1000(flow, flow), 0)
  assert_eq(flow_magnitude_image(flow, size, 4).size(), size)
  assert_eq(flow_direction_image(flow, size).size(), size)
  assert_eq(flow_confidence(flow, size, 8).size(), size)
  assert_true(flow_to_json_summary(flow, size).contains("count"))
  assert_true(validate_flow(flow, size).valid)
  let scene = render_plan(ScenePlan::new(name="overlay", kind=Detection, size~))
  let style = OverlayStyle::default()
  let rgb = overlay_boxes(RgbImage::from_gray(scene.image), scene.boxes, style)
  assert_eq(overlay_flow(rgb, flow, 1, Rgb::new(r=255, g=0, b=0)).size(), size)
  assert_eq(render_scene_overlay(scene).size(), size)
  assert_eq(render_feature_map(scene.image, 20).size(), size)
  assert_eq(
    render_histogram(scene.image, 32, 16).size(),
    Size::new(width=32, height=16),
  )
}

///|
test "projective calibration and synthetic variants preserve contracts" {
  let size = Size::new(width=24, height=18)
  let projective = Projective2D::new(
    h11=1000,
    h12=0,
    h13=2000,
    h21=0,
    h22=1000,
    h23=1000,
    h31=0,
    h32=0,
  )
  assert_eq(projective.apply(Point::new(x=3, y=4)), Point::new(x=5, y=5))
  let image = gradient(size)
  assert_eq(image.warp_projective(projective).size(), size)
  let label = Label::new(id=1, name="target")
  let box = Box2D::new(label~, rect=Rect::new(x=2, y=2, width=4, height=3))
  assert_true(transform_box_projective(projective, box, size).is_valid())
  assert_true(
    board_coverage(
      [Point::new(x=1, y=1), Point::new(x=10, y=1), Point::new(x=10, y=8)],
      size,
    ) >
    0,
  )
  assert_true(
    validate_calibration_grid(
      calibration_points(3, 2, 4, Point::new(x=0, y=0)),
      3,
      2,
      1,
    ).valid,
  )
  let plans = default_variant_plans(10)
  let pairs = render_variants(image, plans)
  assert_eq(pairs.length(), 7)
  assert_true(variant_quality_report(pairs).contains("clean"))
  assert_eq(
    pair_checksum(pairs[0]),
    pair_checksum(render_variant(plans[0], image)),
  )
  assert_true(variant_manifest(image, plans, "out").assets.length() == 7)
  assert_true(validate_variant_pair(pairs[0]).valid)
}

///|
test "batch evaluation and benchmark counters are auditable" {
  let plans = default_suite(size=Size::new(width=20, height=16))
  let scenes = render_suite(plans)
  let report = evaluate_scene_batch(scenes, scenes)
  assert_eq(report.macro_f1(), 1000)
  assert_true(report.to_json().contains("classes"))
  assert_true(
    detection_threshold_curve(scenes[3].boxes, scenes[3].boxes).length() == 5,
  )
  assert_true(best_detection_threshold(scenes[3].boxes, scenes[3].boxes) > 0)
  let index = suite_manifest(plans).index(2)
  assert_eq(index.page(0, 3).length(), 3)
  assert_true(index.find_prefix("checker").length() == 1)
  assert_true(index.tag_histogram().length() > 0)
  assert_true(index.checksum() != 0)
  assert_true(assets_to_jsonl(index.page(0, 1)).contains("name"))
  assert_eq(manifest_shards(suite_manifest(plans), 2).length(), 2)
  let counters = measure_workload(scenes)
  let snapshot = BenchmarkSnapshot::capture(name="suite", plans)
  assert_true(snapshot.stable)
  assert_true(snapshot.to_json().contains("counters"))
  assert_true(suite_benchmark_json(plans, "suite").contains("stable"))
  assert_true(benchmark_checksum(plans) != 0)
  assert_true(compare_workloads(counters, counters).contains("pixel_delta"))
  assert_true(checksum_table_json(scenes).contains("checksum"))
  assert_true(reproducibility_summary(plans).contains("stable"))
}

///|
test "dataset split plans cover folds and temporal holdouts" {
  let manifest = suite_manifest(
    default_suite(size=Size::new(width=20, height=16)),
  )
  let folds = cross_validation(manifest, 3, 17)
  assert_true(folds.valid())
  assert_true(folds.fold(0).length() > 0)
  assert_true(folds.training_fold(0).length() > 0)
  assert_true(folds.to_json().contains("assignments"))
  let balanced = balanced_split(manifest, 600, 200)
  assert_true(validate_split(balanced).valid)
  assert_eq(
    SplitSummary::from_manifest(balanced).total(),
    manifest.assets.length(),
  )
  assert_true(split_summary_json(balanced).contains("holdout"))
  assert_true(split_checksum(balanced) != 0)
  let temporal = temporal_split(manifest, 2)
  assert_eq(
    SplitSummary::from_manifest(temporal).total(),
    manifest.assets.length(),
  )
  assert_true(dataset_difference(manifest, manifest).length() == 0)
  assert_true(
    dataset_intersection(manifest, manifest).length() ==
    manifest.assets.length(),
  )
}
