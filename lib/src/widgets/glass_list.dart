// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/glass_colors.dart';
import 'glass_modal.dart';
import 'glass_press_glow.dart';
import 'liquid_glass.dart';

/// Satu kartu kaca dalam daftar: keempat sudut membulat, dipisah celah.
/// Tanpa bayangan. ([first]/[last] dipertahankan untuk pemanggil lama.)
/// Dengan [onTap], kartu membesar seperti gelembung selama ditekan
/// ([GlassPressSwell]) dengan cahaya kaca, bukan sorotan abu.
class GlassGroupTile extends StatefulWidget {
  const GlassGroupTile({
    super.key,
    required this.child,
    this.first = false,
    this.last = false,
    this.onTap,
    this.padding,
  });

  final Widget child;
  final bool first;
  final bool last;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  State<GlassGroupTile> createState() => _GlassGroupTileState();
}

class _GlassGroupTileState extends State<GlassGroupTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final solid = GlassMaterial.solid;
    final radius = BorderRadius.circular(20);
    return Padding(
      padding: EdgeInsets.only(bottom: widget.last ? 0 : 10),
      child: GlassPressSwell(
        pressed: _pressed,
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: GlassDecoration(
              // Putih di atas latar abu kebiruan tampilan kaca terang.
              color: dark ? GlassColors.darkCard : GlassColors.lightCard,
              borderRadius: radius,
              dark: dark,
              clear: true,
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: widget.onTap,
              onHighlightChanged: (v) {
                if (v != _pressed) setState(() => _pressed = v);
              },
              splashFactory: solid ? null : GlassPressGlow.splashFactory,
              highlightColor: solid ? null : Colors.transparent,
              child: Padding(
                padding:
                    widget.padding ??
                    EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Isi baris daftar dengan status: ikon, judul, subjudul, dan label status
/// (warna selalu disertai teks [statusText]). Taruh di dalam [GlassGroupTile].
class GlassStatusRow extends StatelessWidget {
  const GlassStatusRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.statusText,
    required this.statusColor,
    this.icon = Icons.event_available_rounded,
  });

  final String title;
  final String subtitle;
  final String statusText;
  final Color statusColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = dark ? GlassColors.darkText : GlassColors.lightText;
    final sub = dark
        ? GlassColors.darkTextSecondary
        : GlassColors.lightTextSecondary;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: GlassDecoration(
            color: statusColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            dark: dark,
          ),
          child: Icon(icon, color: statusColor, size: 20),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: text,
                ),
              ),
              SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: sub),
              ),
            ],
          ),
        ),
        SizedBox(width: 8),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kerangka (shimmer) [GlassGroupTile] + [GlassStatusRow] saat memuat:
/// kartu kaca yang sama, isinya kotak berkilau.
class GlassStatusRowSkeleton extends StatelessWidget {
  const GlassStatusRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget box(double w, double h, double r) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r),
      ),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: GlassDecoration(
          color: dark ? GlassColors.darkCard : GlassColors.lightCard,
          borderRadius: BorderRadius.circular(20),
          dark: dark,
          clear: true,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Shimmer.fromColors(
            baseColor: dark
                ? Colors.white.withValues(alpha: 0.10)
                : const Color(0xFF767680).withValues(alpha: 0.16),
            highlightColor: dark
                ? Colors.white.withValues(alpha: 0.24)
                : Colors.white.withValues(alpha: 0.90),
            child: Row(
              children: [
                box(40, 40, 14),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      box(130, 14, 6),
                      SizedBox(height: 8),
                      box(170, 11, 6),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                box(66, 24, 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
