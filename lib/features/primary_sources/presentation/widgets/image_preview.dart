import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:image/image.dart' as img;
import 'package:flutter/material.dart';
import 'package:revelation/l10n/app_localizations.dart';
import 'package:revelation/features/primary_sources/presentation/bloc/image_preview_controller.dart';
import 'package:revelation/shared/models/description_kind.dart';
import 'package:revelation/shared/models/page_word.dart';
import 'package:revelation/shared/models/verse.dart';
import 'package:revelation/shared/utils/links_utils.dart';
import 'package:revelation/features/primary_sources/presentation/widgets/image_preview_painters.dart';
import 'package:vector_math/vector_math_64.dart' as math;

const invertMatrix = <double>[
  -1, 0, 0, 0, 255, // R = 255 - R
  0, -1, 0, 0, 255, // G = 255 - G
  0, 0, -1, 0, 255, // B = 255 - B
  0, 0, 0, 1, 0, // A = A
];

const grayscaleMatrix = <double>[
  0.2126, 0.7152, 0.0722, 0, 0, // R
  0.2126, 0.7152, 0.0722, 0, 0, // G
  0.2126, 0.7152, 0.0722, 0, 0, // B
  0, 0, 0, 1, 0, // A
];

class ImagePreview extends StatefulWidget {
  final Uint8List imageData;
  final String imageName;
  final ImagePreviewController controller;
  final bool pipetteMode;
  final bool selectAreaMode;
  final bool isNegative;
  final bool isMonochrome;
  final double brightness;
  final double contrast;
  final Rect? replaceRegion;
  final Color colorToReplace;
  final Color newColor;
  final double tolerance;
  final bool showWordSeparators;
  final bool showStrongNumbers;
  final bool showVerseNumbers;
  final List<PageWord> words;
  final List<Verse> verses;
  final DescriptionKind currentDescriptionType;
  final int? currentDescriptionNumber;
  final int? selectedVerseIndex;
  final ValueChanged<Rect?> onFinishSelectAreaMode;
  final ValueChanged<Color?> onFinishPipetteMode;
  final ValueChanged<int> onWordTap;
  final ValueChanged<int> onVerseTap;
  final ValueChanged<int> onStrongNumberTap;
  final VoidCallback onRestorePositionAndScale;
  final Future<ui.Image> Function(Uint8List) decodeImage;

  const ImagePreview({
    required this.imageData,
    required this.imageName,
    required this.controller,
    required this.pipetteMode,
    required this.selectAreaMode,
    required this.isNegative,
    required this.isMonochrome,
    required this.brightness,
    required this.contrast,
    required this.replaceRegion,
    required this.colorToReplace,
    required this.newColor,
    required this.tolerance,
    required this.showWordSeparators,
    required this.showStrongNumbers,
    required this.showVerseNumbers,
    required this.words,
    required this.verses,
    required this.currentDescriptionType,
    required this.currentDescriptionNumber,
    required this.onFinishSelectAreaMode,
    required this.onFinishPipetteMode,
    required this.onWordTap,
    required this.onVerseTap,
    required this.onStrongNumberTap,
    required this.onRestorePositionAndScale,
    this.decodeImage = decodeImageFromList,
    this.selectedVerseIndex,
    super.key,
  });

  @override
  ImagePreviewState createState() => ImagePreviewState();
}

class ImagePreviewState extends State<ImagePreview> {
  String? _imageName;
  img.Image? _original;
  Offset? _start;
  Offset? _end;
  Size? _lastContainerSize;
  ui.Image? _decodedImage;
  Size? _appliedViewport;
  bool _decodeFailed = false;
  List<SingleLine>? _lines;
  List<TextLabel>? _strongLabels;
  int _decodeRequestId = 0;

  @override
  void initState() {
    super.initState();
    _original = null;
    _imageName = null;
    _lines = _prepareWordSeparators(widget.words);
    _strongLabels = _preparStrongNumbers(widget.words);
    _decodeImage();
  }

  @override
  void didUpdateWidget(covariant ImagePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    _lines = _prepareWordSeparators(widget.words);
    _strongLabels = _preparStrongNumbers(widget.words);
    final imageChanged =
        oldWidget.imageName != widget.imageName ||
        !identical(oldWidget.imageData, widget.imageData);
    if (imageChanged || oldWidget.controller != widget.controller) {
      _start = null;
      _end = null;
      _imageName = null;
      _original = null;
      _decodedImage?.dispose();
      _decodedImage = null;
      _appliedViewport = null;
      _decodeFailed = false;
      widget.controller.resetImageSize();
      _decodeImage();
    }
  }

