import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

class DrawerItem extends StatelessWidget {
  final String assetPath;
  final String text;
  final VoidCallback onClick;

  const DrawerItem({
    super.key,
    required this.assetPath,
    required this.text,
    required this.onClick,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final backgroundColor = colorScheme.primary.withValues(alpha: 0.25);
    final contentColor = colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
      child: InkWell(
        onTap: onClick,
        mouseCursor: SystemMouseCursors.click,
        borderRadius: BorderRadius.circular(8.0),
        splashColor: colorScheme.primary.withValues(alpha: 0.12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(8.0),
          ),
          child: Row(
            children: [
              SvgPicture(
                _DrawerIconLoader(assetPath, DefaultAssetBundle.of(context)),
                width: 24.0,
                height: 24.0,
                colorFilter: ColorFilter.mode(contentColor, BlendMode.srcIn),
              ),
              const SizedBox(width: 16.0),
              Expanded(
                child: Text(
                  text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: contentColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// A failed asset Future must not enter flutter_svg's pending cache. Its
// listeners can propagate the error even when the widget has an errorBuilder.
class _DrawerIconLoader extends SvgAssetLoader {
  const _DrawerIconLoader(String path, AssetBundle bundle)
    : super(path, assetBundle: bundle);

  @override
  Future<ByteData> loadBytes(BuildContext? context) async {
    final theme = getTheme(context);
    final bundle = assetBundle!;
    String source;
    try {
      source = await bundle.loadString(assetName);
      if (!source.contains('<svg') || !source.contains('</svg>')) {
        throw const FormatException('Missing SVG document');
      }
    } on FlutterError {
      source = _fallback(bundle);
    } on Exception {
      source = _fallback(bundle);
    }
    return SvgStringLoader(source, theme: theme).loadBytes(null);
  }

  String _fallback(AssetBundle bundle) {
    // CachingAssetBundle retains failed loadString futures. Retry on reopening.
    bundle.evict(assetName);
    return assetName == 'assets/images/UI/bible.svg'
        ? _bibleIcon
        : '<svg viewBox="0 0 24 24"></svg>';
  }

  // The original bible.svg silhouette, also available without a network fetch.
  static const _bibleIcon =
      '<svg viewBox="0 0 24 24"><path d="M6 22h15v-2H6.012C5.55 19.988 5 '
      '19.805 5 19s.55-.988 1.012-1H21V4a2 2 0 0 0-2-2H6c-1.206 0-3 .799-3 '
      '3v14c0 2.201 1.794 3 3 3zM8 7h3V5h2v2h3v2h-3v6h-2V9H8V7z"/></svg>';
}
