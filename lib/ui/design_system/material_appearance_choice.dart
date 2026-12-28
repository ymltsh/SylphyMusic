import 'package:flutter/material.dart';

import '../../core/appearance.dart';
import 'glass_surface.dart';
import 'iconography.dart';

/// Compact preview row for appearance preferences. The title remains the only
/// visible label; selected state is conveyed by a check and ListTile semantics.
/// Both Settings and OOBE own persistence and availability.
abstract class AppearancePreviewChoice extends StatelessWidget {
  const AppearancePreviewChoice({
    super.key,
    required this.selected,
    required this.onTap,
  });

  static const previewWidth = 64.0;
  static const dividerStart = 92.0; // 16 padding + 64 preview + 12 gap.
  static const dividerEnd = 16.0;

  final bool selected;
  final VoidCallback? onTap;

  Key get tileKey;
  String get label;
  Widget get preview;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      key: tileKey,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minTileHeight: 56,
      minVerticalPadding: 7,
      minLeadingWidth: previewWidth,
      horizontalTitleGap: 12,
      visualDensity: VisualDensity.standard,
      leading: ExcludeSemantics(
        child: SizedBox(
          width: previewWidth,
          height: 42,
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(
                color: onTap == null
                    ? Theme.of(context).disabledColor
                    : colors.onSurfaceVariant,
              ),
              child: preview,
            ),
          ),
        ),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      selected: selected,
      selectedColor: colors.onSurface,
      selectedTileColor: Colors.transparent,
      enabled: onTap != null,
      trailing: SizedBox.square(
        dimension: 24,
        child: selected
            ? ExcludeSemantics(
                child: SylphyIcon(
                  Icons.check_rounded,
                  key: const ValueKey('appearance-preview-selected'),
                  color: colors.primary,
                  size: 22,
                ),
              )
            : null,
      ),
      onTap: onTap,
    );
  }
}

/// Same live material renderer on both appearance pages.
class MaterialAppearanceChoice extends AppearancePreviewChoice {
  const MaterialAppearanceChoice({
    super.key,
    required this.material,
    required super.selected,
    required super.onTap,
  });

  final UiSurfaceMaterial material;

  @override
  Key get tileKey => ValueKey('surface-material-${material.name}');

  @override
  String get label => switch (material) {
    UiSurfaceMaterial.standard => '标准',
    UiSurfaceMaterial.liquidGlass => 'Liquid Glass',
    UiSurfaceMaterial.hyperGlass => 'Hyper Glass',
    UiSurfaceMaterial.softGlass => '柔光玻璃',
  };

  @override
  Widget get preview => _MaterialPreview(material: material);
}

/// A real three-glyph sample of each icon family, independent of the currently
/// selected family. Shared by the setup wizard and the theme settings page.
class IconAppearanceChoice extends AppearancePreviewChoice {
  const IconAppearanceChoice({
    super.key,
    required this.family,
    required super.selected,
    required super.onTap,
  });

  final UiIconFamily family;

  @override
  Key get tileKey => ValueKey('icon-family-${family.name}');

  @override
  String get label => switch (family) {
    UiIconFamily.material => 'Material',
    UiIconFamily.cupertino => 'Cupertino',
    UiIconFamily.pui => 'PUI',
    UiIconFamily.miui => 'MIUI',
  };

  @override
  Widget get preview => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      for (final glyph in const [
        Icons.home_outlined,
        Icons.library_music_outlined,
        Icons.favorite_outline,
      ])
        SylphyIcon(glyph, family: family, size: 18),
    ],
  );
}

/// A small preview of the shared route-local material renderer. Actual
/// floating navigation may use its own captured backdrop.
class _MaterialPreview extends StatelessWidget {
  const _MaterialPreview({required this.material});
  final UiSurfaceMaterial material;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 64,
          height: 42,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [colors.primary, colors.tertiaryContainer],
                  ),
                ),
              ),
              Center(
                child: SylphyGlassSurface(
                  enabled: material != UiSurfaceMaterial.standard,
                  materialOverride: material,
                  radius: 12,
                  child: Container(
                    width: 48,
                    height: 26,
                    decoration: BoxDecoration(
                      color: material == UiSurfaceMaterial.standard
                          ? colors.surfaceContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final icon in const [
                          Icons.home_outlined,
                          Icons.music_note_rounded,
                        ])
                          SylphyIcon(icon, size: 13, color: colors.onSurface),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