  @override
  void dispose() {
    _decodedImage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final currentSize = Size(constraints.maxWidth, constraints.maxHeight);
        if (_lastContainerSize != currentSize) {
          _lastContainerSize = currentSize;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _applyGeometry();
          });
        }

        if (_decodeFailed) {
          return Center(
            child: Text(AppLocalizations.of(context)!.image_not_loaded),
          );
        }
        if (_appliedViewport == null || widget.controller.imageSize == null) {
          return Container(
            color: colorScheme.surface,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final manuscript = Semantics(
          image: true,
          child: RawImage(image: _decodedImage),
        );
        Widget imageWidget;
        Widget wrapped;

        if (widget.selectAreaMode) {
          imageWidget = GestureDetector(
            onPanStart: (details) {
              final coord = _getCursorCoord(details.globalPosition);
              setState(() {
                _start = Offset(coord.x.toDouble(), coord.y.toDouble());
                _end = _start;
              });
            },
            onPanUpdate: (details) {
              final coord = _getCursorCoord(details.globalPosition);
              setState(() {
                _end = Offset(coord.x.toDouble(), coord.y.toDouble());
              });
            },
            onPanEnd: (details) {
              if (_start != null && _end != null) {
                final rect = createNonZeroRect(_start!, _end!);
                widget.onFinishSelectAreaMode(rect);
                setState(() {
                  _start = null;
                  _end = null;
                });
              }
            },
            child: Stack(
              children: [
                manuscript,
                if (_start != null && _end != null)
                  Positioned(
                    left: _start!.dx < _end!.dx ? _start!.dx : _end!.dx,
                    top: _start!.dy < _end!.dy ? _start!.dy : _end!.dy,
                    width: (_start!.dx - _end!.dx).abs(),
                    height: (_start!.dy - _end!.dy).abs(),
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: colorScheme.primary,
                          width: 2,
                        ),
                        color: colorScheme.onSurface.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
              ],
            ),
          );
          wrapped = imageWidget;
        } else if (widget.pipetteMode) {
          imageWidget = manuscript;
          wrapped = imageWidget;
        } else {
          // Color replacement and filters
          imageWidget = Stack(
            children: [
              manuscript,
              if (widget.tolerance > 0 && widget.replaceRegion != null)
                FutureBuilder<Uint8List>(
                  future: _createModifiedRegionImage(
                    region: widget.replaceRegion!,
                    data: widget.imageData,
                    target: widget.colorToReplace,
                    replacement: widget.newColor,
                    tolerance: widget.tolerance,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done ||
                        snapshot.data == null) {
                      return const SizedBox.shrink();
                    }
                    return Positioned(
                      left: widget.replaceRegion!.left,
                      top: widget.replaceRegion!.top,
                      child: Image.memory(snapshot.data!),
                    );
                  },
                ),
            ],
          );

          // Apply brightness and contrast filter
          double contrastFactor = widget.contrast / 100.0;
          double brightnessOffset = widget.brightness * 2.55;
          double offset = 128 - contrastFactor * 128 + brightnessOffset;
          List<double> brightnessContrastMatrix = [
            contrastFactor, 0, 0, 0, offset, // R
            0, contrastFactor, 0, 0, offset, // G
            0, 0, contrastFactor, 0, offset, // B
            0, 0, 0, 1, 0, // A
          ];
          imageWidget = ColorFiltered(
            colorFilter: ColorFilter.matrix(brightnessContrastMatrix),
            child: imageWidget,
          );

          // Apply invert filter if enabled
          if (widget.isNegative) {
            imageWidget = ColorFiltered(
              colorFilter: const ColorFilter.matrix(invertMatrix),
              child: imageWidget,
            );
          }

          // Apply monochrome filter if enabled
          if (widget.isMonochrome) {
            imageWidget = ColorFiltered(
              colorFilter: const ColorFilter.matrix(grayscaleMatrix),
              child: imageWidget,
            );
          }

          final imgSize = widget.controller.imageSize!;
          final Widget contentStack = Center(
            child: SizedBox(
              width: imgSize.width,
              height: imgSize.height,
              child: Stack(
                children: [
                  // Base image
                  Positioned.fill(child: imageWidget),

                  if (widget.verses.isNotEmpty && widget.showVerseNumbers)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: RelativeVersesPainter(
                          verses: widget.verses,
                          selectedVerseIndex: widget.selectedVerseIndex,
                        ),
                      ),
                    ),

                  // Draw multiple word separators (lines)
                  if (widget.showWordSeparators && _lines != null)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: RelativeLinesPainter(lines: _lines!),
                      ),
                    ),

                  // Draw multiple Strong's numbers (texts)
                  if (widget.showStrongNumbers && _strongLabels != null)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: RelativeTextsPainter(
                          texts: _strongLabels!,
                          selectedNumber:
                              (widget.currentDescriptionType ==
                                      DescriptionKind.strongNumber &&
                                  widget.currentDescriptionNumber != null)
                              ? widget.currentDescriptionNumber
                              : null,
                        ),
                      ),
                    ),

                  // Draw rectangles for selected word
                  _buildSelectedWordRects(),
                ],
              ),
            ),
          );

          wrapped = contentStack;
        }

        // Single GestureDetector
        final Widget gestureWrapped = GestureDetector(
          // A semantic tap targets the center of the whole canvas. Only
          // pointer taps carry the position of a word or verse label.
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTapDown: (TapDownDetails details) async {
            if (await _handlePipetteModeTap(details.globalPosition)) {
              return;
            }
            if (_handleSelectArea()) {
              return;
            }
            if (_handleTapOnVerseLabels(details.globalPosition)) {
              return;
            }
            if (_handleTapOnStrongNumbers(details.globalPosition)) {
              return;
            }
            if (_handleTapOnWords(details.globalPosition)) {
              return;
            }
          },
          child: Center(
            child: Container(color: colorScheme.surface, child: wrapped),
          ),
        );

        return MouseRegion(
          cursor: widget.selectAreaMode
              ? SystemMouseCursors.precise
              : widget.pipetteMode
              ? SystemMouseCursors.precise
              : SystemMouseCursors.grab,
          child: InteractiveViewer(
            transformationController:
                widget.controller.transformationController,
            minScale: widget.controller.minScale,
            maxScale: widget.controller.maxScale,
            constrained: false,
            child: gestureWrapped,
          ),
        );
      },
    );
  }

  LocalCoord _getCursorCoord(Offset globalPosition) {
    final renderBox = context.findRenderObject() as RenderBox;
    final local = renderBox.globalToLocal(globalPosition);
    final matrix = widget.controller.transformationController.value;
    final inverseMatrix = Matrix4.inverted(matrix);
    final localPoint = Offset(local.dx, local.dy);
    final transformed = inverseMatrix.transform3(
      math.Vector3(localPoint.dx, localPoint.dy, 0),
    );
    final px = transformed.x
        .clamp(0, widget.controller.imageSize!.width - 1)
        .round();
    final py = transformed.y
        .clamp(0, widget.controller.imageSize!.height - 1)
        .round();
    return LocalCoord(px, py);
  }

  Future<void> _decodeImage() async {
    final requestId = ++_decodeRequestId;
    try {
      final image = await widget.decodeImage(widget.imageData);
      if (!mounted || requestId != _decodeRequestId) {
        image.dispose();
        return;
      }
      _decodedImage = image;
    } catch (_) {
      if (mounted && requestId == _decodeRequestId) {
        setState(() => _decodeFailed = true);
      }
      return;
    }
    _applyGeometry();
  }

  void _applyGeometry() {
    final image = _decodedImage;
    final viewportSize = _lastContainerSize;
    if (image == null ||
        viewportSize == null ||
        !viewportSize.isFinite ||
        viewportSize.isEmpty) {
      return;
    }
    final previous = _appliedViewport;
    if (previous != null &&
        previous.width == viewportSize.width &&
        (previous.height - viewportSize.height).abs() <= 40) {
      return;
    }
    widget.controller.setImageSize(
      Size(image.width.toDouble(), image.height.toDouble()),
      viewportSize.width,
      viewportSize.height,
      recalc: previous != null,
    );
    if (previous == null) widget.onRestorePositionAndScale();
    setState(() => _appliedViewport = viewportSize);
  }

  Future<Uint8List> _createModifiedRegionImage({
    required Rect region,
    required Uint8List data,
    required Color target,
    required Color replacement,
    required double tolerance,
  }) async {
    if (tolerance == 0) return Uint8List(0);
    if (_imageName == null ||
        _original == null ||
        _imageName != widget.imageName) {
      _original = img.decodeImage(data);
      _imageName = widget.imageName;
    }

    final int startX = region.left.toInt().clamp(0, _original!.width - 1);
    final int startY = region.top.toInt().clamp(0, _original!.height - 1);
    final int width = (region.width.toInt()).clamp(
      0,
      _original!.width - startX,
    );
    final int height = (region.height.toInt()).clamp(
      0,
      _original!.height - startY,
    );

    if (width <= 0 || height <= 0) return Uint8List(0);

    final img.Image regionImage = img.copyCrop(
      _original!,
      x: startX,
      y: startY,
      width: width,
      height: height,
    );

    final int r0 = (target.r * 255).round();
    final int g0 = (target.g * 255).round();
    final int b0 = (target.b * 255).round();
    final int replacementR = (replacement.r * 255).round();
    final int replacementG = (replacement.g * 255).round();
    final int replacementB = (replacement.b * 255).round();
    final double tolSq = tolerance * tolerance;

    for (int y = 0; y < regionImage.height; y++) {
      for (int x = 0; x < regionImage.width; x++) {
        final img.Pixel px = regionImage.getPixel(x, y);
        final int r = px.r.toInt(), g = px.g.toInt(), b = px.b.toInt();
        final int dr = r - r0, dg = g - g0, db = b - b0;
        if (dr * dr + dg * dg + db * db <= tolSq) {
          regionImage.setPixelRgba(
            x,
            y,
            replacementR,
            replacementG,
            replacementB,
            px.a,
          );
        }
      }
    }

    final result = Uint8List.fromList(img.encodePng(regionImage));
    return result;
  }

  Widget _buildSelectedWordRects() {
    if (widget.currentDescriptionType != DescriptionKind.word ||
        widget.currentDescriptionNumber == null ||
        widget.words.isEmpty) {
      return const SizedBox.shrink();
    }

    final int idx = widget.currentDescriptionNumber!;
    if (idx < 0 || idx >= widget.words.length) {
      return const SizedBox.shrink();
    }

    final selectedWord = widget.words[idx];
    if (selectedWord.rectangles.isEmpty) {
      return const SizedBox.shrink();
    }

    final List<Widget> layers = [];

    if (selectedWord.sn != null) {
      final snRects = widget.words
          .where((w) => w.sn != null && w.sn == selectedWord.sn)
          .expand((w) => w.rectangles)
          .toList();
      if (snRects.isNotEmpty) {
        layers.add(
          Positioned.fill(
            child: CustomPaint(
              painter: RelativeRectsDashedPainter(
                rects: snRects,
                color: Colors.blue.withAlpha(45),
              ),
            ),
          ),
        );
      }
    }

    layers.add(
      Positioned.fill(
        child: CustomPaint(
          painter: RelativeRectsPainter(
            rects: selectedWord.rectangles,
            color: Colors.blue.withAlpha(25),
          ),
        ),
      ),
    );

    if (layers.isEmpty) {
      return const SizedBox.shrink();
    }
    return Stack(children: layers);
  }

  Future<bool> _handlePipetteModeTap(Offset globalPosition) async {
    if (!widget.pipetteMode) return false;
    final image = _decodedImage;
    if (image == null || widget.controller.imageSize == null) return true;
    final coord = _getCursorCoord(globalPosition);
    // The pixel read may outlive a page change. Retain its image until it finishes.
    final sample = image.clone();
    try {
      final data = await sample.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (!mounted ||
          !identical(image, _decodedImage) ||
          !widget.pipetteMode ||
          data == null) {
        return true;
      }
      final offset = (coord.y * sample.width + coord.x) * 4;
      widget.onFinishPipetteMode(
        Color.fromARGB(
          data.getUint8(offset + 3),
          data.getUint8(offset),
          data.getUint8(offset + 1),
          data.getUint8(offset + 2),
        ),
      );
    } finally {
      sample.dispose();
    }
    return true;
  }

  bool _handleSelectArea() {
    if (widget.selectAreaMode) {
      return true;
    }
    return false;
  }

  bool _handleTapOnVerseLabels(Offset globalPosition) {
    if (!widget.showVerseNumbers ||
        widget.controller.imageSize == null ||
        widget.verses.isEmpty) {
      return false;
    }

    final LocalCoord coord = _getCursorCoord(globalPosition);
    final imgSize = widget.controller.imageSize!;
    final tapPoint = Offset(coord.x.toDouble(), coord.y.toDouble());

    for (int i = 0; i < widget.verses.length; i++) {
      final verse = widget.verses[i];
      final labelRect = RelativeVersesPainter.getLabelRect(verse, imgSize);
      if (labelRect.contains(tapPoint)) {
        widget.onVerseTap(i);
        return true;
      }
    }

    return false;
  }

  bool _handleTapOnWords(Offset globalPosition) {
    if (widget.controller.imageSize == null) {
      return false;
    }
    if (widget.words.isEmpty) {
      return false;
    }

    final LocalCoord coord = _getCursorCoord(globalPosition);
    final imgWidth = widget.controller.imageSize!.width;
    final imgHeight = widget.controller.imageSize!.height;
    final Size imgSize = Size(imgWidth, imgHeight);
    final tap = Offset(coord.x.toDouble(), coord.y.toDouble());
    const double extra = 4.0;
    int? paddedMatch;
    int? exactMatch;
    var smallestArea = double.infinity;

    for (int wi = 0; wi < widget.words.length; wi++) {
      final pw = widget.words[wi];
      for (final r in pw.rectangles) {
        final bounds = Rect.fromPoints(
          Offset(imgSize.width * r.startX, imgSize.height * r.startY),
          Offset(imgSize.width * r.endX, imgSize.height * r.endY),
        );
        if (coord.x < bounds.left - extra ||
            coord.x > bounds.right + extra ||
            coord.y < bounds.top - extra ||
            coord.y > bounds.bottom + extra) {
          continue;
        }
        paddedMatch ??= wi;

        // A small correction can overlap the bounding rectangle of a full word.
        final area = bounds.width * bounds.height;
        if (bounds.contains(tap) && area < smallestArea) {
          exactMatch = wi;
          smallestArea = area;
        }
      }
    }
    final match = exactMatch ?? paddedMatch;
    if (match == null) return false;
    widget.onWordTap(match);
    return true;
  }

  bool _handleTapOnStrongNumbers(Offset globalPosition) {
    if (widget.controller.imageSize == null) {
      return false;
    }
    if (_strongLabels == null) {
      return false;
    }
    if (!widget.showStrongNumbers) {
      return false;
    }

    final LocalCoord coord = _getCursorCoord(globalPosition);
    final imgWidth = widget.controller.imageSize!.width;
    final imgHeight = widget.controller.imageSize!.height;
    final Size imgSize = Size(imgWidth, imgHeight);

    for (final t in _strongLabels!) {
      final double fontSize = imgSize.height * t.fontSizeFrac;
      final double dx = imgSize.width * t.positionX + (fontSize * 0.2);
      final double dy = imgSize.height * t.positionY - (fontSize * 1.2);
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: t.text,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      final double left = dx;
      final double top = dy;
      final double right = left + tp.width;
      final double bottom = top + tp.height;
      const double extra = 4.0;
      final hitLeft = left - extra;
      final hitTop = top - extra;
      final hitRight = right + extra;
      final hitBottom = bottom + extra;

      if (coord.x >= hitLeft &&
          coord.x <= hitRight &&
          coord.y >= hitTop &&
          coord.y <= hitBottom) {
        final int? number = int.tryParse(t.text);
        if (number != null) {
          widget.onStrongNumberTap(number);
          return true;
        }
      }
    }
    return false;
  }

  List<SingleLine> _prepareWordSeparators(List<PageWord> words) {
    List<SingleLine> result = [];
    for (var word in words) {
      if (word.rectangles.isNotEmpty) {
        SingleLine firstLine = SingleLine(
          word.rectangles[0].startX,
          word.rectangles[0].startY,
          word.rectangles[0].startX,
          word.rectangles[0].endY,
        );
        SingleLine lastLine = SingleLine(
          word.rectangles[word.rectangles.length - 1].endX,
          word.rectangles[word.rectangles.length - 1].startY,
          word.rectangles[word.rectangles.length - 1].endX,
          word.rectangles[word.rectangles.length - 1].endY,
        );
        result.add(firstLine);
        result.add(lastLine);
      }
    }
    return result;
  }

  List<TextLabel> _preparStrongNumbers(List<PageWord> words) {
    List<TextLabel> result = [];
    for (var word in words) {
      if (word.sn != null && word.rectangles.isNotEmpty) {
        TextLabel strongLabel = TextLabel(
          word.sn.toString(),
          word.rectangles[0].startX + word.snXshift,
          word.rectangles[0].startY,
        );
        result.add(strongLabel);
      }
    }
    return result;
  }
}
