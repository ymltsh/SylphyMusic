import 'package:flutter/material.dart';

import '../../core/appearance.dart';
import 'glass_surface.dart';
import 'iconography.dart';

/// Shared OOBE and settings material choices. Pages own persistence and
/// availability; the same thumbnail, descriptions and selected state are
/// rendered in both places.
class MaterialAppearanceChoice extends StatelessWidget {
  const MaterialAppearanceChoice({
    super.key,
    required this.material,
    required this.selected,
    required this.onTap,
  });

  final UiSurfaceMaterial material;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      key: ValueKey('surface-material-${material.name}'),
      leading: _MaterialPreview(material: material),
      title: Text(switch (material) {
        UiSurfaceMaterial.standard => '标准',
        UiSurfaceMaterial.liquidGlass => 'Liquid Glass',
        UiSurfaceMaterial.hyperGlass => 'Hyper Glass',
        UiSurfaceMaterial.softGlass => '柔光玻璃',
      }),
      subtitle: Text(switch (material) {
        UiSurfaceMaterial.standard => '清晰的实色表面',
        UiSurfaceMaterial.liquidGlass => '液态玻璃质感',
        UiSurfaceMaterial.hyperGlass => '轻透玻璃质感',
        UiSurfaceMaterial.softGlass => '柔和的磨砂质感',
      }),
      selected: selected,
      selectedColor: colors.onSurface,
      enabled: onTap != null,
      trailing: ExcludeSemantics(
        child: SylphyIcon(
          selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          color: selected ? colors.primary : colors.onSurfaceVariant,
        ),
      ),
      onTap: onTap,
    );
  }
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
