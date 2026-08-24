///|
fn verify_boundary_case(index : Int) -> Unit raise {
  let width = index % 17
  let height = index * 7 % 13
  let size = Size::new(width~, height~)
  let image = GrayImage::new(width~, height~, fill=Gray::new(index * 19 - 80))
  assert_eq(image.size(), size)
  assert_true(!image.in_bounds(-1, -1))
  assert_true(!image.in_bounds(width, height))
  image.set(-1, -1, Gray::white())
  image.set(width, height, Gray::black())
  let pad = index % 5
  let padded = image.pad(pad, Gray::new(index))
  assert_eq(padded.width, width + pad * 2)
  assert_eq(padded.height, height + pad * 2)
  let crop = image.crop(
    Rect::new(x=-pad, y=pad - 2, width=width + pad + 3, height=height + 4),
  )
  assert_true(crop.width >= 0 && crop.height >= 0)
  let resized = image.resize_nearest(
    Size::new(width=index * 3 % 11, height=index * 5 % 9),
  )
  assert_true(resized.width >= 0 && resized.height >= 0)
  let rotated = image.rotate(index % 8)
  if index % 2 == 0 {
    assert_eq(rotated.width, width)
    assert_eq(rotated.height, height)
  } else {
    assert_eq(rotated.width, height)
    assert_eq(rotated.height, width)
  }
  let translated = image.translate(index % 7 - 3, index % 5 - 2, Gray::black())
  assert_eq(translated.size(), size)
  let stats = image.stats()
  assert_true(stats.count == width * height)
  assert_true(stats.min >= 0 && stats.max <= 255)
  assert_true(stats.dynamic_range() >= 0)
  let mask = Mask::new(width~, height~)
  let label = index % 9
  mask.fill_rect(
    Rect::new(x=-2, y=-3, width=width + 5, height=height + 6),
    label,
  )
  assert_eq(mask.count(label), width * height)
  let box = Box2D::new(
    label=Label::new(id=index % 4, name="boundary"),
    rect=Rect::new(x=-1, y=-1, width=width + 2, height=height + 2),
  )
  assert_true(box.clip(size).rect.width >= 0)
  let flow = constant_flow(
    size,
    index % 4 + 1,
    dx=index % 5 - 2,
    dy=index % 7 - 3,
  )
  assert_true(flow.length() >= 0)
  assert_eq(image.edge_map(index * 23 % 280).size(), size)
}

///|
test "degenerate dimensions remain safe" {
  for index in 0..<128 {
    verify_boundary_case(index)
  }
}

///|
test "negative and oversized geometry is clipped" {
  let size = Size::new(width=16, height=11)
  for index in 0..<64 {
    let rect = Rect::new(
      x=index - 32,
      y=32 - index,
      width=index % 23 - 4,
      height=index % 19 - 3,
    )
    let clipped = clamp_rect(rect, size)
    assert_true(clipped.x >= 0 && clipped.y >= 0)
    assert_true(clipped.right() <= size.width)
    assert_true(clipped.bottom() <= size.height)
  }
}

///|
test "filters preserve dimensions at every radius" {
  let source = target_scene(Size::new(width=19, height=13), seed=31)
  for radius in 0..<5 {
    assert_eq(source.erode(radius).size(), source.size())
    assert_eq(source.dilate(radius).size(), source.size())
    assert_eq(source.open(radius).size(), source.size())
    assert_eq(source.close(radius).size(), source.size())
    assert_eq(box_blur(source, radius).size(), source.size())
  }
}

///|
test "seeded effects are reproducible for a sample grid" {
  for seed in 0..<64 {
    let source = gradient(Size::new(width=11, height=7))
    let stable_seed : UInt = seed.reinterpret_as_uint()
    let noisy_a = add_uniform_noise(source, seed=stable_seed, magnitude=19)
    let noisy_b = add_uniform_noise(source, seed=stable_seed, magnitude=19)
    assert_eq(noisy_a.pixels, noisy_b.pixels)
    assert_eq(
      add_salt_pepper(source, seed=stable_seed, amount_per_1000=200).size(),
      source.size(),
    )
  }
}

///|
test "annotation and exporter boundaries are stable" {
  let size = Size::new(width=7, height=5)
  let label = Label::new(id=2, name="fixture")
  for index in 0..<32 {
    let box = Box2D::new(
      label~,
      rect=Rect::new(
        x=index - 4,
        y=index % 6 - 2,
        width=index % 9,
        height=index % 8,
      ),
    )
    assert_true(box.to_yolo(size).contains("2 "))
    assert_true(box.iou(box) >= 0)
    let mask = box.rect.to_mask(size, index % 4)
    assert_true(mask.to_pgm().contains("P2"))
    assert_eq(mask_iou(mask, mask, index % 4), 1000)
  }
}

///|
test "dataset operations partition without loss" {
  let manifest = suite_manifest(
    default_suite(size=Size::new(width=32, height=24)),
  )
  for train_rate in [0, 250, 500, 750, 1000] {
    let split = split_manifest(manifest, train_rate, 150)
    assert_eq(split.total(), manifest.assets.length())
    assert_true(manifest.has_unique_names())
  }
}
