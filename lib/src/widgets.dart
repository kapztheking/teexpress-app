import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'theme.dart';

class ShopLogo extends StatelessWidget {
  const ShopLogo({this.height = 28, super.key});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/brand/logo.png',
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'Tee Xpress',
    );
  }
}

class RemoteImage extends StatelessWidget {
  const RemoteImage({required this.url, this.memWidth = 800, this.fit = BoxFit.cover, super.key});

  final String? url;
  final int memWidth;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final source = url;
    if (source == null || source.isEmpty) return const ImageFallback();
    return CachedNetworkImage(
      imageUrl: sizedImage(source, memWidth),
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 180),
      memCacheWidth: memWidth,
      placeholder: (_, _) => const ImageFallback(),
      errorWidget: (_, _, _) => const ImageFallback(icon: Icons.image_not_supported_outlined),
    );
  }
}

class ImageFallback extends StatelessWidget {
  const ImageFallback({this.icon = Icons.checkroom_outlined, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFECE7DF),
      child: Center(child: Icon(icon, color: Brand.muted, size: 28)),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({required this.product, required this.onTap, this.width, super.key});

  final Product product;
  final VoidCallback onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final lead = product.leadVariant;
    final child = Material(
      color: Brand.card,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: RemoteImage(url: product.imageUrl, memWidth: 700)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, height: 1.25, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  PriceBlock(price: lead?.price ?? product.minPrice, compareAt: lead?.onSale == true ? lead?.compareAtPrice : null, compact: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (width == null) return child;
    return SizedBox(width: width, child: child);
  }
}

class PriceBlock extends StatelessWidget {
  const PriceBlock({required this.price, this.compareAt, this.compact = false, this.from = false, super.key});

  final double price;
  final double? compareAt;
  final bool compact;
  final bool from;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 14.0 : 22.0;
    final label = from ? 'From ${formatGbp(price)}' : formatGbp(price);
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: Brand.ink, letterSpacing: -0.2),
        ),
        if (compareAt != null) ...[
          const SizedBox(width: 8),
          Text(
            formatGbp(compareAt!),
            style: TextStyle(
              fontSize: compact ? 12 : 15,
              color: Brand.muted,
              decoration: TextDecoration.lineThrough,
              decorationColor: Brand.muted,
            ),
          ),
        ],
      ],
    );
  }
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Brand.cream,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: const Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 18, color: Brand.ink),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'You are offline. Showing the last saved catalogue.',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusMessage extends StatelessWidget {
  const StatusMessage({
    required this.title,
    required this.message,
    this.icon = Icons.inventory_2_outlined,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: Brand.muted),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted, height: 1.4)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class LoadingGrid extends StatelessWidget {
  const LoadingGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 12,
        childAspectRatio: 0.68,
      ),
      itemCount: 4,
      itemBuilder: (_, _) => Container(
        decoration: BoxDecoration(color: const Color(0xFFE7E2DA), borderRadius: BorderRadius.circular(18)),
      ),
    );
  }
}

class OptionChip extends StatelessWidget {
  const OptionChip({
    required this.label,
    required this.selected,
    required this.available,
    required this.onTap,
    this.swatch,
    super.key,
  });

  final String label;
  final bool selected;
  final bool available;
  final VoidCallback? onTap;
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    final border = selected ? Brand.ink : Brand.line;
    return Opacity(
      opacity: available ? 1 : 0.45,
      child: Material(
        color: selected ? Brand.ink : Brand.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: available ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (swatch != null) ...[
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? Colors.white70 : Brand.line),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : Brand.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    decoration: available ? null : TextDecoration.lineThrough,
                    decorationColor: selected ? Colors.white : Brand.muted,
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

class QuantityStepper extends StatelessWidget {
  const QuantityStepper({required this.quantity, required this.onChanged, super.key});

  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Brand.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(icon: Icons.remove, onPressed: quantity > 1 ? () => onChanged(quantity - 1) : null),
          SizedBox(
            width: 28,
            child: Text('$quantity', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          _StepButton(
            icon: Icons.add,
            onPressed: quantity < Cart.maxQuantity ? () => onChanged(quantity + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      visualDensity: VisualDensity.compact,
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Brand.red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFD9D3CB),
          disabledForegroundColor: Brand.muted,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, fontFamily: 'Outfit'),
        ),
        child: Text(label),
      ),
    );
  }
}
