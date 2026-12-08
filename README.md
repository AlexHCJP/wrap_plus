# Wrap Plus

<div align="center">
  <a href="https://pub.dev/packages/wrap_plus">
    <img src="https://img.shields.io/pub/v/wrap_plus?label=Pub&logo=dart" alt="Pub Package" />
  </a>
  <a href="https://pub.dev/packages/wrap_plus">
    <img src="https://img.shields.io/pub/likes/wrap_plus?style=flat&logo=dart&label=Likes" alt="Pub Likes" />
  </a>
  <a href="https://pub.dev/packages/wrap_plus/score">
    <img src="https://img.shields.io/pub/points/wrap_plus?label=Score&logo=dart" alt="Pub Score" />
  </a>
  <a href="https://pub.dev/packages/wrap_plus">
    <img src="https://img.shields.io/pub/dm/wrap_plus?style=flat&color=blue&logo=dart&label=Downloads" alt="Pub Monthly Downloads" />
  </a>
  <a href="https://github.com/bangertstudio-kz/wrap_plus">
    <img src="https://img.shields.io/github/stars/bangertstudio-kz/wrap_plus?style=flat&logo=github&colorB=deeppink&label=Stars" alt="Star on Github" />
  </a>
  <a href="https://github.com/bangertstudio-kz/wrap_plus/issues">
    <img src="https://img.shields.io/github/issues/bangertstudio-kz/wrap_plus?label=Issues&logo=github&color=purple" alt="Issues" />
  </a>
  <a href="https://github.com/bangertstudio-kz/wrap_plus/actions/workflows/checkout.yml">
    <img src="https://github.com/bangertstudio-kz/wrap_plus/actions/workflows/checkout.yml/badge.svg" alt="Build Status" />
  </a>
  <a href="https://codecov.io/gh/AlexHCJP/wrap_plus">
    <img src="https://img.shields.io/codecov/c/github/AlexHCJP/wrap_plus?label=Coverage&logo=codecov" alt="Coverage" />
  </a>
  <a href="https://github.com/bangertstudio-kz/wrap_plus/blob/HEAD/LICENSE">
    <img src="https://img.shields.io/github/license/bangertstudio-kz/wrap_plus?label=License&color=red&logo=Leanpub" alt="License" />
  </a>
  <a href="https://pub.dev/packages/wrap_plus">
    <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows%20%7C%20Linux-blue.svg?logo=flutter" alt="Platform" />
  </a>
</div>

A drop-in replacement for Flutter's `Wrap` that can limit the number of lines and keep an overflow widget (a `+3`, `...` or "Show all" chip) visible at the end of the last allowed line.

---

## Features

* **Same API as `Wrap`**: `direction`, `alignment`, `spacing`, `runAlignment`, `runSpacing`, `crossAxisAlignment`, `textDirection`, `verticalDirection`, `clipBehavior`
* **`maxLines`**: limit the number of runs; children that don't fit are not painted
* **`overflowWidget`**: always shown as the last item when something was cut off. If it doesn't fit, trailing children of the last line are removed to make room
* **Hidden when not needed**: the overflow widget disappears when all children fit
* **No dependencies** besides Flutter itself

---

## Installation

Add the dependency in your `pubspec.yaml`:

```yaml
dependencies:
  wrap_plus: latest_version
```

Then run:

```bash
flutter pub get
```

---

## Usage

```dart
import 'package:wrap_plus/wrap_plus.dart';

WrapPlus(
  spacing: 4,
  runSpacing: 4,
  maxLines: 2,
  overflowWidget: const Chip(label: Text('...')),
  children: [
    for (final tag in tags) Chip(label: Text(tag)),
  ],
)
```

---

## Examples

All examples live in [`example/main.dart`](example/main.dart).

### Interests

Lime interest chips with a `...` chip, limited to one line, two lines and unlimited.

<img src="screenshots/interests.png" width="380" alt="Interests" />

### Show all

Tags collapsed to two lines. The overflow widget is a button that expands the list by setting `maxLines` to `null`.

<img src="screenshots/show_all.png" width="380" alt="Show all" />

### Wrap vs WrapPlus

The same tags in a plain `Wrap` and in `WrapPlus(maxLines: 2)`. `#testing` stays because `...` fits next to it; `#performance` and the rest are cut.

<img src="screenshots/comparison.png" width="380" alt="Wrap vs WrapPlus" />

### Avatars

A single centered line of avatars ending with a `+` circle.

<img src="screenshots/avatars.png" width="380" alt="Avatars" />

If everything fits into `maxLines`, the overflow widget is not shown.

---

## API Reference

* **`WrapPlus`**: the widget. Takes every `Wrap` parameter plus:

    * `int? maxLines`: maximum number of runs, `null` for unlimited
    * `Widget? overflowWidget`: shown last when children were cut off; only used together with `maxLines`

* **`RenderWrapPlus`**: the render object behind `WrapPlus`, for custom render-level use.

---

## Codecov

![Codecov](https://codecov.io/gh/AlexHCJP/wrap_plus/graphs/sunburst.svg)
