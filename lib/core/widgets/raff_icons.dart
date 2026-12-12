import 'package:flutter/material.dart';
import 'package:raff/core/theme/app_colors.dart';

/// Creative, catchy icon + chip system for Night Shelf (رفّ الليل).
///
/// One visual language everywhere: rounded "shelf tile" icon badges with a
/// warm coral/amber gradient tint, and tidy single-row chip rails that
/// scroll horizontally instead of wrapping into orphan rows.

/// A distinctive icon inside a rounded gradient tile.
class RaffIconBadge extends StatelessWidget {
  const RaffIconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.coral,
    this.size = 40,
    this.iconSize = 21,
    this.filled = false,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  /// Filled = solid coral→amber gradient with navy icon (selected states).
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.34),
        gradient: filled
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[AppColors.coral, AppColors.amber],
              )
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  color.withValues(alpha: 0.30),
                  color.withValues(alpha: 0.10),
                ],
              ),
        border: Border.all(
          color: filled ? AppColors.amber : color.withValues(alpha: 0.45),
        ),
        boxShadow: filled
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.coral.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Icon(icon, size: iconSize, color: filled ? AppColors.navy : color),
    );
  }
}

/// Tidy 48px icon button: badge tile centred in a full-size tap target.
class RaffIconButton extends StatelessWidget {
  const RaffIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = AppColors.amber,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: RaffIconBadge(
                icon: icon,
                color: color,
                size: 38,
                iconSize: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One option in a [RaffChipRail].
class RaffChipOption<T> {
  const RaffChipOption({
    required this.value,
    required this.label,
    this.icon,
    this.onLongPress,
  });

  final T value;
  final String label;
  final IconData? icon;
  final VoidCallback? onLongPress;
}

/// Single-row, horizontally scrollable chip rail. Never wraps, so a group
/// of tabs always reads as one tidy line in both RTL and LTR. An optional
/// caption (icon + small label) sits cleanly above the rail.
class RaffChipRail<T> extends StatelessWidget {
  const RaffChipRail({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.caption,
    this.captionIcon,
    this.allowDeselect = false,
    this.selectedValues,
  });

  final List<RaffChipOption<T>> options;
  final T? selected;
  final ValueChanged<T?> onSelected;
  final String? caption;
  final IconData? captionIcon;

  /// Tapping the selected chip again clears the selection (filters).
  final bool allowDeselect;

  /// Multi-select override (e.g. shelf membership chips).
  final Set<T>? selectedValues;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (caption != null) ...<Widget>[
          Row(
            children: <Widget>[
              if (captionIcon != null) ...<Widget>[
                Icon(captionIcon, size: 16, color: AppColors.amber),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  caption!,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        SizedBox(
          height:
              42 *
              (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 1.6),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 1),
            itemCount: options.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final option = options[index];
              final isSelected =
                  selectedValues?.contains(option.value) ??
                  option.value == selected;
              return _RaffChip(
                label: option.label,
                icon: option.icon,
                selected: isSelected,
                onTap: () => onSelected(
                  isSelected && allowDeselect ? null : option.value,
                ),
                onLongPress: option.onLongPress,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RaffChip extends StatelessWidget {
  const _RaffChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.onLongPress,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: selected
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[AppColors.coral, AppColors.amber],
                    )
                  : null,
              color: selected ? null : AppColors.navyCard,
              border: Border.all(
                color: selected
                    ? AppColors.amber
                    : AppColors.wood.withValues(alpha: 0.75),
              ),
              boxShadow: selected
                  ? <BoxShadow>[
                      BoxShadow(
                        color: AppColors.coral.withValues(alpha: 0.30),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(
                    icon,
                    size: 17,
                    color: selected ? AppColors.navy : AppColors.amber,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? AppColors.navy : AppColors.cream,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
